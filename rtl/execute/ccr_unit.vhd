-------------------------------------------------------------------------------
-- File        : ccr_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : CCR update + CCR register + Saved CCR. Flags are written at the end of EX1.
-- TODO        :
--   * Keep the register signal named "ccr_r" (wave.do).
--   * flag_op decoding:
--       FLAGOP_NONE -> keep Z, N, C
--       FLAGOP_ZN   -> update Z, N from alu_flags; KEEP previous C (TA rule for NOT/AND/SHR)
--       FLAGOP_ZNC  -> update Z, N, C from alu_flags
--       FLAGOP_SETC -> set C <= '1'; keep Z, N
--   * save_ccr is wired from EX1/EX2.wb_ctrl.is_int_vec (no separate save_ccr control bit).
--   * Write order inside one cycle: restore, then EX1 flags (unless flush = '1'), then clr_flag.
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
    flag_op     : in  sel2_t;     -- ID/EX1.ctrl.ex1.flag_op (FLAGOP_*)
    alu_flags   : in  flags_t;    -- from alu
    flush       : in  std_logic;  -- the EX1 instruction is flushed: no flag write
    clr_flag    : in  flags_t;    -- from branch_unit: clear the tested flag
    save_ccr    : in  std_logic;  -- EX1/EX2.wb_ctrl.is_int_vec (INT, HW-INT)
    restore_ccr : in  std_logic;  -- EX1/EX2.ex2_ctrl.restore_ccr (RTI)
    ccr         : out flags_t     -- current flags (to branch_unit)
  );
end entity ccr_unit;

architecture rtl of ccr_unit is
  signal ccr_r   : flags_t;   -- name used by wave.do: keep it
  signal saved_r : flags_t;
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
