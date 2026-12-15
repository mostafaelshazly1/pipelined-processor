-------------------------------------------------------------------------------
-- File        : wb_stage_tb.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for wb_stage. Self-checking: every check prints PASS/FAIL, the summary is at the end.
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

    -- 1. Check outputs immediately after initial reset
    check(out_port = x"00000000", "Init reset: out_port = 0x00000000");
    check(reg_write = '0', "Init reset: reg_write = 0");
    check(is_ret_load = '0', "Init reset: is_ret_load = 0");
    check(is_int_vec = '0', "Init reset: is_int_vec = 0");
    check(int_idx = '0', "Init reset: int_idx = 0");

    -- 2. ALU writeback (mtor = 0 -> wb_data selects result, not q)
    wb_ctrl    <= (reg_write => '1', out_en => '0', is_ret_load => '0', is_int_vec => '0');
    mtor       <= '0';
    result     <= x"12345678";
    q          <= x"CAFEBABE";
    rdst       <= "011";
    int_idx_in <= '0';
    wait for 1 ns;
    check(wb_data = x"12345678", "MtoR=0: wb_data selects result");
    check(reg_write = '1', "ALU WB: reg_write = 1");
    check(wr_addr = "011", "ALU WB: wr_addr = R3");
    check(is_ret_load = '0', "ALU WB: is_ret_load = 0");
    check(is_int_vec = '0', "ALU WB: is_int_vec = 0");
    wait until falling_edge(clk);
    check(out_port = x"00000000", "ALU WB (out_en=0): out_port stays 0");

    -- 3. Memory load writeback (mtor = 1 -> wb_data selects q, edge values R7 & all-ones)
    wb_ctrl <= (reg_write => '1', out_en => '0', is_ret_load => '0', is_int_vec => '0');
    mtor    <= '1';
    result  <= x"00000000";
    q       <= x"FFFFFFFF";
    rdst    <= "111";
    wait for 1 ns;
    check(wb_data = x"FFFFFFFF", "MtoR=1 (R7): wb_data selects q = 0xFFFFFFFF");
    check(reg_write = '1', "Load WB (R7): reg_write = 1");
    check(wr_addr = "111", "Load WB (R7): wr_addr = R7");

    -- 4. Load writeback to R0 with zero data (R0 is writable)
    result  <= x"AAAAAAAA";
    q       <= x"00000000";
    rdst    <= "000";
    wait for 1 ns;
    check(wb_data = x"00000000", "MtoR=1 (R0): wb_data selects q = 0x00000000");
    check(wr_addr = "000", "Load WB (R0): wr_addr = R0");
    wait until falling_edge(clk);
    check(out_port = x"00000000", "Load WB (out_en=0): out_port still 0");

    -- 5. OUT instruction (out_en = 1): synchronous capture on rising edge
    wb_ctrl <= (reg_write => '0', out_en => '1', is_ret_load => '0', is_int_vec => '0');
    mtor    <= '0';
    result  <= x"DEADBEEF";
    q       <= x"11111111";
    rdst    <= "101";
    wait for 1 ns;
    check(out_port = x"00000000", "OUT before rising edge: out_port unchanged");
    check(reg_write = '0', "OUT: reg_write = 0");
    wait until falling_edge(clk);
    check(out_port = x"DEADBEEF", "OUT after rising edge: out_port = 0xDEADBEEF");

    -- 6. Hold OUT.PORT when out_en = 0 even as result changes
    wb_ctrl <= WB_NOP;
    result  <= x"5555AAAA";
    wait until falling_edge(clk);
    check(out_port = x"DEADBEEF", "out_en=0: out_port holds 0xDEADBEEF");

    -- 7. OUT reads result directly (independent of mtor / q) and handles all-ones
    wb_ctrl <= (reg_write => '0', out_en => '1', is_ret_load => '0', is_int_vec => '0');
    mtor    <= '1';
    result  <= x"FFFFFFFF";
    q       <= x"00000000";
    wait until falling_edge(clk);
    check(out_port = x"FFFFFFFF", "OUT (edge all-ones): out_port loads result = 0xFFFFFFFF");
    check(wb_data = x"00000000", "MtoR=1 while OUT: wb_data still selects q");

    -- 8. RET / RTI: is_ret_load = 1, mtor = 1, out_port holds
    wb_ctrl <= (reg_write => '0', out_en => '0', is_ret_load => '1', is_int_vec => '0');
    mtor    <= '1';
    result  <= x"00000000";
    q       <= x"00000018";
    wait until falling_edge(clk);
    check(is_ret_load = '1', "RET/RTI: is_ret_load = 1");
    check(is_int_vec = '0', "RET/RTI: is_int_vec = 0");
    check(reg_write = '0', "RET/RTI: reg_write = 0");
    check(wb_data = x"00000018", "RET/RTI: wb_data = q (0x00000018)");
    check(out_port = x"FFFFFFFF", "RET/RTI: out_port holds 0xFFFFFFFF");

    -- 9. INT 0 and INT 1 / HW-INT: is_int_vec and int_idx pass-through
    wb_ctrl    <= (reg_write => '0', out_en => '0', is_ret_load => '0', is_int_vec => '1');
    mtor       <= '0';
    int_idx_in <= '0';
    wait for 1 ns;
    check(is_int_vec = '1', "INT 0: is_int_vec = 1");
    check(is_ret_load = '0', "INT 0: is_ret_load = 0");
    check(int_idx = '0', "INT 0: int_idx = 0");

    int_idx_in <= '1';
    wait for 1 ns;
    check(is_int_vec = '1', "INT 1: is_int_vec = 1");
    check(int_idx = '1', "INT 1: int_idx = 1");

    wb_ctrl    <= WB_NOP;
    int_idx_in <= '0';
    wait until falling_edge(clk);
    check(is_int_vec = '0', "After INT: is_int_vec = 0");
    check(int_idx = '0', "After INT: int_idx = 0");

    -- 10. Mid-run 1-cycle synchronous reset clears OUT.PORT even when out_en = 1
    rst     <= '1';
    wb_ctrl <= (reg_write => '0', out_en => '1', is_ret_load => '0', is_int_vec => '0');
    result  <= x"CAFEBABE";
    wait for 1 ns;
    check(out_port = x"FFFFFFFF", "Synchronous reset: out_port unchanged before rising edge");
    wait until falling_edge(clk);
    check(out_port = x"00000000", "Mid-run reset: out_port cleared to 0 despite out_en=1");

    -- 11. Release 1-cycle reset: OUT.PORT captures immediately on next rising edge
    rst     <= '0';
    wb_ctrl <= (reg_write => '0', out_en => '1', is_ret_load => '0', is_int_vec => '0');
    result  <= x"00001235";
    wait until falling_edge(clk);
    check(out_port = x"00001235", "Post-reset recovery: out_port = 0x00001235");

    report "wb_stage_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
