-------------------------------------------------------------------------------
-- File        : vector_addr.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Vector address: Reset -> 0, HW interrupt -> 1, INT index -> 2 + index.
-- TODO        :
--   * Pure combinational.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity vector_addr is
  port (
    vec_sel  : in  sel2_t;  -- VEC_RESET / VEC_HW / VEC_INT (from int_reset_halt)
    int_idx  : in  std_logic;  -- MEM/WB.Result[0]
    vec_addr : out addr_t
  );
end entity vector_addr;

architecture rtl of vector_addr is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
