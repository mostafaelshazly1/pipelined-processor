-------------------------------------------------------------------------------
-- File        : memory_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for memory. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--               Inputs change on the falling edge; outputs are checked on the next falling edge
--               (after the rising edge in between). Covers: synchronous read (q changes one clock
--               AFTER the address), back-to-back write then read, addresses 0 and 4095, we = 0 does
--               not write, overwrite, neighbours untouched, read-during-write returns the new data,
--               q stays stable while the address is held.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity memory_tb is
end entity memory_tb;

architecture sim of memory_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk  : std_logic := '0';
  signal we   : std_logic := '0';
  signal addr : addr_t := (others => '0');
  signal din  : word_t := (others => '0');
  signal q    : word_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.memory
    port map (
      clk  => clk,
      we   => we,
      addr => addr,
      din  => din,
      q    => q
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
    -- one clock: inputs were driven after a falling edge; return at the next falling edge
    procedure tick is
    begin
      wait until falling_edge(clk);
    end procedure;

    procedure write_word(a : natural; d : word_t) is
    begin
      addr <= std_logic_vector(to_unsigned(a, ADDR_W));
      din  <= d;
      we   <= '1';
      tick;
      we   <= '0';
    end procedure;

    procedure set_addr(a : natural) is
    begin
      addr <= std_logic_vector(to_unsigned(a, ADDR_W));
      we   <= '0';
    end procedure;
  begin
    tick;

    ---------------------------------------------------------------------------
    -- 1. Fill a few words (address 0, 4095, middle, neighbours)
    ---------------------------------------------------------------------------
    write_word(0,    x"11111111");
    write_word(4095, x"FFFFFFFF");
    write_word(100,  x"DEADBEEF");
    write_word(99,   x"00000099");
    write_word(101,  x"00000101");

    ---------------------------------------------------------------------------
    -- 2. Synchronous read: q changes one clock AFTER the address
    ---------------------------------------------------------------------------
    set_addr(4095);
    tick;
    check(q = x"FFFFFFFF", "read M[4095] (top of the address space)");

    set_addr(0);
    wait for 1 ns;   -- address changed, no rising edge yet
    check(q = x"FFFFFFFF", "q does NOT follow addr before the clock edge (no asynchronous read)");
    tick;
    check(q = x"11111111", "q = M[0] one clock after addr = 0 (1-cycle reset vector read)");

    set_addr(100);
    tick;
    check(q = x"DEADBEEF", "read M[100]");
    set_addr(99);
    tick;
    check(q = x"00000099", "write to M[100] did not touch M[99]");
    set_addr(101);
    tick;
    check(q = x"00000101", "write to M[100] did not touch M[101]");

    ---------------------------------------------------------------------------
    -- 3. Back-to-back: write then read the same address in the next cycle
    ---------------------------------------------------------------------------
    write_word(200, x"CAFEF00D");
    set_addr(200);
    tick;
    check(q = x"CAFEF00D", "back-to-back write M[200] then read M[200]");

    ---------------------------------------------------------------------------
    -- 4. we = 0 does not write
    ---------------------------------------------------------------------------
    addr <= std_logic_vector(to_unsigned(200, ADDR_W));
    din  <= x"BADBAD00";
    we   <= '0';
    tick;
    tick;
    check(q = x"CAFEF00D", "we = 0: M[200] unchanged although din changed");

    ---------------------------------------------------------------------------
    -- 5. Overwrite, and read-during-write returns the new data
    ---------------------------------------------------------------------------
    addr <= std_logic_vector(to_unsigned(100, ADDR_W));
    din  <= x"12345678";
    we   <= '1';
    tick;
    we   <= '0';
    check(q = x"12345678", "read-during-write (same edge, same address) returns the new data");
    tick;
    check(q = x"12345678", "overwrite of M[100] kept");

    ---------------------------------------------------------------------------
    -- 6. q stays stable while the address is held
    ---------------------------------------------------------------------------
    set_addr(4095);
    tick;
    tick;
    tick;
    check(q = x"FFFFFFFF", "q stable over several cycles with the same address");
    check(q = x"FFFFFFFF" and addr = x"FFF", "address 4095 still readable after other writes");

    report "memory_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
