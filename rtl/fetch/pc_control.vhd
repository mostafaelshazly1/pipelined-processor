-------------------------------------------------------------------------------
-- File        : pc_control.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : PC Control: picks the next PC with the priority Reset > LoadPC > Mispredict > JumpAny > hold > PC+1, and makes VecRead / LoadPC.
-- TODO        :
--   * Keep a VecLoad flip-flop: it is 1 out of reset (M[0] was read) and 1 the cycle after VecRead, and it makes LoadPC.
--   * load_pc = wb_is_ret_load or VecLoad.
--   * jump_any = jump_id or (is_jcc_id and imm_wait and pred_t).
--   * fetch_valid = 0 when: any redirect (LoadPC, mispredict, jump_any), stall, stop_fetch, mem_op, vec_read, halted.
--   * Make sure reset keeps VecRead high with vector address 0 (see docs/PIPELINE.md, Reset).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity pc_control is
  port (
    clk            : in  std_logic;  -- system clock (rising edge)
    rst            : in  std_logic;  -- synchronous reset, active high
    wb_is_ret_load : in  std_logic;  -- RET/RTI in WB: PC <- q this cycle
    wb_is_int_vec  : in  std_logic;  -- INT/HW-INT in WB: VecRead now, LoadPC next cycle
    mispredict     : in  std_logic;  -- from branch_unit (EX2)
    jump_id        : in  std_logic;  -- JMP/CALL issuing in Decode
    is_jcc_id      : in  std_logic;  -- JZ/JN/JC issuing in Decode
    imm_wait       : in  std_logic;  -- from hazard_unit
    pred_t         : in  std_logic;  -- from bht (0 when DYN_PRED = false)
    stall          : in  std_logic;  -- from hazard_unit (load-use or SWAP-A hold)
    stop_fetch     : in  std_logic;  -- from hazard_unit
    mem_op         : in  std_logic;  -- memory busy with MEM stage
    halted         : in  std_logic;  -- from int_reset_halt
    pc_src         : out sel2_t;
    pc_write       : out std_logic;
    load_pc        : out std_logic;  -- PC <- q this cycle
    vec_read       : out std_logic;  -- memory reads a vector this cycle
    jump_any       : out std_logic;  -- JumpID + IsJcc . ImmWait . PredT
    fetch_valid    : out std_logic  -- the word fetched now is a real instruction (IF/ID Valid)
  );
end entity pc_control;

architecture rtl of pc_control is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
