-------------------------------------------------------------------------------
-- File        : addr_calc_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for addr_calc. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--   Covers each sp_op value (SPOP_KEEP: base + offset, SPOP_DEC: sp, SPOP_INC: sp_next),
--   wrap-around at 4095 + 1, and a negative offset (two's complement in 12 bits).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity addr_calc_tb is
end entity addr_calc_tb;

architecture sim of addr_calc_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal base     : addr_t := (others => '0');
  signal offset   : addr_t := (others => '0');
  signal sp       : addr_t := (others => '0');
  signal sp_next  : addr_t := (others => '0');
  signal sp_op    : sel2_t := SPOP_KEEP;
  signal mem_addr : addr_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.addr_calc
    port map (
      base     => base,
      offset   => offset,
      sp       => sp,
      sp_next  => sp_next,
      sp_op    => sp_op,
      mem_addr => mem_addr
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

    function a(n : natural) return addr_t is
    begin
      return std_logic_vector(to_unsigned(n, ADDR_W));
    end function;

    procedure expect(name : string; o : sel2_t; b, off, s, sn, exp : addr_t) is
    begin
      base <= b; offset <= off; sp <= s; sp_next <= sn; sp_op <= o;
      wait for CLK_PERIOD;
      check(mem_addr = exp, name);
    end procedure;
  begin
    ---------------------------------------------------------------------------
    -- SPOP_KEEP: base + offset (LDD / STD)
    ---------------------------------------------------------------------------
    expect("KEEP 100 + 5",       SPOP_KEEP, a(100),  a(5),    a(4000), a(4001), a(105));
    expect("KEEP base + 0",      SPOP_KEEP, a(777),  a(0),    a(1),    a(2),    a(777));
    expect("KEEP 0 + offset",    SPOP_KEEP, a(0),    a(321),  a(1),    a(2),    a(321));
    expect("KEEP 4095 + 1 wraps",SPOP_KEEP, a(4095), a(1),    a(1),    a(2),    a(0));
    expect("KEEP max + max",     SPOP_KEEP, a(4095), a(4095), a(7),    a(8),    a(4094));
    expect("KEEP negative offset (-1)",  SPOP_KEEP, a(100), x"FFF", a(7), a(8), a(99));
    expect("KEEP negative offset (-16)", SPOP_KEEP, a(10),  x"FF0", a(7), a(8), a(4090));

    ---------------------------------------------------------------------------
    -- SPOP_DEC: sp (PUSH, CALL, INT, HW-INT); base and offset are ignored
    ---------------------------------------------------------------------------
    expect("DEC uses sp",        SPOP_DEC, a(100), a(5), a(4095), a(4094), a(4095));
    expect("DEC sp = 0",         SPOP_DEC, a(9),   a(9), a(0),    a(4095), a(0));

    ---------------------------------------------------------------------------
    -- SPOP_INC: sp_next (POP, RET, RTI); base, offset and sp are ignored
    ---------------------------------------------------------------------------
    expect("INC uses sp_next",   SPOP_INC, a(100), a(5), a(4000), a(4001), a(4001));
    expect("INC sp_next wraps",  SPOP_INC, a(1),   a(1), a(4095), a(0),    a(0));


    report "addr_calc_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
