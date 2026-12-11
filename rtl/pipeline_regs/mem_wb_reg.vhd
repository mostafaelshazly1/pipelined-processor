-------------------------------------------------------------------------------
-- File        : mem_wb_reg.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : MEM/WB register: 41 bits. Load data is NOT stored here (it is on q in WB).
--               wb_ctrl 4 · mtor 1 (from EX2/MEM.mem_read) · result 32 · rdst 3 · int_idx 1.
-- TODO        :
--   * Plain register; reset clears ONLY wb_ctrl and mtor (do NOT reset result/rdst/int_idx).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity mem_wb_reg is
  port (
    clk        : in  std_logic;  -- system clock (rising edge)
    rst        : in  std_logic;  -- synchronous reset, active high
    wb_ctrl_in : in  wb_ctrl_t;  -- 4 bits
    mtor_in    : in  std_logic;  -- EX2/MEM.mem_ctrl.mem_read
    result_in  : in  word_t;
    rdst_in    : in  reg_t;
    int_idx_in : in  std_logic;  -- EX2/MEM.int_idx
    wb_ctrl    : out wb_ctrl_t;
    mtor       : out std_logic;
    result     : out word_t;
    rdst       : out reg_t;
    int_idx    : out std_logic
  );
end entity mem_wb_reg;

architecture rtl of mem_wb_reg is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
