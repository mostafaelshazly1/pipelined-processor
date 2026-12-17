-------------------------------------------------------------------------------
-- File        : pc_control_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for pc_control. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--               Inputs change after a falling edge; combinational outputs are checked 1 ns later
--               (before the next rising edge), so the VecLoad FF holds the value of the last edge.
--               Covers: 1-cycle and 3-cycle reset sequences (VecRead during rst, LoadPC next),
--               normal PC+1, every hold cause, RET LoadPC, INT vector read then LoadPC,
--               mispredict, JMP/CALL only in the ImmWait cycle (not on word 1), predicted Jcc,
--               and the priority LoadPC > Mispredict > JumpAny > hold > PC+1.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity pc_control_tb is
end entity pc_control_tb;

architecture sim of pc_control_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk            : std_logic := '0';
  signal rst            : std_logic := '0';
  signal wb_is_ret_load : std_logic := '0';
  signal wb_is_int_vec  : std_logic := '0';
  signal mispredict     : std_logic := '0';
  signal jump_id        : std_logic := '0';
  signal is_jcc_id      : std_logic := '0';
  signal imm_wait       : std_logic := '0';
  signal pred_t         : std_logic := '0';
  signal stall          : std_logic := '0';
  signal stop_fetch     : std_logic := '0';
  signal mem_op         : std_logic := '0';
  signal halted         : std_logic := '0';
  signal pc_src         : sel2_t := (others => '0');
  signal pc_write       : std_logic := '0';
  signal load_pc        : std_logic := '0';
  signal vec_read       : std_logic := '0';
  signal jump_any       : std_logic := '0';
  signal fetch_valid    : std_logic := '0';
  signal sim_done : boolean := false;
