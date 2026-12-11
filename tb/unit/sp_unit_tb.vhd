-------------------------------------------------------------------------------
-- File        : sp_unit_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for sp_unit (single 12-bit add/sub). Self-checking.
-- TODO        :
--   * 1-cycle reset = 4095.
--   * SPOP_DEC -> sp_next = sp - 1; SPOP_INC -> sp_next = sp + 1 (pop address).
--   * Push, push, pop, pop returns to 4095.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity sp_unit_tb is
end entity sp_unit_tb;

architecture sim of sp_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk      : std_logic := '0';
  signal rst      : std_logic := '0';
  signal sp_op    : sel2_t := SPOP_KEEP;
  signal sp       : addr_t := (others => '0');
  signal sp_next  : addr_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.sp_unit
    port map (
      clk     => clk,
      rst     => rst,
      sp_op   => sp_op,
      sp      => sp,
      sp_next => sp_next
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
    wait for 1 * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';

    ---------------------------------------------------------------------------
    -- TODO: test cases. Pattern:
    --   <drive inputs>;
    --   wait for CLK_PERIOD;          (or: wait until falling_edge(clk);)
    --   check(<output> = <expected>, "what this checks");
    ---------------------------------------------------------------------------

    report "sp_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
