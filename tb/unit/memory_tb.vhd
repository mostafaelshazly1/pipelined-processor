-------------------------------------------------------------------------------
-- File        : memory_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for memory. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Write a word, read it back: q must change one clock AFTER the address.
--   * Write then read the same address in back-to-back cycles.
--   * Check address 0 and 4095.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity memory_tb is
end entity memory_tb;

architecture sim of memory_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk  : std_logic := '0';
  signal we   : std_logic := '0';
  signal addr : addr_t := (others => '0');
  signal din  : word_t := (others => '0');
  signal q    : word_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.memory
    port map (
      clk  => clk,
      we   => we,
      addr => addr,
      din  => din,
      q    => q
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
    ---------------------------------------------------------------------------
    -- TODO: test cases. Pattern:
    --   <drive inputs>;
    --   wait for CLK_PERIOD;          (or: wait until falling_edge(clk);)
    --   check(<output> = <expected>, "what this checks");
    ---------------------------------------------------------------------------

    report "memory_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
