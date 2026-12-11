-------------------------------------------------------------------------------
-- File        : bht_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for bht. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Saturation at 00 and 11.
--   * DYN_PRED = false gives pred_t = 0 always.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity bht_tb is
end entity bht_tb;

architecture sim of bht_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk       : std_logic := '0';
  signal rst       : std_logic := '0';
  signal rd_idx    : bhtidx_t := (others => '0');
  signal upd_en    : std_logic := '0';
  signal upd_idx   : bhtidx_t := (others => '0');
  signal upd_taken : std_logic := '0';
  signal pred_t    : std_logic := '0';
  signal sim_done : boolean := false;
begin

  dut : entity work.bht
    generic map (DYN_PRED => true)
    port map (
      clk       => clk,
      rst       => rst,
      rd_idx    => rd_idx,
      upd_en    => upd_en,
      upd_idx   => upd_idx,
      upd_taken => upd_taken,
      pred_t    => pred_t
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

    report "bht_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
