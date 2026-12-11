-------------------------------------------------------------------------------
-- File        : mem_wb_reg.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : MEM/WB register: 40 bits. Load data is NOT stored here (it is on q in WB).
-- TODO        :
--   * Plain register, reset clears the control part.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity mem_wb_reg is
  port (
    clk        : in  std_logic;  -- system clock (rising edge)
    rst        : in  std_logic;  -- synchronous reset, active high
    wb_ctrl_in : in  wb_ctrl_t;
    result_in  : in  word_t;
    rdst_in    : in  reg_t;
    wb_ctrl    : out wb_ctrl_t;
    result     : out word_t;
    rdst       : out reg_t
  );
end entity mem_wb_reg;

architecture rtl of mem_wb_reg is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
