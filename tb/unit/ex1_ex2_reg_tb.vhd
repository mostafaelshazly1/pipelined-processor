-------------------------------------------------------------------------------
-- File        : ex1_ex2_reg_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for ex1_ex2_reg (71/72 bits). Self-checking.
--   Covers load, the register holding its value until the clock edge, flush and reset
--   clearing the control fields and pred (a bubble), and loading again afterwards.
--   Also verify synchronous reset of the forwarded result.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ex1_ex2_reg_tb is
end entity ex1_ex2_reg_tb;

architecture sim of ex1_ex2_reg_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk           : std_logic := '0';
  signal rst           : std_logic := '0';
  signal flush         : std_logic := '0';
  signal ex2_ctrl_in   : ex2_ctrl_t := EX2_NOP;
  signal mem_ctrl_in   : mem_ctrl_t := MEM_NOP;
  signal wb_ctrl_in    : wb_ctrl_t := WB_NOP;
  signal pred_in       : std_logic := '0';
  signal pc_or_base_in : addr_t := (others => '0');
  signal result_in     : word_t := (others => '0');
  signal imm12_in      : addr_t := (others => '0');
  signal rdst_in       : reg_t := (others => '0');
  signal ex2_ctrl      : ex2_ctrl_t := EX2_NOP;
  signal mem_ctrl      : mem_ctrl_t := MEM_NOP;
  signal wb_ctrl       : wb_ctrl_t := WB_NOP;
  signal pred          : std_logic := '0';
  signal pc_or_base    : addr_t := (others => '0');
  signal result        : word_t := (others => '0');
  signal imm12         : addr_t := (others => '0');
  signal rdst          : reg_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.ex1_ex2_reg
    port map (
      clk           => clk,
      rst           => rst,
      flush         => flush,
      ex2_ctrl_in   => ex2_ctrl_in,
      mem_ctrl_in   => mem_ctrl_in,
      wb_ctrl_in    => wb_ctrl_in,
      pred_in       => pred_in,
      pc_or_base_in => pc_or_base_in,
      result_in     => result_in,
      imm12_in      => imm12_in,
      rdst_in       => rdst_in,
      ex2_ctrl      => ex2_ctrl,
      mem_ctrl      => mem_ctrl,
      wb_ctrl       => wb_ctrl,
      pred          => pred,
      pc_or_base    => pc_or_base,
      result        => result,
      imm12         => imm12,
      rdst          => rdst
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

    constant EX2_A : ex2_ctrl_t := (jcc_op => JCC_C, sp_op => SPOP_INC, store_sel => '1', restore_ccr => '1');
    constant MEM_A : mem_ctrl_t := (mem_read => '1', mem_write => '1');
    constant WB_A  : wb_ctrl_t  := (reg_write => '1', out_en => '1', is_ret_load => '1', is_int_vec => '1');
    constant EX2_B : ex2_ctrl_t := (jcc_op => JCC_Z, sp_op => SPOP_DEC, store_sel => '0', restore_ccr => '0');
    constant MEM_B : mem_ctrl_t := (mem_read => '1', mem_write => '0');
    constant WB_B  : wb_ctrl_t  := (reg_write => '1', out_en => '0', is_ret_load => '0', is_int_vec => '1');

    procedure drive_a is
    begin
      ex2_ctrl_in <= EX2_A; mem_ctrl_in <= MEM_A; wb_ctrl_in <= WB_A; pred_in <= '1';
      pc_or_base_in <= x"ABC"; result_in <= x"DEADBEEF"; imm12_in <= x"123"; rdst_in <= "101";
    end procedure;

    procedure drive_b is
    begin
      ex2_ctrl_in <= EX2_B; mem_ctrl_in <= MEM_B; wb_ctrl_in <= WB_B; pred_in <= '0';
      pc_or_base_in <= x"543"; result_in <= x"12345678"; imm12_in <= x"FED"; rdst_in <= "010";
    end procedure;

    procedure check_a(tag : string) is
    begin
      check(ex2_ctrl = EX2_A, tag & ": ex2_ctrl");
      check(mem_ctrl = MEM_A, tag & ": mem_ctrl");
      check(wb_ctrl = WB_A,   tag & ": wb_ctrl");
      check(pred = '1',       tag & ": pred");
      check(pc_or_base = x"ABC",      tag & ": pc_or_base");
      check(result = x"DEADBEEF",     tag & ": result");
      check(imm12 = x"123",           tag & ": imm12");
      check(rdst = "101",             tag & ": rdst");
    end procedure;

    procedure check_bubble(tag : string) is
    begin
      check(ex2_ctrl = EX2_NOP, tag & ": ex2_ctrl cleared");
      check(mem_ctrl = MEM_NOP, tag & ": mem_ctrl cleared");
      check(wb_ctrl = WB_NOP,   tag & ": wb_ctrl cleared");
      check(pred = '0',         tag & ": pred cleared");
    end procedure;
  begin
    rst <= '1';
    wait for 1 * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';

    ---------------------------------------------------------------------------
    -- After reset the control fields are a bubble
    ---------------------------------------------------------------------------
    check_bubble("after reset");

    ---------------------------------------------------------------------------
    -- Load: every field is captured on the rising edge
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
    check(ex2_ctrl = EX2_B, "load B: ex2_ctrl");
    check(mem_ctrl = MEM_B, "load B: mem_ctrl");
    check(wb_ctrl = WB_B,   "load B: wb_ctrl");
    check(pred = '0',       "load B: pred");
    check(pc_or_base = x"543",  "load B: pc_or_base");
    check(result = x"12345678", "load B: result");
    check(imm12 = x"FED",       "load B: imm12");
    check(rdst = "010",         "load B: rdst");

    ---------------------------------------------------------------------------
    -- Flush: control fields and pred become a bubble (inputs still non-zero)
    ---------------------------------------------------------------------------
    drive_a; flush <= '1';
    tick;
    check_bubble("flush");
    tick;
    check_bubble("flush held for 2 cycles");

    -- loading works again right after the flush
    flush <= '0';
    tick;
    check_a("load after flush");

    ---------------------------------------------------------------------------
    -- Reset in the middle of a run clears the control fields
    ---------------------------------------------------------------------------
    rst <= '1';
    tick;
    rst <= '0';
    check_bubble("reset");
    check(result = x"00000000", "reset: forwarded EX2 result cleared");
    tick;
    check_a("load after reset");


    report "ex1_ex2_reg_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
