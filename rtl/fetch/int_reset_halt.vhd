-------------------------------------------------------------------------------
-- File        : int_reset_halt.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Int / Reset / Halt control: INTR rising-edge detector, INTR latch,
--               HWIntInFlight, Halt FF, vector select. Matches
--               docs/phase2/Pipeline_simulator.html (intPending, halted, vector reads).
--   * IntrPulse = intr_in and not intr_prev: a pulse of any length gives one request.
--   * INTR latch: set by IntrPulse (ignored while halted, but accepted in the cycle a
--     flush clears a wrong-path Halt: a squashed HLT must have no effect), cleared by
--     IntClr = ex2_is_int_vec and HWIntInFlight (the HW-INT leaves EX2, where nothing can
--     flush it any more). If a new edge and IntClr come together, SET wins.
--   * HWIntInFlight: set when int_inj = 1; cleared by IntClr, by rst and by a flush (a
--     flushed HW-INT is injected again because the latch is still set).
--   * int_inj = latch and not HWIntInFlight and not inj_block and not halted.
--   * Halt FF: set by hlt_set (the top gates it with "HLT really issues"), cleared by rst
--     or a flush (that HLT was on the wrong path). Flush wins over hlt_set.
--   * vec_sel: VEC_RESET during rst; when wb_is_int_vec = 1, VEC_HW if the instruction in
--     WB is the HW-INT, else VEC_INT. EX2 -> MEM -> WB never stall, so "the HW-INT is in
--     WB" = IntClr delayed by 2 FFs.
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
    hlt_set        : in  std_logic;  -- IsHLT of the instruction issuing in Decode (gated in top)
    wb_is_int_vec  : in  std_logic;  -- INT/HW-INT in WB
    int_inj        : out std_logic;  -- inject HW-INT now (IF/ID.IntInj and PC field = PC)
    halted         : out std_logic;  -- Halt FF
    vec_sel        : out sel2_t      -- which vector the memory reads (to vector_addr)
  );
end entity int_reset_halt;

architecture rtl of int_reset_halt is
  signal intr_prev_r   : std_logic;  -- INTR.IN one cycle ago (edge detector)
  signal intr_latch_r  : std_logic;  -- an interrupt is pending
  signal hw_inflight_r : std_logic;  -- the HW-INT has been injected and is not yet past EX2
  signal halt_r        : std_logic;  -- Halt FF
  signal clr_d1_r      : std_logic;  -- IntClr delayed: HW-INT now in MEM
  signal clr_d2_r      : std_logic;  -- IntClr delayed: HW-INT now in WB
  signal intr_pulse    : std_logic;
  signal int_clr       : std_logic;
  signal int_inj_i     : std_logic;
begin

  intr_pulse <= intr_in and not intr_prev_r;
  int_clr    <= ex2_is_int_vec and hw_inflight_r;
  int_inj_i  <= intr_latch_r and not hw_inflight_r and not inj_block and not halt_r;

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        intr_prev_r   <= '0';
        intr_latch_r  <= '0';
        hw_inflight_r <= '0';
        halt_r        <= '0';
        clr_d1_r      <= '0';
        clr_d2_r      <= '0';
      else
        intr_prev_r <= intr_in;

        -- INTR latch: set wins over clear; INTR is ignored while halted, EXCEPT in the
        -- cycle a flush clears a wrong-path Halt (that HLT never really happened, so the
        -- edge must not be lost: it is injected once the flush is over).
        if intr_pulse = '1' and (halt_r = '0' or flush = '1') then
          intr_latch_r <= '1';
        elsif int_clr = '1' then
          intr_latch_r <= '0';
        end if;

        -- HWIntInFlight
        if flush = '1' or int_clr = '1' then
          hw_inflight_r <= '0';
        elsif int_inj_i = '1' then
          hw_inflight_r <= '1';
        end if;

        -- Halt FF: a mispredict clears it (wrong-path HLT) before a new HLT can set it
        if flush = '1' then
          halt_r <= '0';
        elsif hlt_set = '1' then
          halt_r <= '1';
        end if;

        clr_d1_r <= int_clr;
        clr_d2_r <= clr_d1_r;
      end if;
    end if;
  end process;

  vec_sel <= VEC_RESET when rst = '1'           else
             VEC_HW    when clr_d2_r = '1'      else
             VEC_INT   when wb_is_int_vec = '1' else
             VEC_RESET;

  int_inj <= int_inj_i;
  halted  <= halt_r;

end architecture rtl;
