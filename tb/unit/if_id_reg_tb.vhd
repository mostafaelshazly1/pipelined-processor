-------------------------------------------------------------------------------
-- File        : if_id_reg_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for if_id_reg. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--               Covers: load, hold (en = 0), flush clears Valid/IntInj and beats en, flush
--               while held, IntInj load, 1-cycle reset clears Valid/IntInj, pc_field is
--               NOT reset (area rule).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity if_id_reg_tb is
end entity if_id_reg_tb;

architecture sim of if_id_reg_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk         : std_logic := '0';
  signal rst         : std_logic := '0';
  signal en          : std_logic := '0';
  signal flush       : std_logic := '0';
  signal pc_field_in : addr_t := (others => '0');
  signal valid_in    : std_logic := '0';
  signal int_inj_in  : std_logic := '0';
  signal pc_field    : addr_t := (others => '0');
  signal valid       : std_logic := '0';
  signal int_inj     : std_logic := '0';
  signal sim_done : boolean := false;
begin

  dut : entity work.if_id_reg
    port map (
      clk         => clk,
      rst         => rst,
      en          => en,
      flush       => flush,
      pc_field_in => pc_field_in,
      valid_in    => valid_in,
      int_inj_in  => int_inj_in,
      pc_field    => pc_field,
      valid       => valid,
      int_inj     => int_inj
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
    rst <= '1';
    tick;
    rst <= '0';
    check(valid = '0' and int_inj = '0', "1-cycle reset: Valid = 0, IntInj = 0");

    -- load
    en <= '1'; pc_field_in <= a(16#011#); valid_in <= '1'; int_inj_in <= '0';
    tick;
    check(pc_field = a(16#011#) and valid = '1' and int_inj = '0', "load: PC field 0x011, Valid 1");

    -- hold
    en <= '0'; pc_field_in <= a(16#055#); valid_in <= '0'; int_inj_in <= '1';
    tick;
    check(pc_field = a(16#011#) and valid = '1' and int_inj = '0', "en = 0 holds all fields");
    tick;
    check(pc_field = a(16#011#) and valid = '1', "en = 0 holds over two cycles");

    -- injected HW-INT
    en <= '1'; pc_field_in <= a(16#020#); valid_in <= '0'; int_inj_in <= '1';
    tick;
    check(int_inj = '1' and pc_field = a(16#020#), "load IntInj = 1 with PC field = PC");

    -- flush beats en
    en <= '1'; flush <= '1'; pc_field_in <= a(16#030#); valid_in <= '1'; int_inj_in <= '1';
    tick;
    check(valid = '0' and int_inj = '0', "flush with en = 1: Valid = 0, IntInj = 0 (flush wins)");

    -- reload, then flush while held
    flush <= '0'; en <= '1'; pc_field_in <= a(16#040#); valid_in <= '1'; int_inj_in <= '0';
    tick;
    check(valid = '1' and pc_field = a(16#040#), "reload after flush");
    en <= '0'; flush <= '1';
    tick;
    check(valid = '0' and int_inj = '0', "flush also clears while en = 0 (stall)");
    flush <= '0';

    -- reset clears Valid / IntInj but not pc_field
    en <= '1'; pc_field_in <= a(16#0AB#); valid_in <= '1'; int_inj_in <= '1';
    tick;
    check(valid = '1' and int_inj = '1' and pc_field = a(16#0AB#), "load Valid = 1, IntInj = 1, PC field 0x0AB");
    en <= '0'; rst <= '1';
    tick;
    rst <= '0';
    check(valid = '0' and int_inj = '0', "mid-run 1-cycle reset clears Valid and IntInj");
    check(pc_field = a(16#0AB#), "pc_field is not reset (area rule: data FFs un-reset)");

    report "if_id_reg_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
