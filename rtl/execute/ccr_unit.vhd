-------------------------------------------------------------------------------
-- File        : ccr_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : CCR update + CCR register + Saved CCR. Flags are written at the end of EX1.
-- TODO        :
--   * Keep the register signal named "ccr_r" (wave.do).
--   * Write order inside one cycle: restore, then EX1 flags (FlagEn / SETC), then clear.
--   * Think: a younger instruction in EX1 and ClrFlag in EX2 in the same cycle (with DYN_PRED). Document what wins.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ccr_unit is
  port (
    clk         : in  std_logic;  -- system clock (rising edge)
    rst         : in  std_logic;  -- synchronous reset, active high
    flag_en     : in  flags_t;  -- ID/EX1 FlagEn
    alu_flags   : in  flags_t;  -- from alu
    setc        : in  std_logic;  -- ID/EX1 SETC
    flush       : in  std_logic;  -- the EX1 instruction is flushed: no flag write
    clr_flag    : in  flags_t;  -- from branch_unit: clear the tested flag
    save_ccr    : in  std_logic;  -- EX1/EX2 SaveCCR (INT, HW-INT)
    restore_ccr : in  std_logic;  -- EX1/EX2 RestoreCCR (RTI)
    ccr         : out flags_t  -- current flags (to branch_unit)
  );
end entity ccr_unit;

architecture rtl of ccr_unit is
  signal ccr_r   : flags_t;   -- name used by wave.do: keep it
  signal saved_r : flags_t;
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
