-------------------------------------------------------------------------------
-- File        : hazard_unit.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Hazard detection unit with the ImmWait, UseHold and SwapPhase flip-flops: load-use stall, 2-word sequence, SWAP second cycle, StopFetch, InstrSel, HoldEn, Bubble.
-- TODO        :
--   * Load-use: stall if (ex1_mem_read and ex1_rdst matches a register really read) or the same for EX2. Use uses_rs1 / uses_rs2.
--   * No hazard check in the ImmWait cycle or in the SWAP-B cycle.
--   * HasImm and not ImmWait: bubble, hold_en, ImmWait <= fetch_valid.
--   * IsSwap and not SwapPhase: issue SWAP-A, stall (PC and IF/ID hold), SwapPhase <= 1, UseHold <= 1. Next cycle: SWAP-B, SwapPhase <= 0.
--   * isel is driven ONLY by flip-flops (UseHold, IF/ID.IntInj, IF/ID.Valid): priority HOLD > HWINT > NOP > Q. This avoids a combinational loop.
--   * hold_en only while isel = ISEL_Q.
--   * flush clears ImmWait, UseHold and SwapPhase.
--   * stop_fetch = id_ctrl.stop_fetch (issuing) or stop_in_flight or load_pc.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity hazard_unit is
  port (
    clk            : in  std_logic;  -- system clock (rising edge)
    rst            : in  std_logic;  -- synchronous reset, active high
    id_ctrl        : in  id_ctrl_t;  -- from control_unit
    rs1            : in  reg_t;
    rs2            : in  reg_t;
    ifid_valid     : in  std_logic;
    ifid_int_inj   : in  std_logic;
    ex1_rdst       : in  reg_t;  -- ID/EX1.Rdst
    ex1_mem_read   : in  std_logic;  -- ID/EX1 MemRead
    ex2_rdst       : in  reg_t;  -- EX1/EX2.Rdst
    ex2_mem_read   : in  std_logic;  -- EX1/EX2 MemRead
    mem_op         : in  std_logic;  -- memory busy (MEM stage)
    stop_in_flight : in  std_logic;  -- a RET/RTI/INT/HW-INT is in EX1..WB
    load_pc        : in  std_logic;  -- from pc_control
    fetch_valid    : in  std_logic;  -- word 2 really fetched this cycle
    flush          : in  std_logic;  -- mispredict
    stall          : out std_logic;  -- PCWrite = 0, IF/ID hold (load-use or SWAP-A)
    bubble         : out std_logic;  -- zero the control word
    stop_fetch     : out std_logic;
    second_word    : out std_logic;  -- word 1 of a 2-word instruction is in Decode
    imm_wait       : out std_logic;  -- ImmWait FF
    swap_phase     : out std_logic;  -- SwapPhase FF
    isel           : out sel2_t;  -- InstrSel
    hold_en        : out std_logic  -- IR Hold write enable
  );
end entity hazard_unit;

architecture rtl of hazard_unit is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
