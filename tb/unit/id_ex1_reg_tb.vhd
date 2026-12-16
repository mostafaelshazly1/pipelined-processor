-------------------------------------------------------------------------------
-- File        : id_ex1_reg_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for id_ex1_reg (117/118 bits). Self-checking.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity id_ex1_reg_tb is
end entity id_ex1_reg_tb;

architecture sim of id_ex1_reg_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk         : std_logic := '0';
  signal rst         : std_logic := '0';
  signal flush       : std_logic := '0';
  signal ctrl_in     : ctrl_t := CTRL_NOP;
  signal pred_in     : std_logic := '0';
  signal pc_field_in : addr_t := (others => '0');
  signal data1_in    : word_t := (others => '0');
  signal data2_in    : word_t := (others => '0');
  signal imm12_in    : addr_t := (others => '0');
  signal rdst_in     : reg_t := (others => '0');
  signal rs1_in      : reg_t := (others => '0');
  signal rs2_in      : reg_t := (others => '0');
  signal ctrl        : ctrl_t := CTRL_NOP;
  signal pred        : std_logic := '0';
  signal pc_field    : addr_t := (others => '0');
  signal data1       : word_t := (others => '0');
  signal data2       : word_t := (others => '0');
  signal imm12       : addr_t := (others => '0');
  signal rdst        : reg_t := (others => '0');
  signal rs1         : reg_t := (others => '0');
  signal rs2         : reg_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.id_ex1_reg
    port map (
      clk         => clk,
      rst         => rst,
      flush       => flush,
      ctrl_in     => ctrl_in,
      pred_in     => pred_in,
      pc_field_in => pc_field_in,
      data1_in    => data1_in,
      data2_in    => data2_in,
      imm12_in    => imm12_in,
      rdst_in     => rdst_in,
      rs1_in      => rs1_in,
      rs2_in      => rs2_in,
      ctrl        => ctrl,
      pred        => pred,
      pc_field    => pc_field,
      data1       => data1,
      data2       => data2,
      imm12       => imm12,
      rdst        => rdst,
      rs1         => rs1,
      rs2         => rs2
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
    variable active_ctrl : ctrl_t;
  begin
    active_ctrl := (
      ex1 => (alu_op => ALU_ADD, alu_src => '1', flag_op => FLAGOP_ZNC, swap_b => '1'),
      ex2 => (jcc_op => JCC_Z, sp_op => SPOP_DEC, store_sel => '1', restore_ccr => '1'),
      mem => (mem_read => '1', mem_write => '1'),
      wb  => (reg_write => '1', out_en => '1', is_ret_load => '1', is_int_vec => '1')
    );

    ---------------------------------------------------------------------------
    -- 1. Reset clears ctrl to CTRL_NOP and pred to '0'
    ---------------------------------------------------------------------------
    ctrl_in <= active_ctrl;
    pred_in <= '1';
    rst     <= '1';
    wait for 1 * CLK_PERIOD;
    wait until falling_edge(clk);
    check(ctrl = CTRL_NOP, "reset sets ctrl to CTRL_NOP");
    check(pred = '0', "reset sets pred to '0'");
    rst <= '0';

    ---------------------------------------------------------------------------
    -- 2. Normal load captures all fields on rising_edge(clk)
    ---------------------------------------------------------------------------
    ctrl_in     <= active_ctrl;
    pred_in     <= '1';
    pc_field_in <= x"123";
    data1_in    <= x"CAFEBABE";
    data2_in    <= x"DEADBEEF";
    imm12_in    <= x"456";
    rdst_in     <= "101";
    rs1_in      <= "011";
    rs2_in      <= "110";
    wait for 1 ns;
    check(ctrl = CTRL_NOP, "ctrl does not update before rising_edge(clk)");

    wait until rising_edge(clk);
    wait for 1 ns;
    check(ctrl = active_ctrl, "load captures ctrl");
    check(pred = '1', "load captures pred = '1'");
    check(pc_field = x"123", "load captures pc_field");
    check(data1 = x"CAFEBABE", "load captures data1");
    check(data2 = x"DEADBEEF", "load captures data2");
    check(imm12 = x"456", "load captures imm12");
    check(rdst = "101", "load captures rdst");
    check(rs1 = "011", "load captures rs1");
    check(rs2 = "110", "load captures rs2");

    ---------------------------------------------------------------------------
    -- 3. Edge values: all-ones and all-zeros
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    pred_in     <= '0';
    pc_field_in <= (others => '1');
    data1_in    <= (others => '1');
    data2_in    <= (others => '0');
    imm12_in    <= (others => '1');
    rdst_in     <= "111";
    rs1_in      <= "000";
    rs2_in      <= "111";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pred = '0', "load captures pred = '0'");
    check(pc_field = x"FFF", "load captures pc_field all-ones (4095)");
    check(data1 = x"FFFFFFFF", "load captures data1 all-ones");
    check(data2 = x"00000000", "load captures data2 all-zeros");
    check(imm12 = x"FFF", "load captures imm12 all-ones");
    check(rdst = "111" and rs1 = "000" and rs2 = "111", "load captures edge register indices");

    ---------------------------------------------------------------------------
    -- 4. Flush clears ctrl and pred even when active inputs are driven
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    flush       <= '1';
    ctrl_in     <= active_ctrl;
    pred_in     <= '1';
    pc_field_in <= x"ABC";
    data1_in    <= x"11223344";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ctrl = CTRL_NOP, "flush sets ctrl to CTRL_NOP");
    check(pred = '0', "flush sets pred to '0'");

    ---------------------------------------------------------------------------
    -- 5. Resume normal load after flush deasserts
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    flush   <= '0';
    ctrl_in <= active_ctrl;
    pred_in <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ctrl = active_ctrl, "normal load resumes after flush");
    check(pred = '1', "pred loads again after flush");

    ---------------------------------------------------------------------------
    -- 6. 1-cycle mid-run reset clears ctrl and pred
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    rst     <= '1';
    ctrl_in <= active_ctrl;
    pred_in <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ctrl = CTRL_NOP, "1-cycle mid-run reset sets ctrl to CTRL_NOP");
    check(pred = '0', "1-cycle mid-run reset sets pred to '0'");

    ---------------------------------------------------------------------------
    -- 7. Simultaneous rst and flush
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    rst   <= '1';
    flush <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ctrl = CTRL_NOP and pred = '0', "simultaneous rst and flush clears ctrl and pred");
    rst   <= '0';
    flush <= '0';

    report "id_ex1_reg_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
