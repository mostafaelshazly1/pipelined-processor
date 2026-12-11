-------------------------------------------------------------------------------
-- File        : register_file_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for register_file. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * Write each register, read on both ports.
--   * Same-cycle write + read of the same register returns the new value (bypass).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity register_file_tb is
end entity register_file_tb;

architecture sim of register_file_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk     : std_logic := '0';
  signal rst     : std_logic := '0';
  signal rs1     : reg_t := (others => '0');
  signal rs2     : reg_t := (others => '0');
  signal we      : std_logic := '0';
  signal wr_addr : reg_t := (others => '0');
  signal wr_data : word_t := (others => '0');
  signal data1   : word_t := (others => '0');
  signal data2   : word_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.register_file
    port map (
      clk     => clk,
      rst     => rst,
      rs1     => rs1,
      rs2     => rs2,
      we      => we,
      wr_addr => wr_addr,
      wr_data => wr_data,
      data1   => data1,
      data2   => data2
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

    report "register_file_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
