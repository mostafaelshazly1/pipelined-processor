-------------------------------------------------------------------------------
-- File        : pc_unit_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for pc_unit. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--               Inputs change after a falling edge and are checked at the next falling edge.
--               Covers: each pc_src value loads the right input, unused select "11" acts as
--               PC+1, pc_write = 0 holds, pc_plus1 output, wrap 4095 -> 0, a 1-cycle reset
--               (exactly one rising edge) gives 0 and beats pc_write.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity pc_unit_tb is
end entity pc_unit_tb;

architecture sim of pc_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk          : std_logic := '0';
  signal rst          : std_logic := '0';
  signal pc_write     : std_logic := '0';
  signal pc_src       : sel2_t := (others => '0');
  signal q_target     : addr_t := (others => '0');
  signal redir_target : addr_t := (others => '0');
  signal pc           : addr_t := (others => '0');
  signal pc_plus1     : addr_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.pc_unit
    port map (
      clk          => clk,
      rst          => rst,
      pc_write     => pc_write,
      pc_src       => pc_src,
      q_target     => q_target,
      redir_target => redir_target,
      pc           => pc,
      pc_plus1     => pc_plus1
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

    procedure tick is
    begin
      wait until falling_edge(clk);
    end procedure;

    function a(n : natural) return addr_t is
    begin
      return std_logic_vector(to_unsigned(n, ADDR_W));
    end function;
  begin
    -- 1-cycle reset: rst high across exactly one rising edge
    rst <= '1';
    tick;
    rst <= '0';
    check(pc = a(0), "1-cycle reset gives PC = 0");
    check(pc_plus1 = a(1), "pc_plus1 = PC + 1 after reset");

    -- PC + 1
    pc_write <= '1';
    pc_src   <= PCSRC_PC1;
    tick;
    check(pc = a(1), "PCSRC_PC1: 0 -> 1");
    tick;
    check(pc = a(2) and pc_plus1 = a(3), "PCSRC_PC1: 1 -> 2, pc_plus1 = 3");

    -- q[11:0] (jump or LoadPC)
    q_target     <= a(16#123#);
    redir_target <= a(16#456#);
    pc_src       <= PCSRC_Q;
    tick;
    check(pc = a(16#123#), "PCSRC_Q loads q_target (0x123)");
    check(pc_plus1 = a(16#124#), "pc_plus1 follows the new PC");

    -- RedirTarget (mispredict)
    pc_src <= PCSRC_REDIR;
    tick;
    check(pc = a(16#456#), "PCSRC_REDIR loads redir_target (0x456)");

    -- unused select acts as PC + 1
    pc_src <= "11";
    tick;
    check(pc = a(16#457#), "unused pc_src 11 acts as PC + 1");

    -- hold
    pc_write <= '0';
    pc_src   <= PCSRC_Q;
    q_target <= a(16#ABC#);
    tick;
    check(pc = a(16#457#), "pc_write = 0 holds PC (PCSRC_Q ignored)");
    pc_src <= PCSRC_PC1;
    tick;
    tick;
    check(pc = a(16#457#), "pc_write = 0 holds PC over several cycles");

    -- wrap at the top of the address space
    pc_write <= '1';
    pc_src   <= PCSRC_Q;
    q_target <= a(4095);
    tick;
    check(pc = a(4095) and pc_plus1 = a(0), "PC = 4095, pc_plus1 wraps to 0");
    pc_src <= PCSRC_PC1;
    tick;
    check(pc = a(0), "PC + 1 wraps 4095 -> 0");

    -- reset beats pc_write (mid-run 1-cycle reset)
    pc_src   <= PCSRC_Q;
    q_target <= a(16#777#);
    tick;
    check(pc = a(16#777#), "loaded 0x777 before reset");
    rst      <= '1';
    pc_write <= '1';
    pc_src   <= PCSRC_REDIR;
    tick;
    rst <= '0';
    check(pc = a(0), "mid-run 1-cycle reset gives 0 although pc_write = 1");
    pc_write <= '0';
    tick;
    check(pc = a(0), "after reset, pc_write = 0 keeps 0 (LoadPC will load M[0])");

    report "pc_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
