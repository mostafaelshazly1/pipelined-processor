-------------------------------------------------------------------------------
-- File        : ex2_mem_reg_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for ex2_mem_reg (54 bits). Self-checking.
-- TODO        :
--   * Load and reset (reset clears mem_ctrl and wb_ctrl; data fields need not reset).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ex2_mem_reg_tb is
end entity ex2_mem_reg_tb;

architecture sim of ex2_mem_reg_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk         : std_logic := '0';
  signal rst         : std_logic := '0';
  signal mem_ctrl_in : mem_ctrl_t := MEM_NOP;
  signal wb_ctrl_in  : wb_ctrl_t := WB_NOP;
  signal result_in   : word_t := (others => '0');
  signal mem_addr_in : addr_t := (others => '0');
  signal rdst_in     : reg_t := (others => '0');
  signal int_idx_in  : std_logic := '0';
  signal mem_ctrl    : mem_ctrl_t := MEM_NOP;
  signal wb_ctrl     : wb_ctrl_t := WB_NOP;
  signal result      : word_t := (others => '0');
  signal mem_addr    : addr_t := (others => '0');
  signal rdst        : reg_t := (others => '0');
  signal int_idx     : std_logic := '0';
  signal sim_done : boolean := false;
begin

  dut : entity work.ex2_mem_reg
    port map (
      clk         => clk,
      rst         => rst,
      mem_ctrl_in => mem_ctrl_in,
      wb_ctrl_in  => wb_ctrl_in,
      result_in   => result_in,
      mem_addr_in => mem_addr_in,
      rdst_in     => rdst_in,
      int_idx_in  => int_idx_in,
      mem_ctrl    => mem_ctrl,
      wb_ctrl     => wb_ctrl,
      result      => result,
      mem_addr    => mem_addr,
      rdst        => rdst,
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

    report "ex2_mem_reg_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
