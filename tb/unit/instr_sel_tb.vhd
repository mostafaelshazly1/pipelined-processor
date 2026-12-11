-------------------------------------------------------------------------------
-- File        : instr_sel_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for instr_sel (14-bit IR Hold + InstrSel mux). Self-checking.
-- TODO        :
--   * Each isel value (ISEL_Q, ISEL_NOP, ISEL_HWINT, ISEL_HOLD).
--   * hold_en = 0 keeps the old 14-bit IR Hold while q_hdr changes.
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
    -- TODO: test cases. Pattern:
    --   <drive inputs>;
    --   wait for CLK_PERIOD;          (or: wait until falling_edge(clk);)
    --   check(<output> = <expected>, "what this checks");
    ---------------------------------------------------------------------------

    report "instr_sel_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
