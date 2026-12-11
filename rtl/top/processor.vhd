-------------------------------------------------------------------------------
-- File        : processor.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
--               Every member wires in their own units (see docs/TEAM.md, Integration).
-- Status      : SKELETON - integrate the units
-- Description : Top level of the 6-stage pipelined processor (Phase 2 ALM/TA-optimized).
--               Instantiates every unit and the five pipeline registers.
--               Glue logic that is only a mux lives here:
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
--                 - Static ranking build: tie id_ex1.pred_in => '0' when DYN_PRED = false
--
-- REQUIRED INSTANCE NAMES (the do files and wave.do use them):
--   u_memory  : memory           (array signal "ram")
--   u_pc      : pc_unit          (register "pc_r")
--   u_regfile : register_file    (array "regs")
--   u_ccr     : ccr_unit         (register "ccr_r")
--   u_sp      : sp_unit          (register "sp_r")
--   Other suggested names: u_pcctl, u_irh (int_reset_halt), u_vec, u_asel,
--   u_bht, u_ifid, u_isel, u_cu, u_hdu, u_idex1, u_fwd, u_alu, u_ex1ex2,
--   u_bu, u_addr, u_ex2mem, u_mem, u_memwb, u_wb
--
-- SIGNAL NAMING: <stage>_<name>, e.g. ifid_valid, idex1_ctrl, exex_result,
--                exmem_mem_addr, memwb_rdst, wb_data (see CONTRIBUTING.md).
--
-- TODO (integration order, see docs/TEAM.md):
--   1. Fetch + memory + IF/ID + instr_sel  -> run NOPs, check PC and q
--   2. + Decode (control unit, register file, hazard unit) + ID/EX1
--   3. + EX1 (forwarding, ALU, CCR) + EX1/EX2
--   4. + EX2 (branch unit, SP, address) + EX2/MEM
--   5. + MEM + MEM/WB + WB  -> run programs/basic.asm
--   6. Interrupts, 1-cycle reset test, then DYN_PRED = true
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

  -- TODO: declare the signals between the units here, grouped by stage.

begin

  -- TODO: instantiate the units (entity instantiation, no components):
  --   u_memory : entity work.memory port map (clk => clk, we => ..., addr => ..., din => ..., q => ...);

end architecture rtl;
