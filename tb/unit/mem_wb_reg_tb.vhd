-------------------------------------------------------------------------------
-- File        : mem_wb_reg_tb.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for mem_wb_reg (41 bits). Self-checking.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity mem_wb_reg_tb is
end entity mem_wb_reg_tb;

architecture sim of mem_wb_reg_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk        : std_logic := '0';
  signal rst        : std_logic := '0';
  signal wb_ctrl_in : wb_ctrl_t := WB_NOP;
  signal mtor_in    : std_logic := '0';
  signal result_in  : word_t := (others => '0');
  signal rdst_in    : reg_t := (others => '0');
  signal int_idx_in : std_logic := '0';
  signal wb_ctrl    : wb_ctrl_t := WB_NOP;
  signal mtor       : std_logic := '0';
  signal result     : word_t := (others => '0');
  signal rdst       : reg_t := (others => '0');
  signal int_idx    : std_logic := '0';
  signal sim_done : boolean := false;
begin

  dut : entity work.mem_wb_reg
    port map (
      clk        => clk,
      rst        => rst,
      wb_ctrl_in => wb_ctrl_in,
      mtor_in    => mtor_in,
      result_in  => result_in,
      rdst_in    => rdst_in,
      int_idx_in => int_idx_in,
      wb_ctrl    => wb_ctrl,
      mtor       => mtor,
      result     => result,
      rdst       => rdst,
      int_idx    => int_idx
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

    -- 1. Check outputs immediately after initial reset
    check(wb_ctrl = WB_NOP, "Init reset: wb_ctrl = WB_NOP");
    check(mtor = '0', "Init reset: mtor = 0");

    -- 2. Register ALU writeback instruction (also verify rising-edge triggering)
    wb_ctrl_in <= (reg_write => '1', out_en => '0', is_ret_load => '0', is_int_vec => '0');
    mtor_in    <= '0';
    result_in  <= x"12345678";
    rdst_in    <= "011";
    int_idx_in <= '0';
    wait for 1 ns;
    check(wb_ctrl = WB_NOP, "Before rising edge: wb_ctrl still WB_NOP");
    check(mtor = '0', "Before rising edge: mtor still 0");

    wait until falling_edge(clk);
    check(wb_ctrl.reg_write = '1' and wb_ctrl.out_en = '0' and
          wb_ctrl.is_ret_load = '0' and wb_ctrl.is_int_vec = '0',
          "ALU WB: wb_ctrl latched");
    check(mtor = '0', "ALU WB: mtor = 0");
    check(result = x"12345678", "ALU WB: result = 0x12345678");
    check(rdst = "011", "ALU WB: rdst = R3");
    check(int_idx = '0', "ALU WB: int_idx = 0");

    -- 3. Load instruction (LDD / POP): mtor = 1, edge values R7 and all-ones result
    wb_ctrl_in <= (reg_write => '1', out_en => '0', is_ret_load => '0', is_int_vec => '0');
    mtor_in    <= '1';
    result_in  <= x"FFFFFFFF";
    rdst_in    <= "111";
    int_idx_in <= '0';
    wait until falling_edge(clk);
    check(wb_ctrl.reg_write = '1', "Load WB: reg_write = 1");
    check(mtor = '1', "Load WB: mtor = 1");
    check(result = x"FFFFFFFF", "Load WB: result = 0xFFFFFFFF");
    check(rdst = "111", "Load WB: rdst = R7");
    check(int_idx = '0', "Load WB: int_idx = 0");

    -- 4. INT 1 vector request (is_int_vec = 1, int_idx = 1, edge R0 and zero result)
    wb_ctrl_in <= (reg_write => '0', out_en => '0', is_ret_load => '0', is_int_vec => '1');
    mtor_in    <= '0';
    result_in  <= x"00000000";
    rdst_in    <= "000";
    int_idx_in <= '1';
    wait until falling_edge(clk);
    check(wb_ctrl.reg_write = '0' and wb_ctrl.is_int_vec = '1', "INT 1: wb_ctrl latched");
    check(mtor = '0', "INT 1: mtor = 0");
    check(result = x"00000000", "INT 1: result = 0x00000000");
    check(rdst = "000", "INT 1: rdst = R0");
    check(int_idx = '1', "INT 1: int_idx = 1");

    -- 5. OUT instruction (out_en = 1)
    wb_ctrl_in <= (reg_write => '0', out_en => '1', is_ret_load => '0', is_int_vec => '0');
    mtor_in    <= '0';
    result_in  <= x"CAFEBABE";
    rdst_in    <= "101";
    int_idx_in <= '0';
    wait until falling_edge(clk);
    check(wb_ctrl.out_en = '1' and wb_ctrl.reg_write = '0', "OUT: wb_ctrl.out_en = 1");
    check(result = x"CAFEBABE", "OUT: result = 0xCAFEBABE");
    check(rdst = "101", "OUT: rdst = R5");

    -- 6. RET / RTI instruction (is_ret_load = 1, mtor = 1)
    wb_ctrl_in <= (reg_write => '0', out_en => '0', is_ret_load => '1', is_int_vec => '0');
    mtor_in    <= '1';
    result_in  <= x"00000025";
    rdst_in    <= "001";
    int_idx_in <= '0';
    wait until falling_edge(clk);
    check(wb_ctrl.is_ret_load = '1', "RET/RTI: is_ret_load = 1");
    check(mtor = '1', "RET/RTI: mtor = 1");
    check(result = x"00000025", "RET/RTI: result = 0x00000025");

    -- 7. Load all control bits = 1 before mid-run 1-cycle reset
    wb_ctrl_in <= (reg_write => '1', out_en => '1', is_ret_load => '1', is_int_vec => '1');
    mtor_in    <= '1';
    result_in  <= x"DEADBEEF";
    rdst_in    <= "110";
    int_idx_in <= '1';
    wait until falling_edge(clk);
    check(wb_ctrl.reg_write = '1' and wb_ctrl.out_en = '1' and
          wb_ctrl.is_ret_load = '1' and wb_ctrl.is_int_vec = '1',
          "All-1s ctrl latched before reset");
    check(mtor = '1', "All-1s mtor latched before reset");

    -- 8. Mid-run 1-cycle synchronous reset while active inputs are driven
    rst        <= '1';
    wb_ctrl_in <= (reg_write => '1', out_en => '1', is_ret_load => '1', is_int_vec => '1');
    mtor_in    <= '1';
    result_in  <= x"A5A5A5A5";
    rdst_in    <= "101";
    int_idx_in <= '1';
    wait for 1 ns;
    check(wb_ctrl.reg_write = '1' and mtor = '1',
          "Synchronous reset: outputs unchanged before rising edge");

    wait until falling_edge(clk);
    check(wb_ctrl = WB_NOP, "Mid-run reset: wb_ctrl cleared to WB_NOP");
    check(mtor = '0', "Mid-run reset: mtor cleared to 0");
    check(result = x"A5A5A5A5", "Mid-run reset: un-reset result still captures result_in");
    check(rdst = "101", "Mid-run reset: un-reset rdst still captures rdst_in");
    check(int_idx = '1', "Mid-run reset: un-reset int_idx still captures int_idx_in");

    -- 9. Release 1-cycle reset: normal capture resumes immediately on next rising edge
    rst        <= '0';
    wb_ctrl_in <= (reg_write => '1', out_en => '0', is_ret_load => '0', is_int_vec => '0');
    mtor_in    <= '0';
    result_in  <= x"00000042";
    rdst_in    <= "010";
    int_idx_in <= '0';
    wait until falling_edge(clk);
    check(wb_ctrl.reg_write = '1' and wb_ctrl.out_en = '0' and
          wb_ctrl.is_ret_load = '0' and wb_ctrl.is_int_vec = '0',
          "Post-reset recovery: wb_ctrl captured");
    check(mtor = '0', "Post-reset recovery: mtor = 0");
    check(result = x"00000042", "Post-reset recovery: result = 0x00000042");
    check(rdst = "010", "Post-reset recovery: rdst = R2");
    check(int_idx = '0', "Post-reset recovery: int_idx = 0");

    report "mem_wb_reg_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
