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
  signal saved_r  : flags_t;
  signal ccr_next : flags_t;
begin

  -- Next CCR value. Starts from the current value, so every path has a default (no latch).
  next_proc : process (ccr_r, saved_r, flag_op, alu_flags, flush, clr_flag, restore_ccr)
    variable n : flags_t;
  begin
    n := ccr_r;

    if restore_ccr = '1' then
      n := saved_r;
    end if;

    if flush = '0' then
      case flag_op is
        when FLAGOP_ZN =>
          n(FLAG_Z) := alu_flags(FLAG_Z);
          n(FLAG_N) := alu_flags(FLAG_N);   -- C keeps its previous value
        when FLAGOP_ZNC =>
          n := alu_flags;
        when FLAGOP_SETC =>
          n(FLAG_C) := '1';
        when others =>
          null;                              -- FLAGOP_NONE: no write
      end case;
    end if;

    for i in flags_t'range loop
      if clr_flag(i) = '1' then
        n(i) := '0';
      end if;
    end loop;

    ccr_next <= n;
  end process next_proc;

  reg_proc : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        ccr_r   <= (others => '0');
        saved_r <= (others => '0');
      else
        ccr_r <= ccr_next;
        if save_ccr = '1' then
          saved_r <= ccr_r;   -- flags before this cycle's EX1 write
        end if;
      end if;
    end if;
  end process reg_proc;

  ccr <= ccr_r;

end architecture rtl;
