-------------------------------------------------------------------------------
-- File        : id_ex1_reg_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for id_ex1_reg (117/118 bits). Self-checking.
-- TODO        :
--   * Load and flush (flush/rst clears ctrl and pred; data fields need not reset).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity id_ex1_reg_tb is
end entity id_ex1_reg_tb;

architecture sim of id_ex1_reg_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk         : std_logic := '0';
  signal rst         : std_logic := '0';
  signal flush       : std_logic := '0';
  signal ctrl_in     : ctrl_t := CTRL_NOP;
  signal pred_in     : std_logic := '0';
  signal pc_field_in : addr_t := (others => '0');
  signal data1_in    : word_t := (others => '0');
  signal data2_in    : word_t := (others => '0');
  signal imm12_in    : addr_t := (others => '0');
  signal rdst_in     : reg_t := (others => '0');
  signal rs1_in      : reg_t := (others => '0');
  signal rs2_in      : reg_t := (others => '0');
  signal ctrl        : ctrl_t := CTRL_NOP;
  signal pred        : std_logic := '0';
  signal pc_field    : addr_t := (others => '0');
  signal data1       : word_t := (others => '0');
  signal data2       : word_t := (others => '0');
  signal imm12       : addr_t := (others => '0');
  signal rdst        : reg_t := (others => '0');
  signal rs1         : reg_t := (others => '0');
  signal rs2         : reg_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.id_ex1_reg
    port map (
      clk         => clk,
      rst         => rst,
      flush       => flush,
      ctrl_in     => ctrl_in,
      pred_in     => pred_in,
      pc_field_in => pc_field_in,
      data1_in    => data1_in,
      data2_in    => data2_in,
      imm12_in    => imm12_in,
      rdst_in     => rdst_in,
      rs1_in      => rs1_in,
      rs2_in      => rs2_in,
      ctrl        => ctrl,
      pred        => pred,
      pc_field    => pc_field,
      data1       => data1,
      data2       => data2,
      imm12       => imm12,
      rdst        => rdst,
      rs1         => rs1,
      rs2         => rs2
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
    wait for 1 * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';

    ---------------------------------------------------------------------------
    -- TODO: test cases. Pattern:
    --   <drive inputs>;
    --   wait for CLK_PERIOD;          (or: wait until falling_edge(clk);)
    --   check(<output> = <expected>, "what this checks");
    ---------------------------------------------------------------------------

    report "id_ex1_reg_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
