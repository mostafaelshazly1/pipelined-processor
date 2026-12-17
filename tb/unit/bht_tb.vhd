-------------------------------------------------------------------------------
-- File        : bht_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for bht. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--               Two DUTs: DYN_PRED = true (dut) and DYN_PRED = false (dut_static), same inputs.
--               Covers: reset to 01 (predict not taken), counting up/down, saturation at 00
--               and 11, entries are independent, upd_en = 0 does not update, read and
--               update of different entries in the same cycle, 1-cycle reset back to 01,
--               DYN_PRED = false gives pred_t = 0 always.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity bht_tb is
end entity bht_tb;

architecture sim of bht_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk           : std_logic := '0';
  signal rst           : std_logic := '0';
  signal rd_idx        : bhtidx_t := (others => '0');
  signal upd_en        : std_logic := '0';
  signal upd_idx       : bhtidx_t := (others => '0');
  signal upd_taken     : std_logic := '0';
  signal pred_t        : std_logic := '0';
  signal pred_t_static : std_logic := '0';
  signal static_seen_1 : boolean := false;   -- pred_t_static was ever '1'
  signal sim_done : boolean := false;
begin

  dut : entity work.bht
    generic map (DYN_PRED => true)
    port map (
      clk       => clk,
      rst       => rst,
      rd_idx    => rd_idx,
      upd_en    => upd_en,
      upd_idx   => upd_idx,
      upd_taken => upd_taken,
      pred_t    => pred_t
    );

  dut_static : entity work.bht
    generic map (DYN_PRED => false)
    port map (
      clk       => clk,
      rst       => rst,
      rd_idx    => rd_idx,
      upd_en    => upd_en,
      upd_idx   => upd_idx,
      upd_taken => upd_taken,
      pred_t    => pred_t_static
    );

  clk_gen : process
  begin
    while not sim_done loop
      clk <= '0'; wait for CLK_PERIOD / 2;
      clk <= '1'; wait for CLK_PERIOD / 2;
    end loop;
    wait;
  end process;

  -- watch the static build for the whole run
  static_mon : process (pred_t_static)
  begin
    if pred_t_static = '1' then
      static_seen_1 <= true;
    end if;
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

    function idx(n : natural) return bhtidx_t is
    begin
      return std_logic_vector(to_unsigned(n, 4));
    end function;

    -- one update of entry n
    procedure update(n : natural; taken : std_logic) is
    begin
      upd_en    <= '1';
      upd_idx   <= idx(n);
      upd_taken <= taken;
      tick;
      upd_en    <= '0';
    end procedure;

    -- read entry n (combinational read)
    procedure read(n : natural) is
    begin
      rd_idx <= idx(n);
      wait for 1 ns;
    end procedure;
  begin
    rst <= '1';
    tick;                 -- 1-cycle reset
    rst <= '0';

    for i in 0 to 15 loop
      read(i);
      check(pred_t = '0', "reset: entry " & integer'image(i) & " = 01 predicts not taken");
    end loop;
    tick;                 -- the 16 reads took 16 ns: re-align to a falling edge

    -- 01 -> 10: one taken flips the prediction
    update(5, '1');
    read(5);
    check(pred_t = '1', "entry 5: 01 + taken -> 10, predict taken");
    -- 10 -> 11 -> 11 (saturate)
    update(5, '1');
    update(5, '1');
    update(5, '1');
    read(5);
    check(pred_t = '1', "entry 5: saturates at 11 (still taken)");
    -- from 11 one not-taken -> 10: still taken (hysteresis)
    update(5, '0');
    read(5);
    check(pred_t = '1', "entry 5: 11 + not taken -> 10, still predicts taken");
    -- 10 -> 01: not taken
    update(5, '0');
    read(5);
    check(pred_t = '0', "entry 5: 10 + not taken -> 01, predicts not taken");
    -- 01 -> 00 -> 00 (saturate)
    update(5, '0');
    update(5, '0');
    update(5, '0');
    read(5);
    check(pred_t = '0', "entry 5: saturates at 00");
    -- from 00 one taken -> 01: still not taken; a second -> 10: taken
    update(5, '1');
    read(5);
    check(pred_t = '0', "entry 5: 00 + taken -> 01, still not taken (saturated at 00, not wrapped)");
    update(5, '1');
    read(5);
    check(pred_t = '1', "entry 5: 01 + taken -> 10, taken");

    -- entries are independent
    read(4);
    check(pred_t = '0', "entry 4 untouched by updates of entry 5");
    read(6);
    check(pred_t = '0', "entry 6 untouched by updates of entry 5");
    update(15, '1');
    read(15);
    check(pred_t = '1', "entry 15 (top index) updates");
    read(0);
    check(pred_t = '0', "entry 0 untouched by entry 15");

    -- upd_en = 0 does not update
    upd_en <= '0'; upd_idx <= idx(0); upd_taken <= '1';
    tick; tick;
    read(0);
    check(pred_t = '0', "upd_en = 0: entry 0 not updated");

    -- read one entry while updating another in the same cycle
    rd_idx <= idx(5);
    upd_en <= '1'; upd_idx <= idx(9); upd_taken <= '1';
    wait for 1 ns;
    check(pred_t = '1', "read entry 5 while entry 9 is being updated");
    tick;
    upd_en <= '0';
    read(9);
    check(pred_t = '1', "entry 9 updated in that same cycle");

    -- 1-cycle reset puts every counter back to 01
    rst <= '1';
    tick;
    rst <= '0';
    read(5);
    check(pred_t = '0', "1-cycle reset: entry 5 back to 01");
    read(15);
    check(pred_t = '0', "1-cycle reset: entry 15 back to 01");

    -- static build: pred_t = 0 always
    check(pred_t_static = '0' and not static_seen_1, "DYN_PRED = false: pred_t = 0 for the whole run");

    report "bht_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
