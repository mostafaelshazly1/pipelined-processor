-------------------------------------------------------------------------------
-- File        : alu_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for alu. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Each op with normal values and edge values (0, 0xFFFFFFFF, 0x80000000).
--   * Carry for ADD, SUB, INC, SHL.
--   * Shift by 0 and by 31.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity alu_tb is
end entity alu_tb;

architecture sim of alu_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal a      : word_t := (others => '0');
  signal b      : word_t := (others => '0');
  signal op     : aluop_t := (others => '0');
  signal result : word_t := (others => '0');
  signal flags  : flags_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.alu
    port map (
      a      => a,
      b      => b,
      op     => op,
      result => result,
      flags  => flags
    );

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
    ---------------------------------------------------------------------------
    -- TODO: test cases. Pattern:
    --   <drive inputs>;
    --   wait for CLK_PERIOD;          (or: wait until falling_edge(clk);)
    --   check(<output> = <expected>, "what this checks");
    ---------------------------------------------------------------------------

    report "alu_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
