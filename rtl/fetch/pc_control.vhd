-------------------------------------------------------------------------------
-- File        : pc_control.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : PC Control: picks the next PC with the priority Reset > LoadPC > Mispredict > JumpAny > hold > PC+1, and makes VecRead / LoadPC.
-- TODO        :
--   * 1-CYCLE RESET COMPLIANCE (TA rule: reset may last only 1 cycle):
--     - While rst = '1', drive vec_read = '1' (and mem_stage suppresses mem_op/mem_we so M[0] is read on that edge).
--     - On rising_edge(clk) when rst = '1', set VecLoad <= '1'.
--     - Next cycle (rst = '0'), q = M[0] and VecLoad = '1' drives load_pc = '1' (PCSRC_Q, pc_write = '1'), loading PC <= M[0].
--   * Keep a VecLoad flip-flop: 1 out of reset (M[0] was read) and 1 the cycle after VecRead, and it makes LoadPC.
--   * load_pc = wb_is_ret_load or VecLoad.
--   * jump_any = jump_id or (is_jcc_id and imm_wait and pred_t).
--   * pc_src uses PCSRC_Q for both LoadPC and JumpAny, PCSRC_REDIR for mispredict, PCSRC_PC1 otherwise.
--   * fetch_valid = 0 when: any redirect (LoadPC, mispredict, jump_any), stall, stop_fetch, mem_op, vec_read, halted.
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
    mem_op         : in  std_logic;  -- memory busy with MEM stage (already 0 during rst)
    halted         : in  std_logic;  -- from int_reset_halt
    pc_src         : out sel2_t;     -- PCSRC_PC1 / PCSRC_Q / PCSRC_REDIR
    pc_write       : out std_logic;
    load_pc        : out std_logic;  -- PC <- q this cycle
    vec_read       : out std_logic;  -- memory reads a vector this cycle
    jump_any       : out std_logic;  -- JumpID + IsJcc . ImmWait . PredT
    fetch_valid    : out std_logic   -- the word fetched now is a real instruction (IF/ID Valid)
  );
end entity pc_control;

architecture rtl of pc_control is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
