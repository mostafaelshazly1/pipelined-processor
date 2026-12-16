-------------------------------------------------------------------------------
-- File        : hazard_unit_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for hazard_unit. Self-checking: covers load-use (dist 1 & 2, R0/R7),
--               UsesRs gating, 2-word sequence with mem_op/fetch_valid, no comb loop on fetch_valid,
--               HW-INT injection with ifid_valid=0 & mem_op=1, SWAP-A/SWAP-B, StopFetch, and flush.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity hazard_unit_tb is
end entity hazard_unit_tb;

architecture sim of hazard_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk            : std_logic := '0';
  signal rst            : std_logic := '0';
  signal id_ctrl        : id_ctrl_t := ID_CTRL_NOP;
  signal rs1            : reg_t := (others => '0');
  signal rs2            : reg_t := (others => '0');
  signal ifid_valid     : std_logic := '0';
  signal ifid_int_inj   : std_logic := '0';
  signal ex1_rdst       : reg_t := (others => '0');
  signal ex1_mem_read   : std_logic := '0';
  signal ex2_rdst       : reg_t := (others => '0');
  signal ex2_mem_read   : std_logic := '0';
  signal mem_op         : std_logic := '0';
  signal stop_in_flight : std_logic := '0';
  signal load_pc        : std_logic := '0';
  signal fetch_valid    : std_logic := '0';
  signal flush          : std_logic := '0';
  signal stall          : std_logic := '0';
  signal bubble         : std_logic := '0';
  signal stop_fetch     : std_logic := '0';
  signal second_word    : std_logic := '0';
  signal imm_wait       : std_logic := '0';
  signal swap_phase     : std_logic := '0';
  signal isel           : sel2_t := (others => '0');
  signal hold_en        : std_logic := '0';
  signal sim_done : boolean := false;
