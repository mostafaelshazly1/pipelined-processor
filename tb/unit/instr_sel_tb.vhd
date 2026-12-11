-------------------------------------------------------------------------------
-- File        : instr_sel_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for instr_sel. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Each isel value.
--   * hold_en = 0 keeps the old IR Hold while q changes.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity instr_sel_tb is
end entity instr_sel_tb;

architecture sim of instr_sel_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk     : std_logic := '0';
  signal rst     : std_logic := '0';
  signal q       : word_t := (others => '0');
  signal hold_en : std_logic := '0';
  signal isel    : sel2_t := (others => '0');
  signal instr   : word_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.instr_sel
    port map (
      clk     => clk,
      rst     => rst,
      q       => q,
      hold_en => hold_en,
      isel    => isel,
      instr   => instr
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

    report "instr_sel_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
