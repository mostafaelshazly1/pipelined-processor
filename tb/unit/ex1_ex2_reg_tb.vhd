-------------------------------------------------------------------------------
-- File        : ex1_ex2_reg_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for ex1_ex2_reg. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Load and flush.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ex1_ex2_reg_tb is
end entity ex1_ex2_reg_tb;

architecture sim of ex1_ex2_reg_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk         : std_logic := '0';
  signal rst         : std_logic := '0';
  signal flush       : std_logic := '0';
  signal ex2_ctrl_in : ex2_ctrl_t := EX2_NOP;
  signal mem_ctrl_in : mem_ctrl_t := MEM_NOP;
  signal wb_ctrl_in  : wb_ctrl_t := WB_NOP;
  signal pred_in     : std_logic := '0';
  signal pc_field_in : addr_t := (others => '0');
  signal result_in   : word_t := (others => '0');
  signal data2_in    : word_t := (others => '0');
  signal imm12_in    : addr_t := (others => '0');
  signal rdst_in     : reg_t := (others => '0');
  signal ex2_ctrl    : ex2_ctrl_t := EX2_NOP;
  signal mem_ctrl    : mem_ctrl_t := MEM_NOP;
  signal wb_ctrl     : wb_ctrl_t := WB_NOP;
  signal pred        : std_logic := '0';
  signal pc_field    : addr_t := (others => '0');
  signal result      : word_t := (others => '0');
  signal data2       : word_t := (others => '0');
  signal imm12       : addr_t := (others => '0');
  signal rdst        : reg_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.ex1_ex2_reg
    port map (
      clk         => clk,
      rst         => rst,
      flush       => flush,
      ex2_ctrl_in => ex2_ctrl_in,
      mem_ctrl_in => mem_ctrl_in,
      wb_ctrl_in  => wb_ctrl_in,
      pred_in     => pred_in,
      pc_field_in => pc_field_in,
      result_in   => result_in,
      data2_in    => data2_in,
      imm12_in    => imm12_in,
      rdst_in     => rdst_in,
      ex2_ctrl    => ex2_ctrl,
      mem_ctrl    => mem_ctrl,
      wb_ctrl     => wb_ctrl,
      pred        => pred,
      pc_field    => pc_field,
      result      => result,
      data2       => data2,
      imm12       => imm12,
      rdst        => rdst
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

    report "ex1_ex2_reg_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
