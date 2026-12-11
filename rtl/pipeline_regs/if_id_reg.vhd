-------------------------------------------------------------------------------
-- File        : if_id_reg.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : IF/ID register: 14 bits (PC field 12, Valid, IntInj). The instruction itself is the memory output q.
-- TODO        :
--   * flush has priority over en (clears valid and int_inj).
--   * Area rule (Cyclone V ALMs): only reset/flush valid and int_inj; do NOT reset pc_field.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity if_id_reg is
  port (
    clk         : in  std_logic;  -- system clock (rising edge)
    rst         : in  std_logic;  -- synchronous reset, active high
    en          : in  std_logic;  -- 0 = hold (stall)
    flush       : in  std_logic;  -- Valid <= 0, IntInj <= 0
    pc_field_in : in  addr_t;     -- PC+1, or PC when injecting
    valid_in    : in  std_logic;
    int_inj_in  : in  std_logic;
    pc_field    : out addr_t;
    valid       : out std_logic;
    int_inj     : out std_logic
  );
end entity if_id_reg;

architecture rtl of if_id_reg is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
