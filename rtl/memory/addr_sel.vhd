-------------------------------------------------------------------------------
-- File        : addr_sel.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Address select logic + memory address mux: MEM stage first, then a vector
--               read, otherwise fetch (PC). This is how the one-port structural hazard is
--               solved: when the MEM stage owns the port, fetch waits (pc_control).
--               Pure combinational (no latch: every output is assigned on every path).
--               1-cycle reset: mem_stage forces mem_op = 0 during rst = 1, pc_control
--               drives vec_read = 1 and int_reset_halt selects VEC_RESET (vec_addr = 0),
--               so addr = 0 on the very first reset clock edge.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity addr_sel is
  port (
    mem_op   : in  std_logic;  -- MemRead or MemWrite of EX2/MEM (0 during rst)
    vec_read : in  std_logic;  -- from pc_control (1 during rst)
    pc_addr  : in  addr_t;     -- PC register
    vec_addr : in  addr_t;     -- from vector_addr
    mem_addr : in  addr_t;     -- EX2/MEM.MemAddr
    addr     : out addr_t;     -- to memory
    sel      : out sel2_t      -- AddrSel: ASEL_PC / ASEL_VEC / ASEL_MEM
  );
end entity addr_sel;

architecture rtl of addr_sel is
begin

  -- Priority: MEM stage > vector read > fetch.
  sel  <= ASEL_MEM when mem_op = '1'   else
          ASEL_VEC when vec_read = '1' else
          ASEL_PC;

  addr <= mem_addr when mem_op = '1'   else
          vec_addr when vec_read = '1' else
          pc_addr;

end architecture rtl;
