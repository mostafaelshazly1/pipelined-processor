-------------------------------------------------------------------------------
-- File        : forwarding_unit_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for forwarding_unit. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Each source alone, then all three matching: EX1/EX2 wins.
--   * R0 forwards normally (R0 is writable).
--   * swap_b = 1 with EX1/EX2 matching: EX2/MEM or RF is picked.
--   * alu_src = 1 forces fwd_b = FWD_RF even when rs2 matches a writing stage.
--   * RegWrite = 0 never forwards.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity forwarding_unit_tb is
end entity forwarding_unit_tb;

architecture sim of forwarding_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal rs1             : reg_t := (others => '0');
  signal rs2             : reg_t := (others => '0');
  signal alu_src         : std_logic := '0';
  signal swap_b          : std_logic := '0';
  signal exex_rdst       : reg_t := (others => '0');
  signal exex_reg_write  : std_logic := '0';
  signal exmem_rdst      : reg_t := (others => '0');
  signal exmem_reg_write : std_logic := '0';
  signal memwb_rdst      : reg_t := (others => '0');
  signal memwb_reg_write : std_logic := '0';
  signal fwd_a           : sel2_t := (others => '0');
  signal fwd_b           : sel2_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.forwarding_unit
    port map (
      rs1             => rs1,
      rs2             => rs2,
      alu_src         => alu_src,
      swap_b          => swap_b,
      exex_rdst       => exex_rdst,
      exex_reg_write  => exex_reg_write,
      exmem_rdst      => exmem_rdst,
      exmem_reg_write => exmem_reg_write,
      memwb_rdst      => memwb_rdst,
      memwb_reg_write => memwb_reg_write,
      fwd_a           => fwd_a,
      fwd_b           => fwd_b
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

    report "forwarding_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
