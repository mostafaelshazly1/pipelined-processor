-------------------------------------------------------------------------------
-- File        : sp_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Stack pointer: 12-bit register, reset 4095, SP+1 / SP-1, read and written only in EX2.
-- TODO        :
--   * Keep the register signal named "sp_r" (wave.do).
--   * SPWrite = (sp_op /= SPOP_KEEP).
--   * Reset value SP_RESET (4095).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity sp_unit is
  port (
    clk      : in  std_logic;  -- system clock (rising edge)
    rst      : in  std_logic;  -- synchronous reset, active high
    sp_op    : in  sel2_t;  -- SPOP_KEEP / SPOP_INC / SPOP_DEC
    sp       : out addr_t;  -- current SP (push address)
    sp_plus1 : out addr_t  -- SP + 1 (pop address)
  );
end entity sp_unit;

architecture rtl of sp_unit is
  signal sp_r : addr_t;   -- name used by wave.do: keep it
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
