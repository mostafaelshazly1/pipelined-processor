-------------------------------------------------------------------------------
-- File        : mem_stage_tb.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for mem_stage. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity mem_stage_tb is
end entity mem_stage_tb;

architecture sim of mem_stage_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal rst          : std_logic := '0';
  signal mem_ctrl     : mem_ctrl_t := MEM_NOP;
  signal store_data   : word_t := (others => '0');
  signal mem_addr     : addr_t := (others => '0');
  signal mem_op       : std_logic := '0';
  signal mem_we       : std_logic := '0';
  signal mem_din      : word_t := (others => '0');
  signal mem_addr_out : addr_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.mem_stage
    port map (
      rst          => rst,
      mem_ctrl     => mem_ctrl,
      store_data   => store_data,
      mem_addr     => mem_addr,
      mem_op       => mem_op,
      mem_we       => mem_we,
      mem_din      => mem_din,
      mem_addr_out => mem_addr_out
    );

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
    -- 1. NOP / idle (edge values: all zeros)
    rst        <= '0';
    mem_ctrl   <= MEM_NOP;
    store_data <= (others => '0');
    mem_addr   <= (others => '0');
    wait for CLK_PERIOD;
    check(mem_op = '0', "NOP: mem_op = 0");
    check(mem_we = '0', "NOP: mem_we = 0");
    check(mem_din = x"00000000", "NOP: mem_din passes zero");
    check(mem_addr_out = x"000", "NOP: mem_addr_out passes 0x000");

    -- 2. LDD / POP (read only, normal address)
    rst        <= '0';
    mem_ctrl   <= (mem_read => '1', mem_write => '0');
    store_data <= x"12345678";
    mem_addr   <= x"042";
    wait for CLK_PERIOD;
    check(mem_op = '1', "LDD: mem_op = 1");
    check(mem_we = '0', "LDD: mem_we = 0");
    check(mem_din = x"12345678", "LDD: mem_din passes store_data through");
    check(mem_addr_out = x"042", "LDD: mem_addr_out = 0x042");

    -- 3. POP / RET at top of stack (read only, edge address 4095 = 0xFFF)
    mem_ctrl   <= (mem_read => '1', mem_write => '0');
    store_data <= x"FFFFFFFF";
    mem_addr   <= x"FFF";
    wait for CLK_PERIOD;
    check(mem_op = '1', "POP at 4095: mem_op = 1");
    check(mem_we = '0', "POP at 4095: mem_we = 0");
    check(mem_addr_out = x"FFF", "POP at 4095: mem_addr_out = 0xFFF");

    -- 4. PUSH / STD (write only, store_data pass-through)
    rst        <= '0';
    mem_ctrl   <= (mem_read => '0', mem_write => '1');
    store_data <= x"DEADBEEF";
    mem_addr   <= x"FFF";
    wait for CLK_PERIOD;
    check(mem_op = '1', "PUSH/STD: mem_op = 1");
    check(mem_we = '1', "PUSH/STD: mem_we = 1");
    check(mem_din = x"DEADBEEF", "PUSH/STD: mem_din = 0xDEADBEEF");
    check(mem_addr_out = x"FFF", "PUSH/STD: mem_addr_out = 0xFFF");

    -- 5. STD edge values (all-ones data, address 0)
    store_data <= x"FFFFFFFF";
    mem_addr   <= x"000";
    wait for CLK_PERIOD;
    check(mem_op = '1', "STD edge: mem_op = 1");
    check(mem_we = '1', "STD edge: mem_we = 1");
    check(mem_din = x"FFFFFFFF", "STD edge: mem_din = 0xFFFFFFFF");
    check(mem_addr_out = x"000", "STD edge: mem_addr_out = 0x000");

    -- 6. CALL / INT / HW-INT (write zero-extended PC from EX2 StoreSel mux)
    mem_ctrl   <= (mem_read => '0', mem_write => '1');
    store_data <= x"00000015";
    mem_addr   <= x"FFE";
    wait for CLK_PERIOD;
    check(mem_op = '1', "CALL/INT: mem_op = 1");
    check(mem_we = '1', "CALL/INT: mem_we = 1");
    check(mem_din = x"00000015", "CALL/INT: mem_din passes zero-extended PC");
    check(mem_addr_out = x"FFE", "CALL/INT: mem_addr_out = 0xFFE");

    -- 7. Defensive: both mem_read and mem_write high with rst = 0
    rst        <= '0';
    mem_ctrl   <= (mem_read => '1', mem_write => '1');
    store_data <= x"A5A5A5A5";
    mem_addr   <= x"123";
    wait for CLK_PERIOD;
    check(mem_op = '1', "Read+Write: mem_op = 1");
    check(mem_we = '1', "Read+Write: mem_we = 1");

    -- 8. 1-cycle reset compliance: rst = 1 suppresses read
    rst        <= '1';
    mem_ctrl   <= (mem_read => '1', mem_write => '0');
    store_data <= x"11112222";
    mem_addr   <= x"010";
    wait for CLK_PERIOD;
    check(mem_op = '0', "Reset during read: mem_op forced to 0");
    check(mem_we = '0', "Reset during read: mem_we forced to 0");

    -- 9. 1-cycle reset compliance: rst = 1 suppresses write (never corrupts RAM)
    rst        <= '1';
    mem_ctrl   <= (mem_read => '0', mem_write => '1');
    store_data <= x"CAFEBABE";
    mem_addr   <= x"000";
    wait for CLK_PERIOD;
    check(mem_op = '0', "Reset during write: mem_op forced to 0");
    check(mem_we = '0', "Reset during write: mem_we forced to 0");

    -- 10. 1-cycle reset compliance: rst = 1 suppresses read + write simultaneously
    rst        <= '1';
    mem_ctrl   <= (mem_read => '1', mem_write => '1');
    wait for CLK_PERIOD;
    check(mem_op = '0', "Reset during read+write: mem_op forced to 0");
    check(mem_we = '0', "Reset during read+write: mem_we forced to 0");

    -- 11. 1-cycle reset compliance: rst = 1 during idle stays 0
    rst        <= '1';
    mem_ctrl   <= MEM_NOP;
    wait for CLK_PERIOD;
    check(mem_op = '0', "Reset during NOP: mem_op = 0");
    check(mem_we = '0', "Reset during NOP: mem_we = 0");

    -- 12. Release reset: combinational outputs recover immediately
    rst        <= '0';
    mem_ctrl   <= (mem_read => '0', mem_write => '1');
    store_data <= x"0000ABCD";
    mem_addr   <= x"200";
    wait for CLK_PERIOD;
    check(mem_op = '1', "After reset release: mem_op = 1");
    check(mem_we = '1', "After reset release: mem_we = 1");
    check(mem_din = x"0000ABCD", "After reset release: mem_din = 0x0000ABCD");
    check(mem_addr_out = x"200", "After reset release: mem_addr_out = 0x200");

    report "mem_stage_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
