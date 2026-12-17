-------------------------------------------------------------------------------
-- File        : vector_addr_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for vector_addr. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--               All four results 0, 1, 2, 3; int_idx ignored for reset and HW; unused
--               vec_sel "11" gives 0; upper address bits always 0.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity vector_addr_tb is
end entity vector_addr_tb;

architecture sim of vector_addr_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal vec_sel  : sel2_t := (others => '0');
  signal int_idx  : std_logic := '0';
  signal vec_addr : addr_t := (others => '0');
begin

  dut : entity work.vector_addr
    port map (
      vec_sel  => vec_sel,
      int_idx  => int_idx,
      vec_addr => vec_addr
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

    procedure drive(sel : sel2_t; idx : std_logic) is
    begin
      vec_sel <= sel;
      int_idx <= idx;
      wait for CLK_PERIOD;   -- pure combinational: just let it settle
    end procedure;

    function a(n : natural) return addr_t is
    begin
      return std_logic_vector(to_unsigned(n, ADDR_W));
    end function;
  begin
    drive(VEC_RESET, '0'); check(vec_addr = a(0), "reset vector -> 0");
    drive(VEC_RESET, '1'); check(vec_addr = a(0), "reset vector ignores int_idx -> 0");
    drive(VEC_HW,    '0'); check(vec_addr = a(1), "HW interrupt -> 1");
    drive(VEC_HW,    '1'); check(vec_addr = a(1), "HW interrupt ignores int_idx -> 1");
    drive(VEC_INT,   '0'); check(vec_addr = a(2), "INT 0 -> 2");
    drive(VEC_INT,   '1'); check(vec_addr = a(3), "INT 1 -> 3");
    drive("11",      '1'); check(vec_addr = a(0), "unused vec_sel 11 -> 0");

    report "vector_addr_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    wait;
  end process;

end architecture sim;
