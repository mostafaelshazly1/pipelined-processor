-------------------------------------------------------------------------------
-- File        : mem_stage.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : DONE
-- Description : MEM stage: memory request and write-data pass-through (StoreSel moved to EX2).
--               Pure combinational; forces mem_op = 0 and mem_we = 0 when rst = 1
--               for 1-cycle reset compliance (never writes RAM or blocks M[0] VecRead).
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

  -- Suppress memory requests during rst so a 1-cycle mid-run reset never
  -- writes to RAM and never blocks VecRead of M[0] on the reset edge.
  mem_op       <= '0' when rst = '1' else (mem_ctrl.mem_read or mem_ctrl.mem_write);
  mem_we       <= '0' when rst = '1' else mem_ctrl.mem_write;
  mem_din      <= store_data;
  mem_addr_out <= mem_addr;

end architecture rtl;
