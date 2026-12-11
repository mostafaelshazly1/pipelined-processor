-------------------------------------------------------------------------------
-- File        : addr_sel_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for addr_sel. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * All 4 combinations of mem_op / vec_read.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity addr_sel_tb is
end entity addr_sel_tb;

architecture sim of addr_sel_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal mem_op   : std_logic := '0';
  signal vec_read : std_logic := '0';
  signal pc_addr  : addr_t := (others => '0');
  signal vec_addr : addr_t := (others => '0');
  signal mem_addr : addr_t := (others => '0');
  signal addr     : addr_t := (others => '0');
  signal sel      : sel2_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.addr_sel
    port map (
      mem_op   => mem_op,
      vec_read => vec_read,
      pc_addr  => pc_addr,
      vec_addr => vec_addr,
      mem_addr => mem_addr,
      addr     => addr,
      sel      => sel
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

    report "addr_sel_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
