-------------------------------------------------------------------------------
-- File        : addr_calc_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for addr_calc. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--   addr_calc owns the ONE shared EX2 adder (DESIGN_CHANGES #23). Checks mem_addr and sp_sum for
--   each sp_op (KEEP: base + offset, DEC: addr sp / sum sp - 1, INC: addr = sum = sp + 1),
--   wrap-around, negative offsets, base/offset ignored on DEC/INC, every SP value for DEC and
--   INC, and a dense base x offset sweep for KEEP (each loop counts as one check).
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
  signal sp_op    : sel2_t := SPOP_KEEP;
  signal mem_addr : addr_t := (others => '0');
  signal sp_sum   : addr_t := (others => '0');
begin

  dut : entity work.addr_calc
    port map (
      base     => base,
      offset   => offset,
      sp       => sp,
      sp_op    => sp_op,
      mem_addr => mem_addr,
      sp_sum   => sp_sum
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

    -- exp: mem_addr; exs: sp_sum (only checked when sp_op /= KEEP: for KEEP the SP is not written)
    procedure expect(name : string; o : sel2_t; b, off, s, exp, exs : addr_t) is
    begin
      base <= b; offset <= off; sp <= s; sp_op <= o;
      wait for CLK_PERIOD;
      check(mem_addr = exp, name & ": mem_addr");
      if o /= SPOP_KEEP then
        check(sp_sum = exs, name & ": sp_sum");
      end if;
    end procedure;

    variable bad : natural;
  begin
    ---------------------------------------------------------------------------
    -- SPOP_KEEP: base + offset (LDD / STD)
    ---------------------------------------------------------------------------
    expect("KEEP 100 + 5",       SPOP_KEEP, a(100),  a(5),    a(4000), a(105),  a(0));
    expect("KEEP base + 0",      SPOP_KEEP, a(777),  a(0),    a(1),    a(777),  a(0));
    expect("KEEP 0 + offset",    SPOP_KEEP, a(0),    a(321),  a(1),    a(321),  a(0));
    expect("KEEP 4095 + 1 wraps",SPOP_KEEP, a(4095), a(1),    a(1),    a(0),    a(0));
    expect("KEEP max + max",     SPOP_KEEP, a(4095), a(4095), a(7),    a(4094), a(0));
    expect("KEEP negative offset (-1)",  SPOP_KEEP, a(100), x"FFF", a(7), a(99),   a(0));
    expect("KEEP negative offset (-16)", SPOP_KEEP, a(10),  x"FF0", a(7), a(4090), a(0));

    ---------------------------------------------------------------------------
    -- SPOP_DEC: sp (PUSH, CALL, INT, HW-INT); base and offset are ignored
    ---------------------------------------------------------------------------
    expect("DEC uses sp",        SPOP_DEC, a(100), a(5), a(4095), a(4095), a(4094));
    expect("DEC sp = 0 (wraps)", SPOP_DEC, a(9),   a(9), a(0),    a(0),    a(4095));
    expect("DEC ignores -1 offset", SPOP_DEC, a(50), x"FFF", a(200), a(200), a(199));

    ---------------------------------------------------------------------------
    -- SPOP_INC: sp + 1 (POP, RET, RTI); base and offset are ignored
    ---------------------------------------------------------------------------
    expect("INC uses sp + 1",    SPOP_INC, a(100), a(5), a(4000), a(4001), a(4001));
    expect("INC wraps to 0",     SPOP_INC, a(1),   a(1), a(4095), a(0),    a(0));
    expect("INC ignores base 4095", SPOP_INC, a(4095), a(4095), a(10), a(11), a(11));

    ---------------------------------------------------------------------------
    -- Every SP value for DEC and INC; base/offset hold junk that must be ignored
    ---------------------------------------------------------------------------
    for o in 0 to 1 loop
      bad := 0;
      for v in 0 to 4095 loop
        base <= a((v * 37 + 11) mod 4096); offset <= a((v * 101 + 5) mod 4096); sp <= a(v);
        if o = 0 then sp_op <= SPOP_DEC; else sp_op <= SPOP_INC; end if;
        wait for 1 ns;
        if o = 0 then
          if mem_addr /= a(v) or sp_sum /= a((v + 4095) mod 4096) then bad := bad + 1; end if;
        else
          if mem_addr /= a((v + 1) mod 4096) or sp_sum /= a((v + 1) mod 4096) then bad := bad + 1; end if;
        end if;
      end loop;
      if o = 0 then check(bad = 0, "DEC for all 4096 SP values (addr sp, sum sp - 1)");
      else          check(bad = 0, "INC for all 4096 SP values (addr = sum = sp + 1)"); end if;
    end loop;

    ---------------------------------------------------------------------------
    -- KEEP: every base with 64 offsets 0, 65, 130, ..., 4095 (= -1), half of them negative; sp holds junk
    ---------------------------------------------------------------------------
    bad := 0; sp_op <= SPOP_KEEP;
    for bv in 0 to 4095 loop
      for k in 0 to 63 loop
        base <= a(bv); offset <= a(k * 65); sp <= a((bv * 7) mod 4096);
        wait for 1 ns;
        if mem_addr /= a((bv + k * 65) mod 4096) then bad := bad + 1; end if;
      end loop;
    end loop;
    check(bad = 0, "KEEP base + offset for 4096 bases x 64 offsets");


    report "addr_calc_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    wait;
  end process;

end architecture sim;
