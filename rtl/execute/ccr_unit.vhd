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
  signal wr_zn    : std_logic;
  signal wr_c     : std_logic;
  signal c_val    : std_logic;
  signal ccr_next : flags_t;
  attribute keep : boolean;
  attribute keep of wr_zn : signal is true;
  attribute keep of wr_c  : signal is true;
  attribute keep of c_val : signal is true;
begin

  -- Pre-factored enables so each flag's next-state packs into a single 6-LUT:
  --   FLAGOP_NONE="00" -> wr_zn=0, wr_c=0
  --   FLAGOP_ZN  ="01" -> wr_zn=1, wr_c=0
  --   FLAGOP_ZNC ="10" -> wr_zn=1, wr_c=1, c_val=alu_flags(C)
  --   FLAGOP_SETC="11" -> wr_zn=0, wr_c=1, c_val='1'
  wr_zn <= (not flush) and (flag_op(1) xor flag_op(0));
  wr_c  <= (not flush) and flag_op(1);
  c_val <= '1' when flag_op(0) = '1' else alu_flags(FLAG_C);

  -- Write priority: clr_flag > EX1 flag write > restore_ccr > hold
  ccr_next(FLAG_Z) <= '0'               when clr_flag(FLAG_Z) = '1' else
                      alu_flags(FLAG_Z) when wr_zn = '1'            else
                      saved_r(FLAG_Z)   when restore_ccr = '1'      else
                      ccr_r(FLAG_Z);

  ccr_next(FLAG_N) <= '0'               when clr_flag(FLAG_N) = '1' else
                      alu_flags(FLAG_N) when wr_zn = '1'            else
                      saved_r(FLAG_N)   when restore_ccr = '1'      else
                      ccr_r(FLAG_N);

  ccr_next(FLAG_C) <= '0'               when clr_flag(FLAG_C) = '1' else
                      c_val             when wr_c = '1'             else
                      saved_r(FLAG_C)   when restore_ccr = '1'      else
                      ccr_r(FLAG_C);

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
