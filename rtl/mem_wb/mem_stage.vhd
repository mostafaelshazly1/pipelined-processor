-------------------------------------------------------------------------------
-- File        : mem_stage.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : MEM stage: memory request and write-data pass-through (StoreSel moved to EX2).
-- TODO        :
--   * Pure combinational.
--   * 1-CYCLE RESET COMPLIANCE (TA rule): when rst = '1', force mem_op <= '0' and mem_we <= '0'
--     so a mid-run reset never writes to RAM and never blocks VecRead of M[0] on the reset edge.
--   * Otherwise: mem_op <= mem_ctrl.mem_read or mem_ctrl.mem_write; mem_we <= mem_ctrl.mem_write.
--   * mem_din <= store_data (EX2/MEM.result already holds Data2 or zero-extended PC after EX2 StoreSel mux).
--   * mem_addr_out <= mem_addr.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity mem_stage is
  port (
    rst          : in  std_logic;   -- suppresses mem_op/mem_we during 1-cycle reset
    mem_ctrl     : in  mem_ctrl_t;  -- EX2/MEM
    store_data   : in  word_t;      -- EX2/MEM.result (Data2 or zero-extended PC from EX2 StoreSel mux)
    mem_addr     : in  addr_t;      -- EX2/MEM.mem_addr
    mem_op       : out std_logic;   -- MemRead or MemWrite (0 when rst = '1')
    mem_we       : out std_logic;   -- MemWrite (0 when rst = '1')
    mem_din      : out word_t;      -- to memory.din
    mem_addr_out : out addr_t       -- to addr_sel
  );
end entity mem_stage;

architecture rtl of mem_stage is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