begin

  dut : entity work.hazard_unit
    port map (
      clk            => clk,
      rst            => rst,
      id_ctrl        => id_ctrl,
      rs1            => rs1,
      rs2            => rs2,
      ifid_valid     => ifid_valid,
      ifid_int_inj   => ifid_int_inj,
      ex1_rdst       => ex1_rdst,
      ex1_mem_read   => ex1_mem_read,
      ex2_rdst       => ex2_rdst,
      ex2_mem_read   => ex2_mem_read,
      mem_op         => mem_op,
      stop_in_flight => stop_in_flight,
      load_pc        => load_pc,
      fetch_valid    => fetch_valid,
      flush          => flush,
      stall          => stall,
      bubble         => bubble,
      stop_fetch     => stop_fetch,
      second_word    => second_word,
      imm_wait       => imm_wait,
      swap_phase     => swap_phase,
      isel           => isel,
      hold_en        => hold_en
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
    wait for 2 * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';

    -- 1. Check state immediately after reset
    check(stall = '0', "Reset: stall = 0");
    check(bubble = '0', "Reset: bubble = 0");
    check(stop_fetch = '0', "Reset: stop_fetch = 0");
    check(second_word = '0', "Reset: second_word = 0");
    check(imm_wait = '0', "Reset: imm_wait = 0");
    check(swap_phase = '0', "Reset: swap_phase = 0");
    check(hold_en = '0', "Reset: hold_en = 0");
    check(isel = ISEL_NOP, "Reset (ifid_valid=0, int_inj=0): isel = ISEL_NOP");

    -- 2. InstrSel priority: Q vs NOP vs HWINT (including MANDATORY HW-INT with ifid_valid=0 & mem_op=1)
    ifid_valid   <= '1';
    ifid_int_inj <= '0';
    mem_op       <= '0';
    wait for 1 ns;
    check(isel = ISEL_Q, "Normal valid fetch: isel = ISEL_Q");

    -- Mandatory check (a): HW-INT injects even when ifid_valid = '0' and mem_op = '1'
    ifid_valid   <= '0';
    ifid_int_inj <= '1';
    mem_op       <= '1';
    id_ctrl      <= (has_imm => '0', jump_id => '0', is_jcc => '0', stop_fetch => '1',
                     uses_rs1 => '0', uses_rs2 => '0', is_hlt => '0', is_swap => '0');
    wait for 1 ns;
    check(isel = ISEL_HWINT, "HW-INT with ifid_valid=0 & mem_op=1: isel = ISEL_HWINT");
    check(stop_fetch = '1', "HW-INT with ifid_valid=0 & mem_op=1: stop_fetch = 1");
    check(stall = '0' and bubble = '0', "HW-INT: no stall or bubble");

    ifid_valid   <= '1';
    ifid_int_inj <= '1';
    mem_op       <= '0';
    wait for 1 ns;
    check(isel = ISEL_HWINT, "HW-INT priority over Q (ifid_valid=1): isel = ISEL_HWINT");

    -- Restore normal fetch
    ifid_int_inj <= '0';
    ifid_valid   <= '1';
    id_ctrl      <= ID_CTRL_NOP;
    wait until falling_edge(clk);

    -- 3. No false stall when register is NOT actually read (uses_rs1/2 = 0)
    ex1_mem_read <= '1';
    ex1_rdst     <= "010";
    ex2_mem_read <= '1';
    ex2_rdst     <= "011";
    rs1          <= "010";
    rs2          <= "011";
    id_ctrl      <= ID_CTRL_NOP;  -- uses_rs1 = 0, uses_rs2 = 0
    wait for 1 ns;
    check(stall = '0' and bubble = '0' and hold_en = '0',
          "UsesRs=0: no stall even when rdst matches rs1/rs2");

    -- uses_rs1 = 1 (rs1 = R4 != R2/R3), uses_rs2 = 0 (rs2 = R3 matches EX2, but not read)
    rs1     <= "100";
    rs2     <= "011";
    id_ctrl <= (has_imm => '0', jump_id => '0', is_jcc => '0', stop_fetch => '0',
                uses_rs1 => '1', uses_rs2 => '0', is_hlt => '0', is_swap => '0');
    wait for 1 ns;
    check(stall = '0' and bubble = '0',
          "UsesRs2=0: no stall when only unused rs2 matches EX2 load");

    -- 4. Load-use at distance 1 (2 stalls) on R0 (R0 is writable!)
    ex1_mem_read <= '1';
    ex1_rdst     <= "000";
    ex2_mem_read <= '0';
    ex2_rdst     <= "000";
    rs1          <= "000";
    rs2          <= "001";
    id_ctrl      <= (has_imm => '0', jump_id => '0', is_jcc => '0', stop_fetch => '0',
                     uses_rs1 => '1', uses_rs2 => '1', is_hlt => '0', is_swap => '0');
    wait for 1 ns;
    check(stall = '1' and bubble = '1', "Load-use dist 1 (R0) cyc 1: stall=1, bubble=1");
    check(hold_en = '1', "Load-use dist 1 cyc 1 (isel=Q): hold_en=1");
    wait until falling_edge(clk);

    -- Cycle 2: load advances from EX1 -> EX2, stalled instr now in IR Hold
    ex1_mem_read <= '0';
    ex2_mem_read <= '1';
    ex2_rdst     <= "000";
    wait for 1 ns;
    check(isel = ISEL_HOLD, "Load-use dist 1 cyc 2: isel = ISEL_HOLD");
    check(stall = '1' and bubble = '1', "Load-use dist 1 cyc 2: stall=1, bubble=1");
    check(hold_en = '0', "Load-use dist 1 cyc 2 (isel=HOLD): hold_en=0");
    wait until falling_edge(clk);

    -- Cycle 3: load advances to MEM -> stall clears, instruction issues
    ex2_mem_read <= '0';
    wait for 1 ns;
    check(isel = ISEL_HOLD, "Load-use dist 1 cyc 3 (issuing from hold): isel = ISEL_HOLD");
    check(stall = '0' and bubble = '0' and hold_en = '0',
          "Load-use dist 1 cyc 3: stall=0, bubble=0, hold_en=0");
    wait until falling_edge(clk);
    check(isel = ISEL_Q, "After load-use release: UseHold cleared -> isel = ISEL_Q");

    -- 5. Load-use at distance 2 (1 stall) on R7 via rs2
    ex1_mem_read <= '0';
    ex2_mem_read <= '1';
    ex2_rdst     <= "111";
    rs1          <= "001";
    rs2          <= "111";
    id_ctrl      <= (has_imm => '0', jump_id => '0', is_jcc => '0', stop_fetch => '0',
                     uses_rs1 => '0', uses_rs2 => '1', is_hlt => '0', is_swap => '0');
    wait for 1 ns;
    check(stall = '1' and bubble = '1' and hold_en = '1',
          "Load-use dist 2 (R7/rs2) cyc 1: stall=1, bubble=1, hold_en=1");
    wait until falling_edge(clk);

    ex2_mem_read <= '0';
    wait for 1 ns;
    check(isel = ISEL_HOLD and stall = '0' and bubble = '0' and hold_en = '0',
          "Load-use dist 2 cyc 2: issues from hold without stall");
    wait until falling_edge(clk);
    check(isel = ISEL_Q, "After dist 2 release: isel = ISEL_Q");

    -- 6. 2-word sequence + MANDATORY check (b): fetch_valid has NO combinational effect
    id_ctrl     <= (has_imm => '1', jump_id => '0', is_jcc => '0', stop_fetch => '0',
                    uses_rs1 => '1', uses_rs2 => '0', is_hlt => '0', is_swap => '0');
    rs1         <= "010";
    mem_op      <= '0';
    fetch_valid <= '0';
    wait for 1 ns;
    check(stall = '0' and bubble = '1' and second_word = '1' and hold_en = '1' and imm_wait = '0',
          "2-word W1 (fetch_valid=0): stall=0, bubble=1, second_word=1, hold_en=1");

    -- Toggle fetch_valid 0 -> 1 -> 0 before rising edge: comb outputs MUST stay identical
    fetch_valid <= '1';
    wait for 1 ns;
    check(stall = '0' and bubble = '1' and second_word = '1' and stop_fetch = '0' and imm_wait = '0',
          "No comb loop (fetch_valid=1): bubble/stall/stop_fetch/imm_wait unchanged before clk");
    fetch_valid <= '0';
    wait for 1 ns;
    check(stall = '0' and bubble = '1' and second_word = '1' and stop_fetch = '0' and imm_wait = '0',
          "No comb loop (fetch_valid=0): bubble/stall/stop_fetch/imm_wait unchanged before clk");

    -- Keep mem_op = 1 / fetch_valid = 0 across clock edge (word 2 blocked by structural hazard)
    mem_op      <= '1';
    fetch_valid <= '0';
    wait until falling_edge(clk);
    check(isel = ISEL_HOLD and imm_wait = '0',
          "2-word W1 blocked by mem_op: UseHold=1 (isel=HOLD), ImmWait stays 0");
    check(bubble = '1' and second_word = '1' and hold_en = '0',
          "2-word W1 retry from IR Hold: bubble=1, second_word=1, hold_en=0");

    -- Now memory is free: word 2 fetched (fetch_valid = 1, mem_op = 0)
    mem_op      <= '0';
    fetch_valid <= '1';
    wait until falling_edge(clk);
    check(isel = ISEL_HOLD and imm_wait = '1',
          "2-word W2 cycle: isel=HOLD, imm_wait=1");

    -- Verify NO hazard check in ImmWait cycle even if EX1 has load matching rs1
    ex1_mem_read <= '1';
    ex1_rdst     <= "010";
    wait for 1 ns;
    check(stall = '0' and bubble = '0' and second_word = '0' and hold_en = '0',
          "2-word ImmWait cycle: issues cleanly with no load-use recheck");
    wait until falling_edge(clk);
    ex1_mem_read <= '0';
    id_ctrl      <= ID_CTRL_NOP;
    check(isel = ISEL_Q and imm_wait = '0',
          "After 2-word issue: UseHold=0, ImmWait=0");

    -- 7. 2-word INT (has_imm=1 + stop_fetch=1): stop_fetch=0 on W1, stop_fetch=1 on W2
    id_ctrl     <= (has_imm => '1', jump_id => '0', is_jcc => '0', stop_fetch => '1',
                    uses_rs1 => '0', uses_rs2 => '0', is_hlt => '0', is_swap => '0');
    fetch_valid <= '1';
    wait for 1 ns;
    check(bubble = '1' and second_word = '1' and stop_fetch = '0',
          "INT W1: bubble=1, second_word=1, stop_fetch=0 (allow word 2 fetch)");
    wait until falling_edge(clk);
    check(imm_wait = '1' and bubble = '0' and stop_fetch = '1',
          "INT W2 (issuing): imm_wait=1, bubble=0, stop_fetch=1");
    wait until falling_edge(clk);
    id_ctrl <= ID_CTRL_NOP;

    -- 8. SWAP sequence: SwapPhase 0 -> 1 -> 0 + HOLD > HWINT priority + no hazard check in SWAP-B
    id_ctrl <= (has_imm => '0', jump_id => '0', is_jcc => '0', stop_fetch => '0',
                uses_rs1 => '1', uses_rs2 => '1', is_hlt => '0', is_swap => '1');
    rs1     <= "001";
    rs2     <= "010";
    wait for 1 ns;
    check(swap_phase = '0' and stall = '1' and bubble = '0' and hold_en = '1',
          "SWAP-A: swap_phase=0, stall=1, bubble=0 (issues), hold_en=1");
    wait until falling_edge(clk);

    -- SWAP-B cycle: control_unit clears is_swap and uses_rs1; check HOLD > HWINT & no load-use check
    id_ctrl      <= (has_imm => '0', jump_id => '0', is_jcc => '0', stop_fetch => '0',
                     uses_rs1 => '0', uses_rs2 => '1', is_hlt => '0', is_swap => '0');
    ifid_int_inj <= '1';
    ex1_mem_read <= '1';
    ex1_rdst     <= "010";
    wait for 1 ns;
    check(swap_phase = '1' and isel = ISEL_HOLD,
          "SWAP-B: swap_phase=1, isel=HOLD (HOLD > HWINT)");
    check(stall = '0' and bubble = '0' and hold_en = '0',
          "SWAP-B: stall=0, bubble=0, hold_en=0 (no hazard check)");
    wait until falling_edge(clk);
    check(swap_phase = '0', "After SWAP-B: swap_phase cleared to 0");
    ifid_int_inj <= '0';
    ex1_mem_read <= '0';
    id_ctrl      <= ID_CTRL_NOP;
    wait for 1 ns;
    check(isel = ISEL_Q, "After SWAP-B: UseHold=0 (isel=Q)");

    -- 9. StopFetch from stop_in_flight, load_pc, and HLT
    stop_in_flight <= '1';
    wait for 1 ns;
    check(stop_fetch = '1', "stop_in_flight=1 -> stop_fetch=1");
    stop_in_flight <= '0';

    load_pc <= '1';
    wait for 1 ns;
    check(stop_fetch = '1', "load_pc=1 -> stop_fetch=1");
    load_pc <= '0';

    id_ctrl <= (has_imm => '0', jump_id => '0', is_jcc => '0', stop_fetch => '1',
                uses_rs1 => '0', uses_rs2 => '0', is_hlt => '1', is_swap => '0');
    wait for 1 ns;
    check(stop_fetch = '1', "HLT issuing -> stop_fetch=1");
    flush <= '1';
    wait for 1 ns;
    check(stop_fetch = '0', "HLT flushed (wrong path) -> stop_fetch=0");
    flush   <= '0';
    id_ctrl <= ID_CTRL_NOP;
    wait until falling_edge(clk);

    -- 10. Flush in the middle of each sequence (Load-use, 2-word ImmWait, SWAP)
    -- 10a. Flush during Load-use stall
    ex1_mem_read <= '1';
    ex1_rdst     <= "011";
    rs1          <= "011";
    id_ctrl      <= (has_imm => '0', jump_id => '0', is_jcc => '0', stop_fetch => '0',
                     uses_rs1 => '1', uses_rs2 => '0', is_hlt => '0', is_swap => '0');
    wait until falling_edge(clk);  -- UseHold = 1
    check(isel = ISEL_HOLD, "Pre-flush load-use: UseHold=1");
    flush <= '1';
    wait for 1 ns;
    check(stall = '0' and bubble = '0', "Flush during load-use: stall=0, bubble=0");
    wait until falling_edge(clk);
    flush        <= '0';
    ex1_mem_read <= '0';
    id_ctrl      <= ID_CTRL_NOP;
    check(isel = ISEL_Q, "Post-flush load-use: UseHold cleared -> isel=Q");

    -- 10b. Flush during 2-word ImmWait
    id_ctrl     <= (has_imm => '1', jump_id => '0', is_jcc => '0', stop_fetch => '0',
                    uses_rs1 => '0', uses_rs2 => '0', is_hlt => '0', is_swap => '0');
    fetch_valid <= '1';
    wait until falling_edge(clk);  -- UseHold = 1, ImmWait = 1
    check(isel = ISEL_HOLD and imm_wait = '1', "Pre-flush 2-word: UseHold=1, ImmWait=1");
    flush <= '1';
    wait until falling_edge(clk);
    flush   <= '0';
    id_ctrl <= ID_CTRL_NOP;
    check(isel = ISEL_Q and imm_wait = '0', "Post-flush 2-word: UseHold=0, ImmWait=0");

    -- 10c. Flush during SWAP (SwapPhase = 1)
    id_ctrl <= (has_imm => '0', jump_id => '0', is_jcc => '0', stop_fetch => '0',
                uses_rs1 => '1', uses_rs2 => '1', is_hlt => '0', is_swap => '1');
    wait until falling_edge(clk);  -- UseHold = 1, SwapPhase = 1
    check(isel = ISEL_HOLD and swap_phase = '1', "Pre-flush SWAP: UseHold=1, SwapPhase=1");
    flush <= '1';
    wait until falling_edge(clk);
    flush   <= '0';
    id_ctrl <= ID_CTRL_NOP;
    check(isel = ISEL_Q and swap_phase = '0', "Post-flush SWAP: UseHold=0, SwapPhase=0");

    report "hazard_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
