-------------------------------------------------------------------------------
-- File        : register_file_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for register_file. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity register_file_tb is
end entity register_file_tb;

architecture sim of register_file_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk     : std_logic := '0';
  signal rst     : std_logic := '0';
  signal rs1     : reg_t := (others => '0');
  signal rs2     : reg_t := (others => '0');
  signal we      : std_logic := '0';
  signal wr_addr : reg_t := (others => '0');
  signal wr_data : word_t := (others => '0');
  signal data1   : word_t := (others => '0');
  signal data2   : word_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.register_file
    port map (
      clk     => clk,
      rst     => rst,
      rs1     => rs1,
      rs2     => rs2,
      we      => we,
      wr_addr => wr_addr,
      wr_data => wr_data,
      data1   => data1,
      data2   => data2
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
    type expected_t is array (0 to 7) of word_t;
    constant TEST_VALS : expected_t := (
      0 => x"A0000001", -- R0 must be writable
      1 => x"11111111",
      2 => x"22222222",
      3 => x"33333333",
      4 => x"44444444",
      5 => x"55555555",
      6 => x"00000000", -- edge value: all zeros
      7 => x"FFFFFFFF"  -- edge value: all ones on R7
    );
  begin
    rst <= '1';
    wait for 2 * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';

    ---------------------------------------------------------------------------
    -- 1. After reset, R0..R7 all read 0 on both ports
    ---------------------------------------------------------------------------
    for i in 0 to 7 loop
      rs1 <= std_logic_vector(to_unsigned(i, REG_W));
      rs2 <= std_logic_vector(to_unsigned(7 - i, REG_W));
      wait for 1 ns;
      check(data1 = x"00000000" and data2 = x"00000000",
            "post-reset R" & integer'image(i) & " and R" & integer'image(7 - i) & " are 0");
    end loop;

    ---------------------------------------------------------------------------
    -- 2. Write each register R0..R7 and verify both read ports
    ---------------------------------------------------------------------------
    for i in 0 to 7 loop
      wait until falling_edge(clk);
      we      <= '1';
      wr_addr <= std_logic_vector(to_unsigned(i, REG_W));
      wr_data <= TEST_VALS(i);
      wait until rising_edge(clk);
      wait for 1 ns;
    end loop;
    we <= '0';

    for i in 0 to 7 loop
      rs1 <= std_logic_vector(to_unsigned(i, REG_W));
      rs2 <= std_logic_vector(to_unsigned((i + 3) mod 8, REG_W));
      wait for 1 ns;
      check(data1 = TEST_VALS(i), "read back R" & integer'image(i) & " on data1");
      check(data2 = TEST_VALS((i + 3) mod 8), "read back R" & integer'image((i + 3) mod 8) & " on data2");
    end loop;

    -- Same register on both ports simultaneously
    rs1 <= "000";
    rs2 <= "000";
    wait for 1 ns;
    check(data1 = TEST_VALS(0) and data2 = TEST_VALS(0), "read R0 on both ports simultaneously");

    ---------------------------------------------------------------------------
    -- 3. we = 0 does not write and does not bypass
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    we      <= '0';
    wr_addr <= "001";
    wr_data <= x"DEADBEEF";
    rs1     <= "001";
    rs2     <= "001";
    wait for 1 ns;
    check(data1 = TEST_VALS(1) and data2 = TEST_VALS(1), "we = 0 does not bypass wr_data");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(data1 = TEST_VALS(1) and data2 = TEST_VALS(1), "we = 0 does not overwrite R1 on rising edge");

    ---------------------------------------------------------------------------
    -- 4. Same-cycle write-through bypass (rs1 only, rs2 only, and both ports)
    ---------------------------------------------------------------------------
    -- Bypass on rs1 only
    wait until falling_edge(clk);
    we      <= '1';
    wr_addr <= "010";
    wr_data <= x"CAFE0002";
    rs1     <= "010";
    rs2     <= "011";
    wait for 1 ns;
    check(data1 = x"CAFE0002", "bypass on data1 when we=1 and wr_addr=rs1 (before rising edge)");
    check(data2 = TEST_VALS(3), "no spurious bypass on data2 when wr_addr/=rs2");
    wait until rising_edge(clk);
    wait for 1 ns;
    we <= '0';
    wait for 1 ns;
    check(data1 = x"CAFE0002", "R2 latched bypassed value after rising edge");

    -- Bypass on rs2 only
    wait until falling_edge(clk);
    we      <= '1';
    wr_addr <= "100";
    wr_data <= x"BEEF0004";
    rs1     <= "101";
    rs2     <= "100";
    wait for 1 ns;
    check(data1 = TEST_VALS(5), "no spurious bypass on data1 when wr_addr/=rs1");
    check(data2 = x"BEEF0004", "bypass on data2 when we=1 and wr_addr=rs2 (before rising edge)");
    wait until rising_edge(clk);
    wait for 1 ns;
    we <= '0';
    wait for 1 ns;
    check(data2 = x"BEEF0004", "R4 latched bypassed value after rising edge");

    -- Bypass on both ports simultaneously (R0 and R7)
    wait until falling_edge(clk);
    we      <= '1';
    wr_addr <= "000";
    wr_data <= x"12345678";
    rs1     <= "000";
    rs2     <= "000";
    wait for 1 ns;
    check(data1 = x"12345678" and data2 = x"12345678", "bypass on both ports for R0");
    wait until rising_edge(clk);
    wait for 1 ns;
    we <= '0';
    wait for 1 ns;
    check(data1 = x"12345678" and data2 = x"12345678", "R0 latched bypassed value");

    wait until falling_edge(clk);
    we      <= '1';
    wr_addr <= "111";
    wr_data <= x"87654321";
    rs1     <= "111";
    rs2     <= "111";
    wait for 1 ns;
    check(data1 = x"87654321" and data2 = x"87654321", "bypass on both ports for R7");
    wait until rising_edge(clk);
    wait for 1 ns;
    we <= '0';
    wait for 1 ns;
    check(data1 = x"87654321" and data2 = x"87654321", "R7 latched bypassed value");

    ---------------------------------------------------------------------------
    -- 5. 1-cycle mid-run reset clears all registers (takes priority over we=1)
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    rst     <= '1';
    we      <= '1';
    wr_addr <= "011";
    wr_data <= x"99999999";
    wait until rising_edge(clk);
    wait for 1 ns;
    rst <= '0';
    we  <= '0';
    for i in 0 to 7 loop
      rs1 <= std_logic_vector(to_unsigned(i, REG_W));
      rs2 <= std_logic_vector(to_unsigned(i, REG_W));
      wait for 1 ns;
      check(data1 = x"00000000" and data2 = x"00000000",
            "1-cycle mid-run reset clears R" & integer'image(i));
    end loop;

    ---------------------------------------------------------------------------
    -- 6. After a reset: the first write to a register shows on both ports, and
    --    the other registers (which held values before the reset) still read 0
    --    (matters when the storage itself has no reset, e.g. MLAB + valid bits)
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    we <= '1'; wr_addr <= "101"; wr_data <= x"0000ABCD";
    rs1 <= "101"; rs2 <= "010";
    wait for 1 ns;
    check(data1 = x"0000ABCD" and data2 = x"00000000", "first write after reset: bypass on data1, R2 still 0");
    wait until rising_edge(clk);
    wait for 1 ns;
    we <= '0';
    wait for 1 ns;
    check(data1 = x"0000ABCD", "first write after reset: R5 read on data1");
    rs1 <= "000"; rs2 <= "101";
    wait for 1 ns;
    check(data1 = x"00000000" and data2 = x"0000ABCD", "first write after reset: R5 on data2, R0 (stale before reset) still 0");
    for i in 0 to 7 loop
      if i /= 5 then
        rs1 <= std_logic_vector(to_unsigned(i, REG_W));
        rs2 <= std_logic_vector(to_unsigned(i, REG_W));
        wait for 1 ns;
        check(data1 = x"00000000" and data2 = x"00000000",
              "after reset + one write: R" & integer'image(i) & " still reads 0 on both ports");
      end if;
    end loop;

    report "register_file_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