begin

  dut : entity work.pc_control
    port map (
      clk            => clk,
      rst            => rst,
      wb_is_ret_load => wb_is_ret_load,
      wb_is_int_vec  => wb_is_int_vec,
      mispredict     => mispredict,
      jump_id        => jump_id,
      is_jcc_id      => is_jcc_id,
      imm_wait       => imm_wait,
      pred_t         => pred_t,
      stall          => stall,
      stop_fetch     => stop_fetch,
      mem_op         => mem_op,
      halted         => halted,
      pc_src         => pc_src,
      pc_write       => pc_write,
      load_pc        => load_pc,
      vec_read       => vec_read,
      jump_any       => jump_any,
      fetch_valid    => fetch_valid
    );

  clk_gen : process
  begin
    while not sim_done loop
      clk <= '0'; wait for CLK_PERIOD / 2;
      clk <= '1'; wait for CLK_PERIOD / 2;
    end loop;
    wait;
  end process;

  stim : process
    variable errors : natural := 0;
    variable checks : natural := 0;
    procedure check(ok : boolean; msg : string) is
    begin
      checks := checks + 1;
      if ok then
        report "PASS: " & msg severity note;
      else
        errors := errors + 1;
        report "FAIL: " & msg severity error;
      end if;
    end procedure;

    procedure tick is
    begin
      wait until falling_edge(clk);
    end procedure;

    procedure settle is
    begin
      wait for 1 ns;
    end procedure;

    procedure idle is
    begin
      rst <= '0'; wb_is_ret_load <= '0'; wb_is_int_vec <= '0'; mispredict <= '0';
      jump_id <= '0'; is_jcc_id <= '0'; imm_wait <= '0'; pred_t <= '0';
      stall <= '0'; stop_fetch <= '0'; mem_op <= '0'; halted <= '0';
    end procedure;

    -- outputs for a normal cycle: PC + 1, fetch valid
    function normal(src : sel2_t; pw, ld, vr, ja, fv : std_logic) return boolean is
    begin
      return src = PCSRC_PC1 and pw = '1' and ld = '0' and vr = '0' and ja = '0' and fv = '1';
    end function;
  begin
    ---------------------------------------------------------------------------
    -- 1-cycle reset (TA rule): VecRead = 1 during rst, LoadPC (PCSRC_Q) next cycle
    ---------------------------------------------------------------------------
    tick;
    idle;
    rst <= '1';
    settle;
    check(vec_read = '1', "reset: vec_read = 1 while rst = 1 (memory reads M[0])");
    check(fetch_valid = '0', "reset: fetch_valid = 0 while rst = 1");
    tick;                    -- exactly one rising edge with rst = 1
    rst <= '0';
    settle;
    check(load_pc = '1' and pc_src = PCSRC_Q and pc_write = '1', "cycle after reset: LoadPC = 1, PCSRC_Q, pc_write = 1 (PC <- M[0])");
    check(vec_read = '0' and fetch_valid = '0', "cycle after reset: no vector read, no valid fetch");
    tick;
    settle;
    check(normal(pc_src, pc_write, load_pc, vec_read, jump_any, fetch_valid), "second cycle after reset: normal PC + 1 fetch");

    -- long (3-cycle) reset works too
    rst <= '1';
    tick; tick; tick;
    rst <= '0';
    settle;
    check(load_pc = '1' and pc_src = PCSRC_Q, "3-cycle reset: LoadPC after release");
    tick;
    settle;
    check(load_pc = '0', "3-cycle reset: LoadPC only for one cycle");

    ---------------------------------------------------------------------------
    -- Hold causes: PC holds, IF/ID gets a bubble
    ---------------------------------------------------------------------------
    idle; stall <= '1'; settle;
    check(pc_write = '0' and fetch_valid = '0', "stall (load-use / SWAP-A): hold, no valid fetch");
    idle; mem_op <= '1'; settle;
    check(pc_write = '0' and fetch_valid = '0', "mem_op (structural hazard): hold, no valid fetch");
    idle; stop_fetch <= '1'; settle;
    check(pc_write = '0' and fetch_valid = '0', "stop_fetch: hold, no valid fetch");
    idle; halted <= '1'; settle;
    check(pc_write = '0' and fetch_valid = '0', "halted: hold, no valid fetch");
    idle; settle;
    check(normal(pc_src, pc_write, load_pc, vec_read, jump_any, fetch_valid), "back to normal");

    ---------------------------------------------------------------------------
    -- RET / RTI in WB: LoadPC this cycle
    ---------------------------------------------------------------------------
    idle; wb_is_ret_load <= '1'; stop_fetch <= '1'; settle;
    check(load_pc = '1' and pc_src = PCSRC_Q and pc_write = '1' and fetch_valid = '0', "RET in WB: LoadPC, PCSRC_Q, pc_write = 1, no valid fetch");
    tick;

    ---------------------------------------------------------------------------
    -- INT / HW-INT in WB: VecRead now, LoadPC next cycle
    ---------------------------------------------------------------------------
    idle; wb_is_int_vec <= '1'; stop_fetch <= '1'; settle;
    check(vec_read = '1' and load_pc = '0' and pc_write = '0' and fetch_valid = '0', "INT in WB: VecRead = 1, PC holds, no valid fetch");
    tick;
    idle; stop_fetch <= '1'; settle;   -- the hazard unit raises stop_fetch on LoadPC too
    check(load_pc = '1' and pc_src = PCSRC_Q and pc_write = '1' and vec_read = '0', "cycle after the vector read: LoadPC (PC <- vector)");
    tick;
    idle; settle;
    check(load_pc = '0', "LoadPC lasts one cycle");

    ---------------------------------------------------------------------------
    -- Mispredict
    ---------------------------------------------------------------------------
    idle; mispredict <= '1'; settle;
    check(pc_src = PCSRC_REDIR and pc_write = '1' and fetch_valid = '0', "mispredict: PCSRC_REDIR, pc_write = 1, fetched word dropped");

    ---------------------------------------------------------------------------
    -- JMP / CALL: jump only in the ImmWait cycle (word 2 on q), never on word 1
    ---------------------------------------------------------------------------
    idle; jump_id <= '1'; imm_wait <= '0'; settle;
    check(jump_any = '0' and pc_src = PCSRC_PC1 and fetch_valid = '1', "JMP word 1 (imm_wait = 0): no jump, PC + 1 fetches word 2");
    idle; jump_id <= '1'; imm_wait <= '1'; settle;
    check(jump_any = '1' and pc_src = PCSRC_Q and pc_write = '1' and fetch_valid = '0', "JMP ImmWait cycle: jump_any = 1, PCSRC_Q, fetched word dropped");
    idle; jump_id <= '1'; imm_wait <= '1'; mem_op <= '1'; settle;
    check(jump_any = '1' and pc_src = PCSRC_Q and pc_write = '1', "JMP ImmWait with the port busy: still jumps (target is already on q)");

    ---------------------------------------------------------------------------
    -- JZ / JN / JC: jump_any only with imm_wait and pred_t
    ---------------------------------------------------------------------------
    idle; is_jcc_id <= '1'; imm_wait <= '1'; pred_t <= '0'; settle;
    check(jump_any = '0' and pc_src = PCSRC_PC1, "Jcc predicted not taken: no jump");
    idle; is_jcc_id <= '1'; imm_wait <= '1'; pred_t <= '1'; settle;
    check(jump_any = '1' and pc_src = PCSRC_Q, "Jcc predicted taken in ImmWait: jump (PCSRC_Q)");
    idle; is_jcc_id <= '1'; imm_wait <= '0'; pred_t <= '1'; settle;
    check(jump_any = '0', "Jcc predicted taken but word 1 (imm_wait = 0): no jump");

    ---------------------------------------------------------------------------
    -- Priority: raise two causes at once, the higher one wins
    ---------------------------------------------------------------------------
    idle; wb_is_ret_load <= '1'; mispredict <= '1'; settle;
    check(pc_src = PCSRC_Q and load_pc = '1', "LoadPC beats Mispredict");
    idle; mispredict <= '1'; jump_id <= '1'; imm_wait <= '1'; settle;
    check(pc_src = PCSRC_REDIR, "Mispredict beats JumpAny");
    idle; mispredict <= '1'; stall <= '1'; halted <= '1'; settle;
    check(pc_src = PCSRC_REDIR and pc_write = '1', "Mispredict beats hold (stall, halted)");
    idle; jump_id <= '1'; imm_wait <= '1'; stop_fetch <= '1'; settle;
    check(pc_src = PCSRC_Q and pc_write = '1', "JumpAny beats hold (stop_fetch)");
    idle; wb_is_ret_load <= '1'; halted <= '1'; settle;
    check(pc_src = PCSRC_Q and pc_write = '1', "LoadPC beats hold (halted)");
    idle; settle;
    check(normal(pc_src, pc_write, load_pc, vec_read, jump_any, fetch_valid), "no cause: PC + 1");

    ---------------------------------------------------------------------------
    -- mid-run 1-cycle reset while an INT is in WB: reset vector wins next cycle
    ---------------------------------------------------------------------------
    idle; rst <= '1'; wb_is_int_vec <= '1'; settle;
    check(vec_read = '1' and fetch_valid = '0', "mid-run reset: vec_read = 1");
    tick;
    idle; settle;
    check(load_pc = '1' and pc_src = PCSRC_Q, "mid-run reset: LoadPC next cycle");
    tick;

    report "pc_control_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
