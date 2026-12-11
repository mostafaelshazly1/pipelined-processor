-------------------------------------------------------------------------------
-- File        : int_reset_halt_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for int_reset_halt. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Short and long INTR pulses: exactly one injection each.
--   * Flush while HW-INT in flight: injected again.
--   * IntClr and a new edge in the same cycle: latch stays set.
--   * Halt set by hlt_set, cleared by flush and by rst.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity int_reset_halt_tb is
end entity int_reset_halt_tb;

architecture sim of int_reset_halt_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk            : std_logic := '0';
  signal rst            : std_logic := '0';
  signal intr_in        : std_logic := '0';
  signal inj_block      : std_logic := '0';
  signal ex2_is_int_vec : std_logic := '0';
  signal flush          : std_logic := '0';
  signal hlt_set        : std_logic := '0';
  signal wb_is_int_vec  : std_logic := '0';
  signal int_inj        : std_logic := '0';
  signal halted         : std_logic := '0';
  signal vec_sel        : sel2_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.int_reset_halt
    port map (
      clk            => clk,
      rst            => rst,
      intr_in        => intr_in,
      inj_block      => inj_block,
      ex2_is_int_vec => ex2_is_int_vec,
      flush          => flush,
      hlt_set        => hlt_set,
      wb_is_int_vec  => wb_is_int_vec,
      int_inj        => int_inj,
      halted         => halted,
      vec_sel        => vec_sel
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

    report "int_reset_halt_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
