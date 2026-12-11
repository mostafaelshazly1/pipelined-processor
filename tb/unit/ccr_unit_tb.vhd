-------------------------------------------------------------------------------
-- File        : ccr_unit_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for ccr_unit. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * FlagEn masks.
--   * Flush blocks the write.
--   * Save then restore.
--   * clr_flag.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ccr_unit_tb is
end entity ccr_unit_tb;

architecture sim of ccr_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk         : std_logic := '0';
  signal rst         : std_logic := '0';
  signal flag_en     : flags_t := (others => '0');
  signal alu_flags   : flags_t := (others => '0');
  signal setc        : std_logic := '0';
  signal flush       : std_logic := '0';
  signal clr_flag    : flags_t := (others => '0');
  signal save_ccr    : std_logic := '0';
  signal restore_ccr : std_logic := '0';
  signal ccr         : flags_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.ccr_unit
    port map (
      clk         => clk,
      rst         => rst,
      flag_en     => flag_en,
      alu_flags   => alu_flags,
      setc        => setc,
      flush       => flush,
      clr_flag    => clr_flag,
      save_ccr    => save_ccr,
      restore_ccr => restore_ccr,
      ccr         => ccr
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

    report "ccr_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
