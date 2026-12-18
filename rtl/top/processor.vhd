-------------------------------------------------------------------------------
-- File        : processor.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
--               Every member wires in their own units (see docs/TEAM.md, Integration).
-- Status      : DONE - all units integrated; every programs/*.asm passes
--               (sim/system/run_all.do), cycle counts equal the reference simulator
-- Description : Top level of the 6-stage pipelined processor (Phase 2 ALM/TA-optimized).
--               Instantiates every unit and the five pipeline registers.
--               Glue logic that is only a mux or a gate lives here:
--                 - PC-field mux (PC+1, or PC when IntInj)
--                 - bubble mux (ctrl or CTRL_NOP)
--                 - Rdst mux (Rdst, or Rs1 for SWAP-B)
--                 - Decode Data2 / Imm mux (q[31:0] when ctrl.ex1.alu_src = '1', else RF data2)
--                 - EX1 forwarding muxes A/B (AluSrc and InSel muxes are eliminated: folded into ID & ALU)
--                 - EX1 pc_or_base mux: FwdA[11:0] when (mem_read or mem_write) and sp_op = SPOP_KEEP (LDD/STD),
--                   else ID/EX1.pc_field
--                 - EX2 StoreSel mux -> EX2/MEM.result_in: zero-extended pc_or_base when store_sel = '1',
--                   else EX1/EX2.result (only low 12 bits muxed; upper 20 bits zeroed when store_sel = '1')
--                 - Direct control taps (no stored duplicate bits):
--                     u_ccr.save_ccr     <= exex_wb_ctrl.is_int_vec
--                     u_memwb.mtor_in    <= exmem_mem_ctrl.mem_read
--                     u_ex2mem.int_idx_in <= exex_result(0)
--                 - Hazard-unit load flags: MemRead AND RegWrite (RET/RTI are not loads)
--                 - StopFetch in flight: IsRetLoad or IsIntVec of ID/EX1 .. MEM/WB
--                 - Halt set: IsHLT of the HLT that issues (not flushed, not stalled)
--                 - Injection block: JumpAny | Mispredict | LoadPC | word-2 fetch | ID stall | StopFetch
--                 - Static ranking build: tie id_ex1.pred_in => '0' when DYN_PRED = false
--
-- REQUIRED INSTANCE NAMES (the do files and wave.do use them):
--   u_memory  : memory           (array signal "ram")
--   u_pc      : pc_unit          (register "pc_r")
--   u_regfile : register_file    (array "regs")
--   u_ccr     : ccr_unit         (register "ccr_r")
--   u_sp      : sp_unit          (register "sp_r")
--   u_irh     : int_reset_halt   (register "halt_r", used by run_all.do)
--
-- SIGNAL NAMING: <stage>_<name>, e.g. ifid_valid, idex1_ctrl, exex_result,
--                exmem_mem_addr, memwb_rdst, wb_data (see CONTRIBUTING.md).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity processor is
  generic (
    DYN_PRED : boolean := false   -- false = static build used for the ranking
  );
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;     -- RESET.IN (may last only 1 cycle)
    intr_in  : in  std_logic;     -- INTR.IN
    in_port  : in  word_t;        -- IN.PORT
    out_port : out word_t         -- OUT.PORT
  );
end entity processor;

architecture rtl of processor is
  -- Only simulation has U/X-valued inputs. Keep selected bits intact.
  function clean_lanes(v : unsigned(15 downto 0); f : unsigned(12 downto 0)) return unsigned is
    variable r : unsigned(15 downto 0);
  begin
    r := v;
    -- synthesis translate_off
    for i in 0 to 3 loop
      if f(12-4*i) = '0' and is_x(std_logic_vector(v(4*i+3 downto 4*i))) then
        r(4*i+3 downto 4*i) := (others=>'0');
      end if;
    end loop;
    -- synthesis translate_on
    return r;
  end;
  signal kill_issue : std_logic;
  signal shift_key : std_logic_vector(5 downto 0);

  ---------------------------------------------------------------------------
  -- Memory port
  ---------------------------------------------------------------------------
  signal mem_addr_bus : addr_t;      -- addr_sel -> memory
  signal mem_q        : word_t;      -- memory output (Decode word, WB load data, LoadPC target)

  ---------------------------------------------------------------------------
  -- Fetch
  ---------------------------------------------------------------------------
  signal if_pc          : addr_t;
  signal if_pc_plus1    : addr_t;
  signal if_pc_src      : sel2_t;
  signal if_pc_write    : std_logic;
  signal if_load_pc     : std_logic;
  signal if_vec_read    : std_logic;
  signal if_jump_any    : std_logic;
  signal if_fetch_valid : std_logic;
  signal if_vec_sel     : sel2_t;
  signal if_vec_addr    : addr_t;
  signal if_int_inj     : std_logic;
  signal if_halted      : std_logic;
  signal if_inj_block   : std_logic;
  signal if_pc_field    : addr_t;    -- PC-field mux -> IF/ID
  signal if_pred_t      : std_logic;

  ---------------------------------------------------------------------------
  -- IF/ID
  ---------------------------------------------------------------------------
  signal ifid_en       : std_logic;
  signal ifid_pc_field : addr_t;
  signal ifid_valid    : std_logic;
  signal ifid_int_inj  : std_logic;

  ---------------------------------------------------------------------------
  -- Decode
  ---------------------------------------------------------------------------
  signal id_instr_hdr   : instr_hdr_t;
  signal id_rs1         : reg_t;
  signal id_rs2         : reg_t;
  signal id_rdst        : reg_t;     -- after the Rdst mux
  signal id_ctrl_w      : ctrl_t;    -- from control_unit
  signal id_ctrl_bub    : ctrl_t;    -- after the bubble mux
  signal id_dc          : id_ctrl_t; -- Decode-only signals
  signal id_data1       : word_t;
  signal id_data2       : word_t;    -- RF data 2
  signal id_data2_imm   : word_t;    -- after the Data2 / Imm mux
  signal id_pred        : std_logic;
  signal id_hlt_set     : std_logic;
  signal hz_stall       : std_logic;
  signal hz_bubble      : std_logic;
  signal hz_stop_fetch  : std_logic;
  signal hz_second_word : std_logic;
  signal hz_imm_wait    : std_logic;
  signal hz_swap_phase  : std_logic;
  signal hz_isel        : sel2_t;
  signal hz_hold_en     : std_logic;
  signal hz_ex1_load    : std_logic;
  signal hz_ex2_load    : std_logic;
  signal hz_in_flight   : std_logic;

  ---------------------------------------------------------------------------
  -- ID/EX1 and EX1
  ---------------------------------------------------------------------------
  signal idex1_ctrl     : ctrl_t;
  signal idex1_pred     : std_logic;
  signal idex1_pc_field : addr_t;
  signal idex1_data1    : word_t;
  signal idex1_data2    : word_t;
  signal idex1_imm12    : addr_t;
  signal idex1_rdst     : reg_t;
  signal idex1_rs1      : reg_t;
  signal idex1_rs2      : reg_t;
  signal ex1_fwd_a      : sel2_t;
  signal ex1_fwd_b      : sel2_t;
  signal ex1_a          : word_t;
  signal ex1_b          : word_t;
  signal ex1_result     : word_t;
  signal ex1_flags      : flags_t;
  signal ex1_pc_or_base : addr_t;

  ---------------------------------------------------------------------------
  -- EX1/EX2 and EX2
  ---------------------------------------------------------------------------
  signal exex_ex2_ctrl   : ex2_ctrl_t;
  signal exex_mem_ctrl   : mem_ctrl_t;
  signal exex_wb_ctrl    : wb_ctrl_t;
  signal exex_pred       : std_logic;
  signal exex_pc_or_base : addr_t;
  signal exex_result     : word_t;
  signal exex_imm12      : addr_t;
  signal exex_rdst       : reg_t;
  signal ex2_ccr         : flags_t;
  signal ex2_mispredict  : std_logic;   -- = Flush
  signal ex2_redir       : addr_t;
  signal ex2_clr_flag    : flags_t;
  signal ex2_bht_upd_en  : std_logic;
  signal ex2_bht_upd_idx : bhtidx_t;
  signal ex2_bht_taken   : std_logic;
  signal ex2_sp          : addr_t;
  signal ex2_sp_sum      : addr_t;   -- shared EX2 adder -> SP register (#23)
  signal ex2_mem_addr    : addr_t;
  signal ex2_store_val   : word_t;      -- after the StoreSel mux

  ---------------------------------------------------------------------------
  -- EX2/MEM and MEM
  ---------------------------------------------------------------------------
  signal exmem_mem_ctrl : mem_ctrl_t;
  signal exmem_wb_ctrl  : wb_ctrl_t;
  signal exmem_result   : word_t;
  signal exmem_mem_addr : addr_t;
  signal exmem_rdst     : reg_t;
  signal exmem_int_idx  : std_logic;
  signal mem_op         : std_logic;
  signal mem_we         : std_logic;
  signal mem_din        : word_t;
  signal mem_addr_out   : addr_t;

  ---------------------------------------------------------------------------
  -- MEM/WB and WB
  ---------------------------------------------------------------------------
  signal memwb_wb_ctrl  : wb_ctrl_t;
  signal memwb_mtor     : std_logic;
  signal memwb_result   : word_t;
  signal memwb_rdst     : reg_t;
  signal memwb_int_idx  : std_logic;
  signal wb_data        : word_t;
  signal wb_reg_write   : std_logic;
  signal wb_wr_addr     : reg_t;
  signal wb_is_ret_load : std_logic;
  signal wb_is_int_vec  : std_logic;
  signal wb_int_idx     : std_logic;

  signal flush : std_logic;   -- Mispredict

begin

  flush <= ex2_mispredict;

  -------------------------------------------------------------------------
  -- Memory (one port) and its address mux: MEM stage > vector > fetch
  -------------------------------------------------------------------------
  u_asel : entity work.addr_sel
    port map (mem_op => mem_op, vec_read => if_vec_read, pc_addr => if_pc,
              vec_addr => if_vec_addr, mem_addr => mem_addr_out,
              addr => mem_addr_bus, sel => open);

  u_memory : entity work.memory
    port map (clk => clk, we => mem_we, addr => mem_addr_bus, din => mem_din, q => mem_q);

  -------------------------------------------------------------------------
  -- Fetch
  -------------------------------------------------------------------------
  u_pc : entity work.pc_unit
    port map (clk => clk, rst => rst, pc_write => if_pc_write, pc_src => if_pc_src,
              q_target => mem_q(ADDR_W-1 downto 0), redir_target => ex2_redir,
              pc => if_pc, pc_plus1 => if_pc_plus1);

  u_pcctl : entity work.pc_control
    port map (clk => clk, rst => rst,
              wb_is_ret_load => wb_is_ret_load, wb_is_int_vec => wb_is_int_vec,
              mispredict => ex2_mispredict,
              jump_id => id_dc.jump_id, is_jcc_id => id_dc.is_jcc,
              imm_wait => hz_imm_wait, pred_t => if_pred_t,
              stall => hz_stall, stop_fetch => hz_stop_fetch, mem_op => mem_op,
              halted => if_halted,
              pc_src => if_pc_src, pc_write => if_pc_write, load_pc => if_load_pc,
              vec_read => if_vec_read, jump_any => if_jump_any, fetch_valid => if_fetch_valid);

  -- No injection while the PC is redirected, word 2 is fetched, Decode is held
  -- or fetch is stopped (Halt is checked inside int_reset_halt).
  if_inj_block <= if_jump_any or ex2_mispredict or if_load_pc or hz_second_word
                  or hz_stall or hz_stop_fetch;

  -- Halt is set only by an HLT that really issues this cycle.
  id_hlt_set <= id_dc.is_hlt and not flush and not hz_stall;

  u_irh : entity work.int_reset_halt
    port map (clk => clk, rst => rst, intr_in => intr_in, inj_block => if_inj_block,
              ex2_is_int_vec => exex_wb_ctrl.is_int_vec, flush => flush,
              hlt_set => id_hlt_set, wb_is_int_vec => wb_is_int_vec,
              int_inj => if_int_inj, halted => if_halted, vec_sel => if_vec_sel);

  u_vec : entity work.vector_addr
    port map (vec_sel => if_vec_sel, int_idx => wb_int_idx, vec_addr => if_vec_addr);

  u_bht : entity work.bht
    generic map (DYN_PRED => DYN_PRED)
    port map (clk => clk, rst => rst, rd_idx => if_pc(3 downto 0),
              upd_en => ex2_bht_upd_en, upd_idx => ex2_bht_upd_idx,
              upd_taken => ex2_bht_taken, pred_t => if_pred_t);

  -- PC-field mux: an injected HW-INT pushes PC (the instruction it replaces).
  if_pc_field <= if_pc when if_int_inj = '1' else if_pc_plus1;

  -------------------------------------------------------------------------
  -- IF/ID
  -------------------------------------------------------------------------
  ifid_en <= not hz_stall;

  u_ifid : entity work.if_id_reg
    port map (clk => clk, rst => rst, en => ifid_en, flush => flush,
              pc_field_in => if_pc_field, valid_in => if_fetch_valid, int_inj_in => if_int_inj,
              pc_field => ifid_pc_field, valid => ifid_valid, int_inj => ifid_int_inj);

  -------------------------------------------------------------------------
  -- Decode
  -------------------------------------------------------------------------
  u_isel : entity work.instr_sel
    port map (clk => clk, q_hdr => mem_q(31 downto 18), hold_en => hz_hold_en,
              isel => hz_isel, instr_hdr => id_instr_hdr);

  id_rs1 <= id_instr_hdr(RS1_HI downto RS1_LO);
  id_rs2 <= id_instr_hdr(RS2_HI downto RS2_LO);

  kill_issue <= rst or flush or hz_bubble;
  u_cu : entity work.control_unit
    port map (opcode => id_instr_hdr(OPC_HI downto OPC_LO), swap_phase => hz_swap_phase,
              clk => clk, kill => kill_issue, issued => idex1_ctrl, ctrl => id_ctrl_w, id_ctrl => id_dc);

  u_regfile : entity work.register_file
    port map (clk => clk, rst => rst, rs1 => id_rs1, rs2 => id_rs2,
              we => wb_reg_write, wr_addr => wb_wr_addr, wr_data => wb_data,
              data1 => id_data1, data2 => id_data2);

  -- Load-use sources: a real load writes a register (RET/RTI also read memory).
  hz_ex1_load  <= idex1_ctrl.mem.mem_read and idex1_ctrl.wb.reg_write;
  hz_ex2_load  <= exex_mem_ctrl.mem_read and exex_wb_ctrl.reg_write;
  hz_in_flight <= idex1_ctrl.wb.is_ret_load    or idex1_ctrl.wb.is_int_vec    or
                  exex_wb_ctrl.is_ret_load     or exex_wb_ctrl.is_int_vec     or
                  exmem_wb_ctrl.is_ret_load    or exmem_wb_ctrl.is_int_vec    or
                  memwb_wb_ctrl.is_ret_load    or memwb_wb_ctrl.is_int_vec;

  u_hdu : entity work.hazard_unit
    port map (clk => clk, rst => rst, id_ctrl => id_dc, rs1 => id_rs1, rs2 => id_rs2,
              ifid_valid => ifid_valid, ifid_int_inj => ifid_int_inj,
              ex1_rdst => idex1_rdst, ex1_mem_read => hz_ex1_load,
              ex2_rdst => exex_rdst, ex2_mem_read => hz_ex2_load,
              mem_op => mem_op, stop_in_flight => hz_in_flight, load_pc => if_load_pc,
              fetch_valid => if_fetch_valid, flush => flush,
              stall => hz_stall, bubble => hz_bubble, stop_fetch => hz_stop_fetch,
              second_word => hz_second_word, imm_wait => hz_imm_wait,
              swap_phase => hz_swap_phase, isel => hz_isel, hold_en => hz_hold_en);

  -- Rdst mux: SWAP-B writes the Rs1 register.
  id_rdst <= id_rs1 when hz_swap_phase = '1' else id_instr_hdr(RDST_HI downto RDST_LO);

  -- Data2 / Imm mux: word 2 is on q in the issue cycle of a 2-word instruction.
  id_data2_imm <= mem_q when id_ctrl_w.ex1.alu_src = '1' else id_data2;

  -- Bubble mux.
  id_ctrl_bub <= CTRL_NOP when hz_bubble = '1' else id_ctrl_w;

  id_pred <= if_pred_t when DYN_PRED else '0';

  -------------------------------------------------------------------------
  -- ID/EX1
  -------------------------------------------------------------------------
  u_idex1 : entity work.id_ex1_reg
    port map (clk => clk, rst => rst, flush => flush,
              ctrl_in => id_ctrl_bub, pred_in => id_pred, pc_field_in => ifid_pc_field,
              data1_in => id_data1, data2_in => id_data2_imm,
              imm12_in => mem_q(ADDR_W-1 downto 0),
              rdst_in => id_rdst, rs1_in => id_rs1, rs2_in => id_rs2,
              ctrl => open, pred => idex1_pred, pc_field => idex1_pc_field,
              data1 => idex1_data1, data2 => idex1_data2, imm12 => idex1_imm12,
              rdst => idex1_rdst, rs1 => idex1_rs1, rs2 => idex1_rs2);

  -------------------------------------------------------------------------
  -- EX1
  -------------------------------------------------------------------------
  u_fwd : entity work.forwarding_unit
    port map (rs1 => idex1_rs1, rs2 => idex1_rs2,
              alu_src => idex1_ctrl.ex1.alu_src, swap_b => idex1_ctrl.ex1.swap_b,
              exex_rdst => exex_rdst, exex_reg_write => exex_wb_ctrl.reg_write,
              exmem_rdst => exmem_rdst, exmem_reg_write => exmem_wb_ctrl.reg_write,
              memwb_rdst => memwb_rdst, memwb_reg_write => memwb_wb_ctrl.reg_write,
              fwd_a => ex1_fwd_a, fwd_b => ex1_fwd_b);

  -- Four packed nibbles per multiplier. A one-hot factor of 1, 16,
  -- 256 or 4096 aligns exactly one input with product bits 15..12.
  operand_mux: for i in 0 to 7 generate
    constant l : integer := 4*i;
    constant h : integer := l+3;
    signal ax,bx : unsigned(15 downto 0);
    signal af,bf : unsigned(12 downto 0);
    signal ap,bp : unsigned(28 downto 0);
    attribute multstyle : string;
    attribute multstyle of ap,bp : signal is "dsp";
  begin
    ax <= unsigned(std_logic_vector'(idex1_data1(h downto l) & exex_result(h downto l) & exmem_result(h downto l) & wb_data(h downto l)));
    bx <= unsigned(std_logic_vector'(idex1_data2(h downto l) & exex_result(h downto l) & exmem_result(h downto l) & wb_data(h downto l)));
    af <= shift_left(to_unsigned(1,13),4*to_integer(unsigned(ex1_fwd_a)));
    bf <= shift_left(to_unsigned(1,13),4*to_integer(unsigned(ex1_fwd_b)));
    ap <= clean_lanes(ax,af) * af;
    bp <= clean_lanes(bx,bf) * bf;
    ex1_a(h downto l) <= std_logic_vector(ap(15 downto 12));
    ex1_b(h downto l) <= std_logic_vector(bp(15 downto 12));
  end generate;
  shift_key(5) <= '1' when id_ctrl_w.ex1.alu_op = ALU_SHR else '0';
  shift_key(4 downto 0) <= mem_q(4 downto 0);
  u_alu : entity work.alu
    port map (clk => clk, shift_key => shift_key, a => ex1_a, b => ex1_b, in_port => in_port, op => idex1_ctrl.ex1.alu_op,
              result => ex1_result, flags => ex1_flags);

  u_ccr : entity work.ccr_unit
    port map (clk => clk, rst => rst, flag_op => idex1_ctrl.ex1.flag_op,
              alu_flags => ex1_flags, flush => flush, clr_flag => ex2_clr_flag,
              save_ccr => exex_wb_ctrl.is_int_vec, restore_ccr => exex_ex2_ctrl.restore_ccr,
              ccr => ex2_ccr);

  -- pc_or_base: the LDD/STD base register, else the PC field.
  ex1_pc_or_base <= ex1_a(ADDR_W-1 downto 0)
                      when (idex1_ctrl.mem.mem_read = '1' or idex1_ctrl.mem.mem_write = '1')
                           and idex1_ctrl.ex2.sp_op = SPOP_KEEP
                    else idex1_pc_field;

  -------------------------------------------------------------------------
  -- EX1/EX2
  -------------------------------------------------------------------------
  u_ex1ex2 : entity work.ex1_ex2_reg
    generic map (DYN_PRED => DYN_PRED)
    port map (clk => clk, rst => rst, flush => flush,
              ex2_ctrl_in => idex1_ctrl.ex2, mem_ctrl_in => idex1_ctrl.mem,
              wb_ctrl_in => idex1_ctrl.wb, pred_in => idex1_pred,
              pc_or_base_in => ex1_pc_or_base, result_in => ex1_result,
              imm12_in => idex1_imm12, rdst_in => idex1_rdst,
              ex2_ctrl => exex_ex2_ctrl, mem_ctrl => exex_mem_ctrl, wb_ctrl => exex_wb_ctrl,
              pred => exex_pred, pc_or_base => exex_pc_or_base, result => exex_result,
              imm12 => exex_imm12, rdst => exex_rdst);

  -------------------------------------------------------------------------
  -- EX2
  -------------------------------------------------------------------------
  u_bu : entity work.branch_unit
    port map (jcc_op => exex_ex2_ctrl.jcc_op, pred => exex_pred, flags => ex2_ccr,
              pc_or_base => exex_pc_or_base, imm12 => exex_imm12,
              mispredict => ex2_mispredict, redir_target => ex2_redir, clr_flag => ex2_clr_flag,
              bht_upd_en => ex2_bht_upd_en, bht_upd_idx => ex2_bht_upd_idx,
              bht_upd_taken => ex2_bht_taken);

  -- One 12-bit adder for both the memory address and SP +/- 1 (DESIGN_CHANGES #23):
  -- addr_calc owns it; sp_unit only holds the SP register.
  u_sp : entity work.sp_unit
    port map (clk => clk, rst => rst, sp_op => exex_ex2_ctrl.sp_op,
              sp_sum => ex2_sp_sum, sp => ex2_sp);

  u_addr : entity work.addr_calc
    port map (base => exex_pc_or_base, offset => exex_imm12, sp => ex2_sp,
              sp_op => exex_ex2_ctrl.sp_op, mem_addr => ex2_mem_addr, sp_sum => ex2_sp_sum);

  -- StoreSel: CALL / INT / HW-INT push the zero-extended PC field.
  ex2_store_val <= (DATA_W-1 downto ADDR_W => '0') & exex_pc_or_base
                     when exex_ex2_ctrl.store_sel = '1'
                   else exex_result;

  -------------------------------------------------------------------------
  -- EX2/MEM
  -------------------------------------------------------------------------
  u_ex2mem : entity work.ex2_mem_reg
    port map (clk => clk, rst => rst,
              mem_ctrl_in => exex_mem_ctrl, wb_ctrl_in => exex_wb_ctrl,
              result_in => ex2_store_val, mem_addr_in => ex2_mem_addr,
              rdst_in => exex_rdst, int_idx_in => exex_result(0),
              mem_ctrl => exmem_mem_ctrl, wb_ctrl => exmem_wb_ctrl, result => exmem_result,
              mem_addr => exmem_mem_addr, rdst => exmem_rdst, int_idx => exmem_int_idx);

  -------------------------------------------------------------------------
  -- MEM
  -------------------------------------------------------------------------
  u_mem : entity work.mem_stage
    port map (rst => rst, mem_ctrl => exmem_mem_ctrl, store_data => exmem_result,
              mem_addr => exmem_mem_addr, mem_op => mem_op, mem_we => mem_we,
              mem_din => mem_din, mem_addr_out => mem_addr_out);

  -------------------------------------------------------------------------
  -- MEM/WB
  -------------------------------------------------------------------------
  u_memwb : entity work.mem_wb_reg
    port map (clk => clk, rst => rst,
              wb_ctrl_in => exmem_wb_ctrl, mtor_in => exmem_mem_ctrl.mem_read,
              result_in => exmem_result, rdst_in => exmem_rdst, int_idx_in => exmem_int_idx,
              wb_ctrl => memwb_wb_ctrl, mtor => memwb_mtor, result => memwb_result,
              rdst => memwb_rdst, int_idx => memwb_int_idx);

  -------------------------------------------------------------------------
  -- WB
  -------------------------------------------------------------------------
  u_wb : entity work.wb_stage
    port map (clk => clk, rst => rst, wb_ctrl => memwb_wb_ctrl, mtor => memwb_mtor,
              int_idx_in => memwb_int_idx, result => memwb_result, rdst => memwb_rdst,
              q => mem_q, wb_data => wb_data, reg_write => wb_reg_write, wr_addr => wb_wr_addr,
              out_port => out_port, is_ret_load => wb_is_ret_load,
              is_int_vec => wb_is_int_vec, int_idx => wb_int_idx);

end architecture rtl;




