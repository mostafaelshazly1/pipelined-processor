-------------------------------------------------------------------------------
-- simcheck_tb.vhd : GHDL-only (VHDL-2008) trace testbench for tools/simcheck.
-- Reads prog.cfg (IN.PORT, cycles, INTR cycles) from the current folder, runs
-- the processor after a 1-cycle reset (or with a second 1-cycle reset in the
-- middle of the run when RST_AT > 0) and writes prog.out: after every rising
-- edge, "cycle PC R0..R7 SP ZNC Halt OUT.PORT", the same format gen.js writes
-- from the reference simulator. External names read the state, so the RTL
-- needs no debug ports. NOT part of the Quartus build or of sim/compile.do.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.cpu_pkg.all;

entity simcheck_tb is
  generic (DYN_PRED : boolean := false; RST_AT : natural := 0);
end entity;
architecture sim of simcheck_tb is
  signal clk : std_logic := '0'; signal rst : std_logic := '1'; signal intr_in : std_logic := '0';
  signal in_port : word_t := (others => '0'); signal out_port : word_t;
  type iv_t is array (0 to 63) of integer;
  function h(v : std_logic_vector) return string is begin return to_hstring(v); end;
begin
  dut : entity work.processor generic map (DYN_PRED => DYN_PRED)
    port map (clk => clk, rst => rst, intr_in => intr_in, in_port => in_port, out_port => out_port);
  process
    file fc : text open read_mode is "prog.cfg"; file fo : text open write_mode is "prog.out";
    variable l, o : line; variable w : word_t; variable n, k, ni : integer; variable iv : iv_t := (others => -1);
    alias pc   is << signal .simcheck_tb.dut.u_pc.pc_r : addr_t >>;
    alias regs is << signal .simcheck_tb.dut.u_regfile.regs : regs_t >>;
    alias sp   is << signal .simcheck_tb.dut.u_sp.sp_r : addr_t >>;
    alias ccr  is << signal .simcheck_tb.dut.u_ccr.ccr_r : flags_t >>;
    alias hlt  is << signal .simcheck_tb.dut.u_irh.halt_r : std_logic >>;
    variable hit : boolean; variable bit3 : std_logic_vector(2 downto 0);
  begin
    readline(fc, l); hread(l, w); in_port <= w;
    readline(fc, l); read(l, n);
    ni := 0;
    while not endfile(fc) loop readline(fc, l); read(l, k); iv(ni) := k; ni := ni + 1; end loop;
    rst <= '1';
    wait for 5 ns; clk <= '1'; wait for 5 ns; clk <= '0';   -- the one reset edge
    rst <= '0';
    if RST_AT > 0 then   -- run RST_AT-1 cycles (INTR at those cycles too), then a 1-cycle reset in mid-run
      for c in 1 to RST_AT - 1 loop
        hit := false; for i in 0 to ni-1 loop if iv(i) = c then hit := true; end if; end loop;
        if hit then intr_in <= '1'; else intr_in <= '0'; end if;
        wait for 5 ns; clk <= '1'; wait for 5 ns; clk <= '0';
      end loop;
      intr_in <= '0'; rst <= '1'; wait for 5 ns; clk <= '1'; wait for 5 ns; clk <= '0'; rst <= '0';
    end if;
    for c in 1 to n loop
      hit := false; for i in 0 to ni-1 loop if iv(i) = c then hit := true; end if; end loop;
      if hit then intr_in <= '1'; else intr_in <= '0'; end if;
      wait for 5 ns; clk <= '1'; wait for 1 ns;
      write(o, integer'image(c) & " " & h(pc));
      for r in 0 to 7 loop write(o, " " & h(regs(r))); end loop;
      bit3 := ccr(FLAG_Z) & ccr(FLAG_N) & ccr(FLAG_C);
      write(o, " " & h(sp) & " " & to_string(bit3) & " " & to_string(hlt) & " " & h(out_port));
      writeline(fo, o);
      wait for 4 ns; clk <= '0';
    end loop;
    wait;
  end process;
end;
