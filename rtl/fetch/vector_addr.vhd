-------------------------------------------------------------------------------
-- File        : vector_addr.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Vector address: Reset -> 0, HW interrupt -> 1, INT index -> 2 + index.
--               Pure combinational. Only the low 2 bits can be non-zero.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity vector_addr is
  port (
    vec_sel  : in  sel2_t;     -- VEC_RESET / VEC_HW / VEC_INT (from int_reset_halt)
    int_idx  : in  std_logic;  -- MEM/WB.int_idx (via wb_stage.int_idx): INT 0 or INT 1
    vec_addr : out addr_t      -- to addr_sel
  );
end entity vector_addr;

architecture rtl of vector_addr is
  constant ZERO_HI : std_logic_vector(ADDR_W-1 downto 2) := (others => '0');
  signal int_vec   : addr_t;
begin

  int_vec <= ZERO_HI & '1' & int_idx;                         -- 2 + index

  with vec_sel select
    vec_addr <= std_logic_vector(to_unsigned(1, ADDR_W)) when VEC_HW,   -- M[1]
                int_vec                                   when VEC_INT,  -- M[2 + index]
                (others => '0')                           when others;   -- VEC_RESET: M[0]

end architecture rtl;
