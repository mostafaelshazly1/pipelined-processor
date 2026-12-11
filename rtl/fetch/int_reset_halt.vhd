-------------------------------------------------------------------------------
-- File        : int_reset_halt.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Int / Reset / Halt control: INTR rising-edge detector, INTR latch, HWIntInFlight, Halt FF, vector select.
-- TODO        :
--   * IntrPulse = intr_in and not intr_prev (intr_prev is a D FF, reset 0).
--   * INTR latch: set by IntrPulse, cleared by IntClr = ex2_is_int_vec and HWIntInFlight. If both happen together, SET wins.
--   * HWIntInFlight: set when int_inj = 1, cleared on IntClr and on flush (so a flushed HW-INT is injected again).
--   * int_inj = latch and not HWIntInFlight and not inj_block and not halted.
--   * Halt FF: set by hlt_set, cleared by rst or flush (HLT on the wrong path). Ignore INTR while halted.
--   * vec_sel: VEC_RESET during reset; when wb_is_int_vec = 1, VEC_HW if this is the HW-INT, else VEC_INT.
--   * HW-INT vs INT in WB: delay IntClr by 2 FFs (EX2 -> MEM -> WB never stall), so hw_in_wb = IntClr delayed 2 cycles.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity int_reset_halt is
  port (
    clk            : in  std_logic;  -- system clock (rising edge)
    rst            : in  std_logic;  -- synchronous reset, active high
    intr_in        : in  std_logic;  -- INTR.IN pin
    inj_block      : in  std_logic;  -- OR of: JumpAny, Mispredict, LoadPC, 2nd-word fetch, ID stall, StopFetch
    ex2_is_int_vec : in  std_logic;  -- EX1/EX2.IsIntVec (instruction now in EX2)
    flush          : in  std_logic;  -- mispredict flush
    hlt_set        : in  std_logic;  -- IsHLT of the instruction issuing in Decode
    wb_is_int_vec  : in  std_logic;  -- INT/HW-INT in WB
    int_inj        : out std_logic;  -- inject HW-INT now (IF/ID.IntInj and PC field = PC)
    halted         : out std_logic;  -- Halt FF
    vec_sel        : out sel2_t  -- which vector the memory reads
  );
end entity int_reset_halt;

architecture rtl of int_reset_halt is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
