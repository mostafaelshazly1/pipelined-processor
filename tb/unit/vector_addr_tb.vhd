-------------------------------------------------------------------------------
-- File        : vector_addr_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for vector_addr. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * All four results: 0, 1, 2, 3.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity vector_addr_tb is
end entity vector_addr_tb;

architecture sim of vector_addr_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal vec_sel  : sel2_t := (others => '0');
  signal int_idx  : std_logic := '0';
  signal vec_addr : addr_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.vector_addr
    port map (
      vec_sel  => vec_sel,
      int_idx  => int_idx,
      vec_addr => vec_addr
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

    report "vector_addr_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
