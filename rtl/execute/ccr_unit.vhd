-------------------------------------------------------------------------------
-- File        : ccr_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : CCR update + CCR register + Saved CCR. Flags are written at the end of EX1.
--               flag_op: NONE keeps Z,N,C | ZN updates Z,N and keeps C (NOT, AND, SHR) |
--                        ZNC updates Z,N,C | SETC sets C and keeps Z,N.
--               save_ccr (INT, HW-INT in EX2) copies the CCR into Saved CCR;
--               restore_ccr (RTI in EX2) copies it back.
--               Write order inside one cycle (later steps override earlier ones):
--                 1. restore  2. EX1 flag write (skipped when flush = '1')  3. clr_flag.
--               So if an EX1 write and clr_flag hit the same flag in the same cycle,
--               clr_flag wins. This cannot happen in the pipeline: a taken Jcc that was
--               predicted not taken flushes the EX1 instruction (flush = mispredict), and
--               behind a correctly predicted taken Jcc (DYN_PRED) EX1 holds a bubble
--               (the 1-cycle jump penalty). Restore and an EX1 write cannot overlap
--               either, because RTI stops fetch.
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
  signal ccr_r    : flags_t;   -- name used by wave.do: keep it
  signal saved_r  : flags_t;   -- un-reset (always written by INT/HW-INT before RTI reads it)
  signal zn_we    : std_logic;
  signal c_we     : std_logic;
  signal c_val    : std_logic;
  signal ccr_next : flags_t;
begin

  -- Factor common write controls so each flag bit fits in ONE 6-LUT on Cyclone V:
  --   clr_flag(i), {zn_we/c_we}, {alu_flags(i)/c_val}, restore_ccr, saved_r(i), ccr_r(i) = 6 inputs.
  -- Preserves exact priority: clr_flag > EX1 write (when flush = '0') > restore > hold.
  zn_we <= (not flush) and (flag_op(1) xor flag_op(0));  -- FLAGOP_ZN (01) or FLAGOP_ZNC (10)
  c_we  <= (not flush) and flag_op(1);                   -- FLAGOP_ZNC (10) or FLAGOP_SETC (11)
  c_val <= flag_op(0) or alu_flags(FLAG_C);              -- '1' for SETC (11), alu_flags(C) for ZNC (10)

  ccr_next(FLAG_Z) <= '0'               when clr_flag(FLAG_Z) = '1' else
                      alu_flags(FLAG_Z) when zn_we = '1'            else
                      saved_r(FLAG_Z)   when restore_ccr = '1'      else
                      ccr_r(FLAG_Z);

  ccr_next(FLAG_N) <= '0'               when clr_flag(FLAG_N) = '1' else
                      alu_flags(FLAG_N) when zn_we = '1'            else
                      saved_r(FLAG_N)   when restore_ccr = '1'      else
                      ccr_r(FLAG_N);

  ccr_next(FLAG_C) <= '0'               when clr_flag(FLAG_C) = '1' else
                      c_val             when c_we = '1'             else
                      saved_r(FLAG_C)   when restore_ccr = '1'      else
                      ccr_r(FLAG_C);

  reg_proc : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        ccr_r <= (others => '0');
      else
        ccr_r <= ccr_next;
      end if;
      if save_ccr = '1' then
        saved_r <= ccr_r;   -- flags before this cycle's EX1 write
      end if;
    end if;
  end process reg_proc;

  ccr <= ccr_r;

end architecture rtl;
