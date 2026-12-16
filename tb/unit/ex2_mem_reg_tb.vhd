-------------------------------------------------------------------------------
-- File        : ex2_mem_reg_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for ex2_mem_reg (54 bits). Self-checking.
--   Covers load (including int_idx), the register holding its value until the clock edge,
--   and reset clearing mem_ctrl and wb_ctrl. The data fields are not reset in the design,
--   so they are only checked when loaded. There is no flush: EX2 is never flushed.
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

    procedure tick is
    begin
      wait until rising_edge(clk);
      wait until falling_edge(clk);
    end procedure;

    constant MEM_A : mem_ctrl_t := (mem_read => '1', mem_write => '1');
    constant WB_A  : wb_ctrl_t  := (reg_write => '1', out_en => '1', is_ret_load => '1', is_int_vec => '1');
    constant MEM_B : mem_ctrl_t := (mem_read => '0', mem_write => '1');
    constant WB_B  : wb_ctrl_t  := (reg_write => '0', out_en => '1', is_ret_load => '0', is_int_vec => '0');

    procedure drive_a is
    begin
      mem_ctrl_in <= MEM_A; wb_ctrl_in <= WB_A;
      result_in <= x"CAFEBABE"; mem_addr_in <= x"FFE"; rdst_in <= "110"; int_idx_in <= '1';
    end procedure;

    procedure drive_b is
    begin
      mem_ctrl_in <= MEM_B; wb_ctrl_in <= WB_B;
      result_in <= x"0BADF00D"; mem_addr_in <= x"001"; rdst_in <= "011"; int_idx_in <= '0';
    end procedure;

    procedure check_a(tag : string) is
    begin
      check(mem_ctrl = MEM_A, tag & ": mem_ctrl");
      check(wb_ctrl = WB_A,   tag & ": wb_ctrl");
      check(result = x"CAFEBABE", tag & ": result");
      check(mem_addr = x"FFE",    tag & ": mem_addr");
      check(rdst = "110",         tag & ": rdst");
      check(int_idx = '1',        tag & ": int_idx");
    end procedure;
  begin
    rst <= '1';
    wait for 1 * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';

    ---------------------------------------------------------------------------
    -- After reset the control fields are a bubble
    ---------------------------------------------------------------------------
    check(mem_ctrl = MEM_NOP, "after reset: mem_ctrl cleared");
    check(wb_ctrl = WB_NOP,   "after reset: wb_ctrl cleared");

    ---------------------------------------------------------------------------
    -- Load
    ---------------------------------------------------------------------------
    drive_a;
    tick;
    check_a("load A");

    ---------------------------------------------------------------------------
    -- The outputs only change at the clock edge
    ---------------------------------------------------------------------------
    drive_b;
    wait for 1 ns;
    check_a("inputs changed, no edge yet");
    tick;
    check(mem_ctrl = MEM_B, "load B: mem_ctrl");
    check(wb_ctrl = WB_B,   "load B: wb_ctrl");
    check(result = x"0BADF00D", "load B: result");
    check(mem_addr = x"001",    "load B: mem_addr");
    check(rdst = "011",         "load B: rdst");
    check(int_idx = '0',        "load B: int_idx falls back to 0");

    ---------------------------------------------------------------------------
    -- Reset clears mem_ctrl and wb_ctrl even with non-zero inputs
    ---------------------------------------------------------------------------
    drive_a; rst <= '1';
    tick;
    check(mem_ctrl = MEM_NOP, "reset: mem_ctrl cleared");
    check(wb_ctrl = WB_NOP,   "reset: wb_ctrl cleared");
    rst <= '0';
    tick;
    check_a("load after reset");


    report "ex2_mem_reg_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
