-------------------------------------------------------------------------------
-- File        : pc_unit_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for pc_unit. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Each pc_src value loads the right input.
--   * pc_write = 0 holds the value.
--   * Reset gives 0.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity pc_unit_tb is
end entity pc_unit_tb;

architecture sim of pc_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk          : std_logic := '0';
  signal rst          : std_logic := '0';
  signal pc_write     : std_logic := '0';
  signal pc_src       : sel2_t := (others => '0');
  signal jtarget      : addr_t := (others => '0');
  signal redir_target : addr_t := (others => '0');
  signal load_value   : addr_t := (others => '0');
  signal pc           : addr_t := (others => '0');
  signal pc_plus1     : addr_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.pc_unit
    port map (
      clk          => clk,
      rst          => rst,
      pc_write     => pc_write,
      pc_src       => pc_src,
      jtarget      => jtarget,
      redir_target => redir_target,
      load_value   => load_value,
      pc           => pc,
      pc_plus1     => pc_plus1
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

    report "pc_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
