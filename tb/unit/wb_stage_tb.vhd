-------------------------------------------------------------------------------
-- File        : wb_stage_tb.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for wb_stage. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * mtor 0 and 1.
--   * OUT writes the port only when wb_ctrl.out_en = 1.
--   * int_idx passes int_idx_in through for INT 0 / INT 1.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity wb_stage_tb is
end entity wb_stage_tb;

architecture sim of wb_stage_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk         : std_logic := '0';
  signal rst         : std_logic := '0';
  signal wb_ctrl     : wb_ctrl_t := WB_NOP;
  signal mtor        : std_logic := '0';
  signal int_idx_in  : std_logic := '0';
  signal result      : word_t := (others => '0');
  signal rdst        : reg_t := (others => '0');
  signal q           : word_t := (others => '0');
  signal wb_data     : word_t := (others => '0');
  signal reg_write   : std_logic := '0';
  signal wr_addr     : reg_t := (others => '0');
  signal out_port    : word_t := (others => '0');
  signal is_ret_load : std_logic := '0';
  signal is_int_vec  : std_logic := '0';
  signal int_idx     : std_logic := '0';
  signal sim_done : boolean := false;
begin

  dut : entity work.wb_stage
    port map (
      clk         => clk,
      rst         => rst,
      wb_ctrl     => wb_ctrl,
      mtor        => mtor,
      int_idx_in  => int_idx_in,
      result      => result,
      rdst        => rdst,
      q           => q,
      wb_data     => wb_data,
      reg_write   => reg_write,
      wr_addr     => wr_addr,
      out_port    => out_port,
      is_ret_load => is_ret_load,
      is_int_vec  => is_int_vec,
      int_idx     => int_idx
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
    wait for 1 * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';

    ---------------------------------------------------------------------------
    -- TODO: test cases. Pattern:
    --   <drive inputs>;
    --   wait for CLK_PERIOD;          (or: wait until falling_edge(clk);)
    --   check(<output> = <expected>, "what this checks");
    ---------------------------------------------------------------------------

    report "wb_stage_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
