-------------------------------------------------------------------------------
-- File        : register_file.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : Register file R0-R7 (all writable): 2 combinational read ports with write-through bypass,
--               ONE synchronous write port on rising_edge(clk), synchronous active-high reset.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity register_file is
  port (
    clk     : in  std_logic;  -- system clock (rising edge)
    rst     : in  std_logic;  -- synchronous reset, active high
    rs1     : in  reg_t;
    rs2     : in  reg_t;
    we      : in  std_logic;  -- RegWrite from WB
    wr_addr : in  reg_t;  -- MEM/WB.Rdst
    wr_data : in  word_t;  -- WB data
    data1   : out word_t;
    data2   : out word_t
  );
end entity register_file;

architecture rtl of register_file is
  signal regs : regs_t;   -- name used by wave.do: keep it
  -- All 256 architectural bits reside in resettable flip-flops.
  -- Only the two read selectors use DSPs. The ninth input is WB bypass.
  subtype sel_t is unsigned(24 downto 0);
  signal sel1, sel2 : sel_t;
  signal mux1, mux2 : std_logic_vector(32 downto 0);
  type lanes_t is array (0 to 8) of std_logic_vector(32 downto 0);
  signal lanes : lanes_t;
  function select_lane(rs : reg_t; enable : std_logic; dst : reg_t) return sel_t is
    variable mask : sel_t := (others => '0');
  begin
    if enable = '1' and dst = rs then
      mask(0) := '1';
    else
      mask(24 - 3 * to_integer(unsigned(rs))) := '1';
    end if;
    return mask;
  end;
begin

  -- Synchronous write on rising edge; synchronous reset clears R0..R7
  write_proc : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        regs <= (others => (others => '0'));
      elsif we = '1' then
        regs(to_integer(unsigned(wr_addr))) <= wr_data;
      end if;
    end if;
  end process write_proc;

  sel1 <= select_lane(rs1,we,wr_addr);
  sel2 <= select_lane(rs2,we,wr_addr);
  reg_lanes: for i in 0 to 7 generate
    lanes(i) <= '0' & regs(i);
  end generate;
  -- When writes are disabled this lane is never selected.
  lanes(8) <= '0' & wr_data when we = '1' else (others=>'0');

  -- Nine 3-bit fields per slice. Align one field at bits 26..24.
  read_mux: for i in 0 to 10 generate
    signal packed : unsigned(26 downto 0);
    signal p1, p2 : unsigned(51 downto 0);
    attribute multstyle : string;
    attribute multstyle of p1,p2 : signal is "dsp";
  begin
    inputs: for j in 0 to 8 generate
      packed(3*j+2 downto 3*j) <= unsigned(lanes(j)(3*i+2 downto 3*i));
    end generate;
    p1 <= packed * sel1;
    p2 <= packed * sel2;
    mux1(3*i+2 downto 3*i) <= std_logic_vector(p1(26 downto 24));
    mux2(3*i+2 downto 3*i) <= std_logic_vector(p2(26 downto 24));
  end generate;
  data1 <= mux1(31 downto 0);
  data2 <= mux2(31 downto 0);
end architecture rtl;
