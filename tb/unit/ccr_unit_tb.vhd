-------------------------------------------------------------------------------
-- File        : ccr_unit_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for ccr_unit. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--   Covers all 4 flag_op modes (NONE, ZN keeping the previous C, ZNC, SETC), flush blocking
--   the write, save then restore, clr_flag, reset, and the documented same-cycle write order.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ccr_unit_tb is
end entity ccr_unit_tb;

architecture sim of ccr_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk         : std_logic := '0';
  signal rst         : std_logic := '0';
  signal flag_op     : sel2_t := FLAGOP_NONE;
  signal alu_flags   : flags_t := (others => '0');
  signal flush       : std_logic := '0';
  signal clr_flag    : flags_t := (others => '0');
  signal save_ccr    : std_logic := '0';
  signal restore_ccr : std_logic := '0';
  signal ccr         : flags_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.ccr_unit
    port map (
      clk         => clk,
      rst         => rst,
      flag_op     => flag_op,
      alu_flags   => alu_flags,
      flush       => flush,
      clr_flag    => clr_flag,
      save_ccr    => save_ccr,
      restore_ccr => restore_ccr,
      ccr         => ccr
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

    function fl(z, n, c : std_logic) return flags_t is
      variable f : flags_t;
    begin
      f(FLAG_Z) := z; f(FLAG_N) := n; f(FLAG_C) := c;
      return f;
    end function;

    -- one clock: inputs are driven at a falling edge, captured at the next rising edge
    procedure tick is
    begin
      wait until rising_edge(clk);
      wait until falling_edge(clk);
    end procedure;

    procedure idle is
    begin
      flag_op <= FLAGOP_NONE; alu_flags <= (others => '0'); flush <= '0';
      clr_flag <= (others => '0'); save_ccr <= '0'; restore_ccr <= '0';
    end procedure;

    -- load a known value into the CCR (ZNC write)
    procedure load(f : flags_t) is
    begin
      idle; flag_op <= FLAGOP_ZNC; alu_flags <= f; tick; idle;
    end procedure;
  begin
    rst <= '1';
    wait for 1 * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';

    ---------------------------------------------------------------------------
    -- Reset
    ---------------------------------------------------------------------------
    check(ccr = fl('0','0','0'), "reset: CCR = 000");

    ---------------------------------------------------------------------------
    -- SETC: C <- 1, Z and N kept
    ---------------------------------------------------------------------------
    flag_op <= FLAGOP_SETC; alu_flags <= fl('1','1','0');   -- alu flags must be ignored
    tick; idle;
    check(ccr = fl('0','0','1'), "SETC: C=1, Z and N kept (alu flags ignored)");

    ---------------------------------------------------------------------------
    -- ZNC: all three flags come from the ALU (C is overwritten, also with 0)
    ---------------------------------------------------------------------------
    flag_op <= FLAGOP_ZNC; alu_flags <= fl('1','0','0');
    tick; idle;
    check(ccr = fl('1','0','0'), "ZNC: Z=1 N=0 C=0 (old C=1 overwritten)");
    flag_op <= FLAGOP_ZNC; alu_flags <= fl('0','1','1');
    tick; idle;
    check(ccr = fl('0','1','1'), "ZNC: Z=0 N=1 C=1");

    ---------------------------------------------------------------------------
    -- ZN: Z and N from the ALU, C keeps its previous value (NOT, AND, SHR)
    ---------------------------------------------------------------------------
    flag_op <= FLAGOP_ZN; alu_flags <= fl('1','0','0');
    tick; idle;
    check(ccr = fl('1','0','1'), "ZN: Z,N updated, previous C=1 kept (alu C=0 ignored)");
    load(fl('0','0','0'));
    flag_op <= FLAGOP_ZN; alu_flags <= fl('1','1','1');
    tick; idle;
    check(ccr = fl('1','1','0'), "ZN: previous C=0 kept (alu C=1 ignored)");

    ---------------------------------------------------------------------------
    -- NONE: nothing changes
    ---------------------------------------------------------------------------
    flag_op <= FLAGOP_NONE; alu_flags <= fl('0','0','1');
    tick; idle;
    check(ccr = fl('1','1','0'), "NONE: flags unchanged");

    ---------------------------------------------------------------------------
    -- SETC keeps Z and N
    ---------------------------------------------------------------------------
    flag_op <= FLAGOP_SETC;
    tick; idle;
    check(ccr = fl('1','1','1'), "SETC after Z=1 N=1 C=0: C=1, Z and N kept");

    ---------------------------------------------------------------------------
    -- Flush blocks the EX1 write
    ---------------------------------------------------------------------------
    flush <= '1'; flag_op <= FLAGOP_ZNC; alu_flags <= fl('0','0','0');
    tick; idle;
    check(ccr = fl('1','1','1'), "flush: ZNC write blocked");
    load(fl('0','0','0'));
    flush <= '1'; flag_op <= FLAGOP_SETC;
    tick; idle;
    check(ccr = fl('0','0','0'), "flush: SETC write blocked");
    flush <= '1'; flag_op <= FLAGOP_ZN; alu_flags <= fl('1','1','1');
    tick; idle;
    check(ccr = fl('0','0','0'), "flush: ZN write blocked");

    ---------------------------------------------------------------------------
    -- clr_flag: clears only the flags that are set in clr_flag
    ---------------------------------------------------------------------------
    load(fl('1','1','1'));
    clr_flag <= fl('1','0','0'); tick; idle;
    check(ccr = fl('0','1','1'), "clr_flag Z: only Z cleared");
    clr_flag <= fl('0','1','0'); tick; idle;
    check(ccr = fl('0','0','1'), "clr_flag N: only N cleared");
    clr_flag <= fl('0','0','1'); tick; idle;
    check(ccr = fl('0','0','0'), "clr_flag C: only C cleared");
    load(fl('1','1','1'));
    clr_flag <= fl('1','0','1'); tick; idle;
    check(ccr = fl('0','1','0'), "clr_flag Z+C together");
    load(fl('1','1','1'));
    clr_flag <= fl('0','0','0'); tick; idle;
    check(ccr = fl('1','1','1'), "clr_flag 000: nothing cleared");

    ---------------------------------------------------------------------------
    -- Save (INT / HW-INT) then restore (RTI)
    ---------------------------------------------------------------------------
    load(fl('1','0','1'));
    save_ccr <= '1'; tick; idle;
    check(ccr = fl('1','0','1'), "save: CCR itself is unchanged");
    load(fl('0','1','0'));
    check(ccr = fl('0','1','0'), "after save the CCR can change");
    restore_ccr <= '1'; tick; idle;
    check(ccr = fl('1','0','1'), "restore: CCR = saved value");

    -- save captures the flags from BEFORE this cycle's EX1 write
    save_ccr <= '1'; flag_op <= FLAGOP_ZNC; alu_flags <= fl('0','0','0');
    tick; idle;
    check(ccr = fl('0','0','0'), "save + ZNC in the same cycle: EX1 write still happens");
    restore_ccr <= '1'; tick; idle;
    check(ccr = fl('1','0','1'), "save + ZNC same cycle: saved value is the one before the write");

    ---------------------------------------------------------------------------
    -- Documented same-cycle order: restore, then EX1 write, then clr_flag
    ---------------------------------------------------------------------------
    restore_ccr <= '1'; flag_op <= FLAGOP_ZNC; alu_flags <= fl('0','1','0');
    tick; idle;
    check(ccr = fl('0','1','0'), "order: EX1 write overrides restore");
    load(fl('1','1','1'));
    flag_op <= FLAGOP_ZNC; alu_flags <= fl('1','1','1'); clr_flag <= fl('1','0','0');
    tick; idle;
    check(ccr = fl('0','1','1'), "order: clr_flag overrides EX1 write on the same flag");
    load(fl('1','1','1'));
    flush <= '1'; flag_op <= FLAGOP_ZNC; alu_flags <= fl('0','0','0'); clr_flag <= fl('1','0','0');
    tick; idle;
    check(ccr = fl('0','1','1'), "flush + clr_flag (taken branch mispredict): only the clear happens");

    ---------------------------------------------------------------------------
    -- Reset in the middle of a run
    ---------------------------------------------------------------------------
    load(fl('1','1','1'));
    rst <= '1'; tick; rst <= '0';
    check(ccr = fl('0','0','0'), "1-cycle reset clears the CCR");


    report "ccr_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
