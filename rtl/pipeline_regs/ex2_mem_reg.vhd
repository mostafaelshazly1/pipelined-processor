-------------------------------------------------------------------------------
-- File        : ex2_mem_reg.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : EX2/MEM register: 54 bits. Never flushed (EX2 is past the branch).
--               ctrl 6 (mem 2, wb 4) · result 32 · mem_addr 12 · rdst 3 · int_idx 1.
--               No separate Data2 or PC_field: EX2 StoreSel mux puts zero-ext(pc_or_base) into result_in for CALL/INT/HW-INT.
-- TODO        :
--   * Plain register; reset clears ONLY mem_ctrl and wb_ctrl (do NOT reset data/address/rdst/int_idx).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ex2_mem_reg is
  port (
    clk         : in  std_logic;   -- system clock (rising edge)
    rst         : in  std_logic;   -- synchronous reset, active high
    mem_ctrl_in : in  mem_ctrl_t;  -- 2 bits
    wb_ctrl_in  : in  wb_ctrl_t;   -- 4 bits
    result_in   : in  word_t;      -- ALU/store result, or zero-ext(pc_or_base) when store_sel = 1
    mem_addr_in : in  addr_t;
    rdst_in     : in  reg_t;
    int_idx_in  : in  std_logic;   -- EX1/EX2.result(0) saved for INT
    mem_ctrl    : out mem_ctrl_t;
    wb_ctrl     : out wb_ctrl_t;
    result      : out word_t;      -- drives forwarding tap 2 AND mem_stage.store_data
    mem_addr    : out addr_t;
    rdst        : out reg_t;
    int_idx     : out std_logic
  );
end entity ex2_mem_reg;

architecture rtl of ex2_mem_reg is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
