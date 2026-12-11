-------------------------------------------------------------------------------
-- File        : mem_stage_tb.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : SKELETON - write the test cases
-- Description : Unit testbench for mem_stage. Self-checking: every check prints PASS/FAIL, the summary is at the end.
-- TODO        :
--   * LDD (read only), PUSH/STD/CALL (write with store_data pass-through).
--   * 1-cycle reset check: rst = 1 forces mem_op = 0 and mem_we = 0 even when mem_read/mem_write = 1.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity mem_stage_tb is
end entity mem_stage_tb;

architecture sim of mem_stage_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal rst          : std_logic := '0';
  signal mem_ctrl     : mem_ctrl_t := MEM_NOP;
  signal store_data   : word_t := (others => '0');
  signal mem_addr     : addr_t := (others => '0');
  signal mem_op       : std_logic := '0';
  signal mem_we       : std_logic := '0';
  signal mem_din      : word_t := (others => '0');
  signal mem_addr_out : addr_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.mem_stage
    port map (
      rst          => rst,
      mem_ctrl     => mem_ctrl,
      store_data   => store_data,
      mem_addr     => mem_addr,
      mem_op       => mem_op,
      mem_we       => mem_we,
      mem_din      => mem_din,
      mem_addr_out => mem_addr_out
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

    report "mem_stage_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
