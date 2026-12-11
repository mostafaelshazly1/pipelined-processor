-------------------------------------------------------------------------------
-- File        : branch_unit_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for branch_unit. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * All 3 conditions x flag 0/1 x pred 0/1.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity branch_unit_tb is
end entity branch_unit_tb;

architecture sim of branch_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal is_jcc        : std_logic := '0';
  signal cond          : sel2_t := (others => '0');
  signal pred          : std_logic := '0';
  signal flags         : flags_t := (others => '0');
  signal pc_field      : addr_t := (others => '0');
  signal imm12         : addr_t := (others => '0');
  signal mispredict    : std_logic := '0';
  signal redir_target  : addr_t := (others => '0');
  signal clr_flag      : flags_t := (others => '0');
  signal bht_upd_en    : std_logic := '0';
  signal bht_upd_idx   : bhtidx_t := (others => '0');
  signal bht_upd_taken : std_logic := '0';
  signal sim_done : boolean := false;
begin

  dut : entity work.branch_unit
    port map (
      is_jcc        => is_jcc,
      cond          => cond,
      pred          => pred,
      flags         => flags,
      pc_field      => pc_field,
      imm12         => imm12,
      mispredict    => mispredict,
      redir_target  => redir_target,
      clr_flag      => clr_flag,
      bht_upd_en    => bht_upd_en,
      bht_upd_idx   => bht_upd_idx,
      bht_upd_taken => bht_upd_taken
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

    report "branch_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
