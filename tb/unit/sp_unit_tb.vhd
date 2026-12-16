-------------------------------------------------------------------------------
-- File        : sp_unit_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for sp_unit (single 12-bit add/sub). Self-checking.
--   Covers the 1-cycle reset (4095), SPOP_DEC (sp_next = sp - 1), SPOP_INC (sp_next = sp + 1,
--   the pop address), SPOP_KEEP holding, push/push/pop/pop returning to 4095, wrap-around,
--   and a reset in the middle of a run.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity sp_unit_tb is
end entity sp_unit_tb;

architecture sim of sp_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk      : std_logic := '0';
  signal rst      : std_logic := '0';
  signal sp_op    : sel2_t := SPOP_KEEP;
  signal sp       : addr_t := (others => '0');
  signal sp_next  : addr_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.sp_unit
    port map (
      clk     => clk,
      rst     => rst,
      sp_op   => sp_op,
      sp      => sp,
      sp_next => sp_next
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

    -- drive sp_op, check sp_next before the edge and sp after it
    procedure step(name : string; o : sel2_t; exp_next, exp_sp : addr_t) is
    begin
      sp_op <= o;
      wait for 1 ns;
      if o /= SPOP_KEEP then
        check(sp_next = exp_next, name & ": sp_next");
      end if;
      wait until rising_edge(clk);
      wait until falling_edge(clk);
      check(sp = exp_sp, name & ": sp after the edge");
    end procedure;

    function a(n : natural) return addr_t is
    begin
      return std_logic_vector(to_unsigned(n, ADDR_W));
    end function;
  begin
    rst <= '1';
    wait for 1 * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';

    ---------------------------------------------------------------------------
    -- Reset
    ---------------------------------------------------------------------------
    check(sp = a(4095), "1-cycle reset: SP = 4095");

    -- KEEP holds
    step("KEEP", SPOP_KEEP, a(0), a(4095));
    step("KEEP again", SPOP_KEEP, a(0), a(4095));

    ---------------------------------------------------------------------------
    -- sp_next while the op is applied (before the edge)
    ---------------------------------------------------------------------------
    sp_op <= SPOP_INC; wait for 1 ns;
    check(sp_next = a(0), "INC at 4095: sp_next wraps to 0");
    sp_op <= SPOP_DEC; wait for 1 ns;
    check(sp_next = a(4094), "DEC at 4095: sp_next = 4094");
    sp_op <= SPOP_KEEP;

    ---------------------------------------------------------------------------
    -- push, push, pop, pop returns to 4095
    ---------------------------------------------------------------------------
    step("push 1", SPOP_DEC, a(4094), a(4094));
    step("push 2", SPOP_DEC, a(4093), a(4093));
    step("keep",   SPOP_KEEP, a(0),   a(4093));
    step("pop 1",  SPOP_INC, a(4094), a(4094));
    step("pop 2",  SPOP_INC, a(4095), a(4095));

    ---------------------------------------------------------------------------
    -- Longer run
    ---------------------------------------------------------------------------
    for i in 1 to 10 loop
      step("push loop", SPOP_DEC, a(4095 - i), a(4095 - i));
    end loop;
    for i in 9 downto 0 loop
      step("pop loop", SPOP_INC, a(4095 - i), a(4095 - i));
    end loop;
    check(sp = a(4095), "10 pushes and 10 pops: back to 4095");

    ---------------------------------------------------------------------------
    -- Wrap-around at the bottom of the address space
    ---------------------------------------------------------------------------
    rst <= '1'; sp_op <= SPOP_KEEP; wait until rising_edge(clk); wait until falling_edge(clk); rst <= '0';
    step("pop at 4095 (wrap)", SPOP_INC, a(0), a(0));
    step("push at 0 (wrap)",   SPOP_DEC, a(4095), a(4095));

    ---------------------------------------------------------------------------
    -- 1-cycle reset in the middle of a run; reset wins over sp_op
    ---------------------------------------------------------------------------
    step("push", SPOP_DEC, a(4094), a(4094));
    step("push", SPOP_DEC, a(4093), a(4093));
    rst <= '1'; sp_op <= SPOP_DEC;
    wait until rising_edge(clk); wait until falling_edge(clk);
    rst <= '0'; sp_op <= SPOP_KEEP;
    check(sp = a(4095), "1-cycle reset in the middle of a run: SP = 4095 (reset beats sp_op)");


    report "sp_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
