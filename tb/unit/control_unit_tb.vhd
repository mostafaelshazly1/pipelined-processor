-------------------------------------------------------------------------------
-- File        : control_unit_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for control_unit. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Loop over all 30 used opcodes (skipping don't-care 10110/10111) and compare with docs/CONTROL_SIGNALS.md.
--   * Verify 20-bit ctrl_t: IN uses ALU_INPORT, PUSH/STD use ALU_PASSB, flag_op, jcc_op, sp_op, store_sel in EX2.
--   * SWAP with swap_phase 0 and 1.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity control_unit_tb is
end entity control_unit_tb;

architecture sim of control_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal opcode     : opcode_t := (others => '0');
  signal swap_phase : std_logic := '0';
  signal ctrl       : ctrl_t := CTRL_NOP;
  signal id_ctrl    : id_ctrl_t := ID_CTRL_NOP;
  signal sim_done : boolean := false;
begin

  dut : entity work.control_unit
    port map (
      opcode     => opcode,
      swap_phase => swap_phase,
      ctrl       => ctrl,
      id_ctrl    => id_ctrl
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
    ---------------------------------------------------------------------------
    -- TODO: test cases. Pattern:
    --   <drive inputs>;
    --   wait for CLK_PERIOD;          (or: wait until falling_edge(clk);)
    --   check(<output> = <expected>, "what this checks");
    ---------------------------------------------------------------------------

    report "control_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
