-------------------------------------------------------------------------------
-- File        : register_file.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Register file R0-R7: 2 read ports, ONE write port. A write in WB is seen by a read in the same cycle.
-- TODO        :
--   * Keep the array signal named "regs" (wave.do shows /processor_tb/dut/u_regfile/regs).
--   * Write on rising_edge(clk). Read combinationally.
--   * "Write first half, read second half": add a bypass (if we and wr_addr = rs then data = wr_data). Do NOT use the falling edge.
--   * Reset clears R0..R7 to 0.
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

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
