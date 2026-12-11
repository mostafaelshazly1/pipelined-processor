-------------------------------------------------------------------------------
-- File        : mem_stage.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : MEM stage: memory request and the StoreSel mux (Data2 or the zero-extended PC field).
-- TODO        :
--   * Pure combinational.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity mem_stage is
  port (
    mem_ctrl     : in  mem_ctrl_t;  -- EX2/MEM
    pc_field     : in  addr_t;  -- return address (CALL, INT, HW-INT)
    data2        : in  word_t;  -- store data (PUSH, STD)
    mem_addr     : in  addr_t;
    mem_op       : out std_logic;  -- MemRead or MemWrite: memory belongs to MEM this cycle
    mem_we       : out std_logic;
    mem_din      : out word_t;  -- StoreSel ? zero-extended PC field : Data2
    mem_addr_out : out addr_t  -- to addr_sel
  );
end entity mem_stage;

architecture rtl of mem_stage is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
