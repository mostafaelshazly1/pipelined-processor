-------------------------------------------------------------------------------
-- File        : hazard_unit_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for hazard_unit. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Load-use at distance 1 (2 stalls) and 2 (1 stall).
--   * No stall when the register is not really read (UsesRs = 0).
--   * 2-word sequence: bubble, ImmWait, issue.
--   * SWAP: two cycles, SwapPhase 0 -> 1 -> 0.
--   * Flush in the middle of each sequence.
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

    ---------------------------------------------------------------------------
    -- TODO: test cases. Pattern:
    --   <drive inputs>;
    --   wait for CLK_PERIOD;          (or: wait until falling_edge(clk);)
    --   check(<output> = <expected>, "what this checks");
    ---------------------------------------------------------------------------

    report "hazard_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
