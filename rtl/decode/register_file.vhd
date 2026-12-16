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

  -- Combinational reads with same-cycle WB write-through bypass
  data1 <= wr_data when (we = '1' and wr_addr = rs1) else
           regs(to_integer(unsigned(rs1)));

  data2 <= wr_data when (we = '1' and wr_addr = rs2) else
           regs(to_integer(unsigned(rs2)));

end architecture rtl;
