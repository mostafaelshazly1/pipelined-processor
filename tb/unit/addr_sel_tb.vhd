-------------------------------------------------------------------------------
-- File        : addr_sel_tb.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for addr_sel. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--               All 4 combinations of mem_op / vec_read with three different addresses (so a wrong
--               mux input is visible), edge addresses 0 and 4095, and the 1-cycle reset case
--               (mem_op = 0, vec_read = 1, vec_addr = 0 -> addr = 0).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity addr_sel_tb is
end entity addr_sel_tb;

architecture sim of addr_sel_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal mem_op   : std_logic := '0';
  signal vec_read : std_logic := '0';
  signal pc_addr  : addr_t := (others => '0');
  signal vec_addr : addr_t := (others => '0');
  signal mem_addr : addr_t := (others => '0');
  signal addr     : addr_t := (others => '0');
  signal sel      : sel2_t := (others => '0');
begin

  dut : entity work.addr_sel
    port map (
      mem_op   => mem_op,
      vec_read => vec_read,
      pc_addr  => pc_addr,
      vec_addr => vec_addr,
      mem_addr => mem_addr,
      addr     => addr,
      sel      => sel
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

    procedure drive(m, v : std_logic; pc, vec, mem : natural) is
    begin
      mem_op   <= m;
      vec_read <= v;
      pc_addr  <= std_logic_vector(to_unsigned(pc,  ADDR_W));
      vec_addr <= std_logic_vector(to_unsigned(vec, ADDR_W));
      mem_addr <= std_logic_vector(to_unsigned(mem, ADDR_W));
      wait for CLK_PERIOD;   -- pure combinational: just let it settle
    end procedure;

    function a(n : natural) return addr_t is
    begin
      return std_logic_vector(to_unsigned(n, ADDR_W));
    end function;
  begin
    ---------------------------------------------------------------------------
    -- All 4 combinations of mem_op / vec_read (PC = 0x123, vec = 0x002, mem = 0xABC)
    ---------------------------------------------------------------------------
    drive('0', '0', 16#123#, 16#002#, 16#ABC#);
    check(sel = ASEL_PC  and addr = a(16#123#), "mem_op=0 vec_read=0 -> fetch (PC)");

    drive('0', '1', 16#123#, 16#002#, 16#ABC#);
    check(sel = ASEL_VEC and addr = a(16#002#), "mem_op=0 vec_read=1 -> vector");

    drive('1', '0', 16#123#, 16#002#, 16#ABC#);
    check(sel = ASEL_MEM and addr = a(16#ABC#), "mem_op=1 vec_read=0 -> MEM stage");

    drive('1', '1', 16#123#, 16#002#, 16#ABC#);
    check(sel = ASEL_MEM and addr = a(16#ABC#), "mem_op=1 vec_read=1 -> MEM stage wins over vector");

    ---------------------------------------------------------------------------
    -- Edge addresses
    ---------------------------------------------------------------------------
    drive('0', '0', 4095, 1, 0);
    check(addr = a(4095), "fetch at PC = 4095");

    drive('1', '0', 0, 1, 4095);
    check(addr = a(4095), "MEM access at 4095 (top of stack, first PUSH)");

    drive('1', '0', 4095, 1, 0);
    check(addr = a(0), "MEM access at address 0");

    ---------------------------------------------------------------------------
    -- 1-cycle reset: mem_stage forces mem_op = 0, pc_control drives vec_read = 1,
    -- vector_addr gives 0 -> the memory reads M[0] on the reset edge
    ---------------------------------------------------------------------------
    drive('0', '1', 16#3A7#, 0, 16#555#);
    check(sel = ASEL_VEC and addr = a(0), "reset: vec_read with VEC_RESET -> addr = 0 whatever PC / MemAddr hold");

    ---------------------------------------------------------------------------
    -- Interrupt vectors M[1], M[2], M[3]
    ---------------------------------------------------------------------------
    drive('0', '1', 16#040#, 1, 16#FFF#);
    check(addr = a(1), "HW-INT vector read: addr = 1");
    drive('0', '1', 16#040#, 3, 16#FFF#);
    check(addr = a(3), "INT 1 vector read: addr = 3");

    ---------------------------------------------------------------------------
    -- Changing only the unselected inputs does not change addr
    ---------------------------------------------------------------------------
    drive('0', '0', 16#200#, 16#FFF#, 16#FFF#);
    check(addr = a(16#200#), "fetch: vec_addr / mem_addr changes are ignored");

    report "addr_sel_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    wait;
  end process;

end architecture sim;
