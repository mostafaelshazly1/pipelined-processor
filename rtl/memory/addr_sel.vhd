-------------------------------------------------------------------------------
-- File        : addr_sel.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Address select logic + memory address mux: MEM stage first, then a vector read, otherwise fetch (PC). This is how the structural hazard is solved.
-- TODO        :
--   * sel = ASEL_MEM if mem_op, else ASEL_VEC if vec_read, else ASEL_PC.
--   * addr = matching input. Pure combinational.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity addr_sel is
  port (
    mem_op   : in  std_logic;  -- MemRead or MemWrite of EX2/MEM
    vec_read : in  std_logic;  -- from pc_control
    pc_addr  : in  addr_t;  -- PC register
    vec_addr : in  addr_t;  -- from vector_addr
    mem_addr : in  addr_t;  -- EX2/MEM.MemAddr
    addr     : out addr_t;  -- to memory
    sel      : out sel2_t  -- AddrSel: ASEL_PC / ASEL_VEC / ASEL_MEM
  );
end entity addr_sel;

architecture rtl of addr_sel is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
