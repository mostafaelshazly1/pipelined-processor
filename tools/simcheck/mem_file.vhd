-------------------------------------------------------------------------------
-- mem_file.vhd : GHDL-only architecture "filesim" of rtl/memory/memory.vhd.
-- Same logic as the rtl architecture (write on the rising edge, registered
-- address, q = ram(addr_r)); the contents are read from ./prog.mem. It is
-- analyzed after the RTL, so it becomes the default binding for u_memory in
-- tools/simcheck only. NOT part of the Quartus build or of sim/compile.do.
-------------------------------------------------------------------------------
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.textio.all;
use work.cpu_pkg.all;
architecture filesim of memory is
  type ram_t is array (0 to MEM_SIZE-1) of word_t;
  impure function load return ram_t is
    file f : text open read_mode is "prog.mem"; variable l : line; variable r : ram_t := (others => (others => '0'));
    variable w : word_t;
  begin
    for i in 0 to MEM_SIZE-1 loop exit when endfile(f); readline(f, l); hread(l, w); r(i) := w; end loop;
    return r;
  end function;
  signal ram    : ram_t := load;
  signal addr_r : addr_t;
begin
  process (clk) begin
    if rising_edge(clk) then
      if we = '1' then ram(to_integer(unsigned(addr))) <= din; end if;
      addr_r <= addr;
    end if;
  end process;
  q <= ram(to_integer(unsigned(addr_r)));
end architecture;
