-------------------------------------------------------------------------------
-- File        : addr_calc_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for addr_calc. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Each sp_op value: SPOP_KEEP (base + offset), SPOP_DEC (sp), SPOP_INC (sp_next).
--   * Wrap-around at 4095 + 1.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity addr_calc_tb is
end entity addr_calc_tb;

architecture sim of addr_calc_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal base     : addr_t := (others => '0');
  signal offset   : addr_t := (others => '0');
  signal sp       : addr_t := (others => '0');
  signal sp_next  : addr_t := (others => '0');
  signal sp_op    : sel2_t := SPOP_KEEP;
  signal mem_addr : addr_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.addr_calc
    port map (
      base     => base,
      offset   => offset,
      sp       => sp,
      sp_next  => sp_next,
      sp_op    => sp_op,
      mem_addr => mem_addr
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

    report "addr_calc_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
