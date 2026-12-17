-------------------------------------------------------------------------------
-- File        : int_reset_halt_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for int_reset_halt. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--               Each interrupt is driven through the pipeline the way the top would: inject,
--               inj_block (StopFetch) while the HW-INT is in flight, ex2_is_int_vec when it is
--               in EX2 (IntClr), wb_is_int_vec two cycles later (vector read). A running count
--               of int_inj cycles proves "exactly one injection".
--               Covers: short and long INTR pulses, blocked injection, flush while the HW-INT
--               is in flight (injected again), IntClr and a new edge in the same cycle (latch
--               stays set), Halt set/cleared by flush and by a 1-cycle reset, flush beats
--               hlt_set, INTR ignored while halted (but kept when it arrives in the flush cycle of
--               a wrong-path HLT), halt blocks a pending interrupt, vec_sel
--               for reset / HW-INT / INT, a mid-run reset drops a pending interrupt.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity int_reset_halt_tb is
end entity int_reset_halt_tb;

architecture sim of int_reset_halt_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk            : std_logic := '0';
  signal rst            : std_logic := '0';
  signal intr_in        : std_logic := '0';
  signal inj_block      : std_logic := '0';
  signal ex2_is_int_vec : std_logic := '0';
  signal flush          : std_logic := '0';
  signal hlt_set        : std_logic := '0';
  signal wb_is_int_vec  : std_logic := '0';
  signal int_inj        : std_logic := '0';
  signal halted         : std_logic := '0';
  signal vec_sel        : sel2_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.int_reset_halt
    port map (
      clk            => clk,
      rst            => rst,
      intr_in        => intr_in,
      inj_block      => inj_block,
      ex2_is_int_vec => ex2_is_int_vec,
      flush          => flush,
      hlt_set        => hlt_set,
      wb_is_int_vec  => wb_is_int_vec,
      int_inj        => int_inj,
      halted         => halted,
      vec_sel        => vec_sel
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
    variable injections : natural := 0;

    procedure settle is
    begin
      wait for 1 ns;
    end procedure;

    -- one clock cycle; counts the cycles in which int_inj = 1 (sampled before the edge)
    procedure cyc is
    begin
      wait for 1 ns;
      if int_inj = '1' then
        injections := injections + 1;
      end if;
      wait until falling_edge(clk);
    end procedure;

    -- the injected HW-INT goes down the pipe: fetch stopped, EX2 (IntClr), MEM, WB (vector)
    procedure finish_hwint(msg : string) is
    begin
      inj_block <= '1';                 -- StopFetch: HW-INT in Decode / EX1
      cyc; cyc;
      ex2_is_int_vec <= '1';            -- HW-INT in EX2: IntClr
      cyc;
      ex2_is_int_vec <= '0';            -- HW-INT in MEM
      cyc;
      wb_is_int_vec <= '1';             -- HW-INT in WB: vector read
      settle;
      check(vec_sel = VEC_HW, msg & ": HW-INT in WB selects VEC_HW (M[1])");
      cyc;
      wb_is_int_vec <= '0';
      cyc;                              -- LoadPC cycle (still blocked)
      inj_block <= '0';
    end procedure;
  begin
    -- 1-cycle reset
    wait until falling_edge(clk);
    rst <= '1'; wb_is_int_vec <= '1';
    settle;
    check(vec_sel = VEC_RESET, "rst = 1: vec_sel = VEC_RESET even with an INT in WB");
    wait until falling_edge(clk);
    rst <= '0'; wb_is_int_vec <= '0';
    settle;
    check(int_inj = '0' and halted = '0', "after a 1-cycle reset: no injection, not halted");

    ---------------------------------------------------------------------------
    -- A. Short INTR pulse (1 cycle): exactly one injection
    ---------------------------------------------------------------------------
    injections := 0;
    intr_in <= '1';
    settle;
    check(int_inj = '0', "A: no injection in the cycle of the edge (latch sets at the clock edge)");
    cyc;
    intr_in <= '0';
    settle;
    check(int_inj = '1', "A: injected in the next unblocked cycle");
    cyc;                                   -- HWIntInFlight <= 1
    settle;
    check(int_inj = '0', "A: HW-INT in flight: no second injection even when unblocked");
    finish_hwint("A");
    cyc; cyc; cyc;
    check(injections = 1, "A: short pulse -> exactly one injection");

    ---------------------------------------------------------------------------
    -- B. Long INTR pulse (8 cycles): still exactly one injection
    ---------------------------------------------------------------------------
    injections := 0;
    intr_in <= '1';
    cyc;
    cyc;                                   -- injected here
    finish_hwint("B");
    cyc; cyc;
    intr_in <= '0';
    cyc; cyc; cyc;
    check(injections = 1, "B: long pulse -> exactly one injection (edge detector)");

    ---------------------------------------------------------------------------
    -- C. Blocked injection waits
    ---------------------------------------------------------------------------
    injections := 0;
    inj_block <= '1';
    intr_in <= '1';
    cyc;
    intr_in <= '0';
    settle;
    check(int_inj = '0', "C: latch set but inj_block = 1: not injected");
    cyc; cyc;
    settle;
    check(int_inj = '0', "C: still blocked: still waiting");
    inj_block <= '0';
    settle;
    check(int_inj = '1', "C: unblocked: injected");
    cyc;
    finish_hwint("C");
    check(injections = 1, "C: blocked request injected exactly once");

    ---------------------------------------------------------------------------
    -- D. Flush while the HW-INT is in flight: injected again
    ---------------------------------------------------------------------------
    injections := 0;
    intr_in <= '1';
    cyc;
    intr_in <= '0';
    cyc;                                   -- injected
    inj_block <= '1';
    cyc;                                   -- HW-INT in Decode
    flush <= '1';                          -- mispredict flushes it (mispredict also blocks injection)
    cyc;
    flush <= '0'; inj_block <= '0';
    settle;
    check(int_inj = '1', "D: flushed HW-INT is injected again (latch still set, HWIntInFlight cleared)");
    cyc;
    finish_hwint("D");
    cyc; cyc;
    check(injections = 2, "D: one injection before the flush, one after");

    ---------------------------------------------------------------------------
    -- E. IntClr and a new edge in the same cycle: the latch stays set
    ---------------------------------------------------------------------------
    injections := 0;
    intr_in <= '1';
    cyc;
    intr_in <= '0';
    cyc;                                   -- first injection
    inj_block <= '1';
    cyc; cyc;
    ex2_is_int_vec <= '1';                 -- IntClr ...
    intr_in <= '1';                        -- ... and a new rising edge in the same cycle
    cyc;
    ex2_is_int_vec <= '0'; intr_in <= '0';
    cyc;
    wb_is_int_vec <= '1';
    cyc;
    wb_is_int_vec <= '0';
    cyc;
    inj_block <= '0';
    settle;
    check(int_inj = '1', "E: new edge in the IntClr cycle wins: the second interrupt is injected");
    cyc;
    finish_hwint("E");
    check(injections = 2, "E: two requests -> two injections");

    ---------------------------------------------------------------------------
    -- F. Halt
    ---------------------------------------------------------------------------
    hlt_set <= '1';
    cyc;
    hlt_set <= '0';
    settle;
    check(halted = '1', "F: hlt_set sets Halt");
    cyc; cyc;
    check(halted = '1', "F: Halt stays set");
    injections := 0;
    intr_in <= '1';
    cyc;
    intr_in <= '0';
    cyc; cyc;
    check(injections = 0, "F: no injection while halted");
    flush <= '1';
    cyc;
    flush <= '0';
    settle;
    check(halted = '0', "F: flush clears Halt (HLT was on the wrong path)");
    cyc; cyc;
    check(injections = 0, "F: INTR seen while halted was ignored (latch never set)");

    hlt_set <= '1'; flush <= '1';
    cyc;
    hlt_set <= '0'; flush <= '0';
    settle;
    check(halted = '0', "F: flush beats hlt_set in the same cycle");

    hlt_set <= '1';
    cyc;
    hlt_set <= '0';
    rst <= '1';
    cyc;                                   -- exactly one reset edge
    rst <= '0';
    settle;
    check(halted = '0', "F: a 1-cycle reset clears Halt");

    -- a pending interrupt is held off while halted, and comes back after a flush
    injections := 0;
    inj_block <= '1';
    intr_in <= '1';
    cyc;                                   -- latch set (not halted yet)
    intr_in <= '0';
    hlt_set <= '1';
    cyc;
    hlt_set <= '0'; inj_block <= '0';
    settle;
    check(halted = '1' and int_inj = '0', "F: halted blocks a pending interrupt");
    flush <= '1'; inj_block <= '1';
    cyc;
    flush <= '0'; inj_block <= '0';
    settle;
    check(halted = '0' and int_inj = '1', "F: after the wrong-path HLT is flushed, the pending interrupt is injected");
    cyc;
    finish_hwint("F");

    -- (Astra review) INTR edge in the very cycle a mispredict clears a wrong-path Halt:
    -- the HLT is squashed, so the interrupt must NOT be lost. A wrong-path HLT can be
    -- halted for one cycle only: it issues while the Jcc is in EX1 and the flush comes
    -- the next cycle (a HLT issuing together with the flush is gated off in the top).
    injections := 0;
    hlt_set <= '1';
    cyc;                                   -- wrong-path HLT issues: Halt = 1
    hlt_set <= '0';
    intr_in <= '1'; flush <= '1'; inj_block <= '1';   -- edge + mispredict in the same cycle
    cyc;
    intr_in <= '0'; flush <= '0'; inj_block <= '0';
    settle;
    check(halted = '0' and int_inj = '1', "F: INTR edge in the flush cycle of a wrong-path HLT is kept and injected");
    cyc;
    finish_hwint("F2");
    cyc; cyc;
    check(injections = 1, "F: that interrupt is injected exactly once");

    ---------------------------------------------------------------------------
    -- G. Software INT in WB selects VEC_INT
    ---------------------------------------------------------------------------
    wb_is_int_vec <= '1';
    settle;
    check(vec_sel = VEC_INT, "G: INT (not the HW-INT) in WB selects VEC_INT (M[2 + index])");
    cyc;
    wb_is_int_vec <= '0';
    settle;
    check(vec_sel = VEC_RESET, "G: no vector read: vec_sel back to the default");

    ---------------------------------------------------------------------------
    -- H. A mid-run 1-cycle reset drops a pending interrupt
    ---------------------------------------------------------------------------
    injections := 0;
    inj_block <= '1';
    intr_in <= '1';
    cyc;
    intr_in <= '0';
    rst <= '1';
    cyc;
    rst <= '0'; inj_block <= '0';
    cyc; cyc; cyc;
    check(injections = 0, "H: reset clears the INTR latch: nothing injected after it");

    report "int_reset_halt_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
