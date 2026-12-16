-------------------------------------------------------------------------------
-- File        : instr_sel_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for instr_sel (14-bit IR Hold + InstrSel mux). Self-checking.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity instr_sel_tb is
end entity instr_sel_tb;

architecture sim of instr_sel_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk       : std_logic := '0';
  signal q_hdr     : instr_hdr_t := (others => '0');
  signal hold_en   : std_logic := '0';
  signal isel      : sel2_t := (others => '0');
  signal instr_hdr : instr_hdr_t := (others => '0');
  signal sim_done  : boolean := false;
begin

  dut : entity work.instr_sel
    port map (
      clk       => clk,
      q_hdr     => q_hdr,
      hold_en   => hold_en,
      isel      => isel,
      instr_hdr => instr_hdr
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
    wait until falling_edge(clk);

    ---------------------------------------------------------------------------
    -- 1. ISEL_Q: combinational pass-through of q_hdr (normal, all-0, all-1)
    ---------------------------------------------------------------------------
    hold_en <= '0';
    isel    <= ISEL_Q;
    q_hdr   <= OP_ADD & "001" & "010" & "011";  -- ADD R1, R2, R3
    wait for 1 ns;
    check(instr_hdr = (OP_ADD & "001" & "010" & "011"), "ISEL_Q passes ADD header combinationally");

    q_hdr <= (others => '0');
    wait for 1 ns;
    check(instr_hdr = (instr_hdr_t'range => '0'), "ISEL_Q passes all-zeros");

    q_hdr <= (others => '1');
    wait for 1 ns;
    check(instr_hdr = (instr_hdr_t'range => '1'), "ISEL_Q passes all-ones");

    ---------------------------------------------------------------------------
    -- 2. ISEL_NOP and ISEL_HWINT ignore q_hdr
    ---------------------------------------------------------------------------
    q_hdr <= OP_LDD & "101" & "110" & "000";
    isel  <= ISEL_NOP;
    wait for 1 ns;
    check(instr_hdr = NOP_HDR, "ISEL_NOP outputs NOP_HDR regardless of q_hdr");

    isel <= ISEL_HWINT;
    wait for 1 ns;
    check(instr_hdr = HWINT_HDR, "ISEL_HWINT outputs HWINT_HDR regardless of q_hdr");

    ---------------------------------------------------------------------------
    -- 3. Capture into IR Hold on rising_edge(clk) when hold_en = 1
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    q_hdr   <= OP_IADD & "011" & "100" & "000"; -- 2-word IADD header
    hold_en <= '1';
    isel    <= ISEL_Q;
    wait until rising_edge(clk);
    wait for 1 ns;
    hold_en <= '0';

    -- Change q_hdr while hold_en = 0; ISEL_HOLD must return captured value
    q_hdr <= OP_SUB & "111" & "000" & "001";
    isel  <= ISEL_HOLD;
    wait for 1 ns;
    check(instr_hdr = (OP_IADD & "011" & "100" & "000"), "ISEL_HOLD outputs captured header after q_hdr changes");

    ---------------------------------------------------------------------------
    -- 4. hold_en = 0 preserves IR Hold across clock edges while q_hdr changes
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    q_hdr <= (others => '1');
    wait until rising_edge(clk);
    wait for 1 ns;
    check(instr_hdr = (OP_IADD & "011" & "100" & "000"), "hold_en = 0 keeps old IR Hold across rising edge (all-ones on q_hdr)");

    wait until falling_edge(clk);
    q_hdr <= (others => '0');
    wait until rising_edge(clk);
    wait for 1 ns;
    check(instr_hdr = (OP_IADD & "011" & "100" & "000"), "hold_en = 0 keeps old IR Hold across second rising edge (all-zeros on q_hdr)");

    ---------------------------------------------------------------------------
    -- 5. Switching through all isel modes does not corrupt IR Hold
    ---------------------------------------------------------------------------
    q_hdr <= OP_SWAP & "010" & "101" & "000";
    isel  <= ISEL_Q;
    wait for 1 ns;
    check(instr_hdr = (OP_SWAP & "010" & "101" & "000"), "ISEL_Q selects current q_hdr");

    isel <= ISEL_NOP;
    wait for 1 ns;
    check(instr_hdr = NOP_HDR, "ISEL_NOP selects NOP_HDR");

    isel <= ISEL_HWINT;
    wait for 1 ns;
    check(instr_hdr = HWINT_HDR, "ISEL_HWINT selects HWINT_HDR");

    isel <= ISEL_HOLD;
    wait for 1 ns;
    check(instr_hdr = (OP_IADD & "011" & "100" & "000"), "ISEL_HOLD still intact after cycling all modes");

    ---------------------------------------------------------------------------
    -- 6. Overwrite IR Hold with new values (edge values: all-ones, all-zeros, SWAP)
    ---------------------------------------------------------------------------
    wait until falling_edge(clk);
    q_hdr   <= (others => '1');
    hold_en <= '1';
    isel    <= ISEL_HOLD;
    wait for 1 ns;
    -- Before rising edge, IR Hold must still hold the previous value
    check(instr_hdr = (OP_IADD & "011" & "100" & "000"), "IR Hold does not update before rising_edge(clk)");

    wait until rising_edge(clk);
    wait for 1 ns;
    check(instr_hdr = (instr_hdr_t'range => '1'), "IR Hold captures all-ones on rising_edge(clk)");

    wait until falling_edge(clk);
    q_hdr   <= (others => '0');
    hold_en <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    hold_en <= '0';
    q_hdr   <= OP_MOV & "111" & "110" & "000";
    wait for 1 ns;
    check(instr_hdr = (instr_hdr_t'range => '0'), "IR Hold captures all-zeros and holds it while q_hdr changes");

    wait until falling_edge(clk);
    q_hdr   <= OP_SWAP & "100" & "001" & "010";
    hold_en <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    hold_en <= '0';
    q_hdr   <= (others => '0');
    wait for 1 ns;
    check(instr_hdr = (OP_SWAP & "100" & "001" & "010"), "IR Hold captures SWAP header and holds it");

    report "instr_sel_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
