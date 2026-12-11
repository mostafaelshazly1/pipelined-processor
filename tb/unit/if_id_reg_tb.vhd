-------------------------------------------------------------------------------
-- File        : if_id_reg_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for if_id_reg. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Load, hold, flush.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity if_id_reg_tb is
end entity if_id_reg_tb;

architecture sim of if_id_reg_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk         : std_logic := '0';
  signal rst         : std_logic := '0';
  signal en          : std_logic := '0';
  signal flush       : std_logic := '0';
  signal pc_field_in : addr_t := (others => '0');
  signal valid_in    : std_logic := '0';
  signal int_inj_in  : std_logic := '0';
  signal pc_field    : addr_t := (others => '0');
  signal valid       : std_logic := '0';
  signal int_inj     : std_logic := '0';
  signal sim_done : boolean := false;
begin

  dut : entity work.if_id_reg
    port map (
      clk         => clk,
      rst         => rst,
      en          => en,
      flush       => flush,
      pc_field_in => pc_field_in,
      valid_in    => valid_in,
      int_inj_in  => int_inj_in,
      pc_field    => pc_field,
      valid       => valid,
      int_inj     => int_inj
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

    report "if_id_reg_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
