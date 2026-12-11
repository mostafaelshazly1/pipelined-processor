-------------------------------------------------------------------------------
-- File        : pc_control_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for pc_control. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Priority: raise two causes at once and check the higher one wins.
--   * 1-cycle reset sequence (TA rule): VecRead = 1 during rst, then LoadPC = 1 (PCSRC_Q) next cycle.
--   * jump_any only with imm_wait and pred_t for a Jcc (drives PCSRC_Q).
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
  begin
    rst <= '1';
    wait for 2 * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';

    ---------------------------------------------------------------------------
    -- TODO: test cases. Pattern:
    --   <drive inputs>;
    --   wait for CLK_PERIOD;          (or: wait until falling_edge(clk);)
    --   check(<output> = <expected>, "what this checks");
    ---------------------------------------------------------------------------

    report "pc_control_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
