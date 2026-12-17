-------------------------------------------------------------------------------
-- File        : pc_control.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : PC Control: picks the next PC with the priority
--                 Reset > LoadPC > Mispredict > JumpAny > hold > PC+1
--               and makes VecRead / LoadPC / JumpAny / IF/ID Valid.
--               Matches docs/phase2/Pipeline_simulator.html (step(): "Fetch").
--
--   1-CYCLE RESET (TA rule: reset may last only 1 cycle):
--     * while rst = 1: vec_read = 1 (mem_stage already forces mem_op = 0, int_reset_halt
--       selects VEC_RESET), so the memory registers address 0 on that very edge;
--     * VecLoad FF <= 1 on the reset edge; next cycle q = M[0] and load_pc = 1 (PCSRC_Q),
--       so PC <= M[0]. Works for any reset length (VecLoad stays 1 while rst = 1).
--   VECTOR READ (INT / HW-INT in WB): vec_read = 1 this cycle (memory reads the vector),
--     VecLoad <= 1, and LoadPC copies q into PC in the next cycle.
--   JumpAny only when the jump really issues, i.e. in the ImmWait cycle (word 2 on q):
--     jump_any = imm_wait and (jump_id or (is_jcc_id and pred_t)).
--     control_unit drives jump_id / is_jcc_id from the raw opcode, so they are also high
--     on word 1, when q[11:0] is the header (always 0): gating with imm_wait is required.
--     No stall can start in the ImmWait cycle, and Mispredict has priority, so imm_wait
--     alone is enough. (docs/PIPELINE.md wrote "JumpID + IsJcc . ImmWait . PredT".)
--   An injected HW-INT needs nothing here: PC+1 is harmless because the HW-INT's
--     StopFetch freezes PC from the next cycle and RTI returns to the pushed PC field.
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
    jump_id        : in  std_logic;  -- JMP/CALL in Decode (raw opcode decode)
    is_jcc_id      : in  std_logic;  -- JZ/JN/JC in Decode (raw opcode decode)
    imm_wait       : in  std_logic;  -- from hazard_unit: word 2 is on q, the instruction issues
    pred_t         : in  std_logic;  -- from bht (0 when DYN_PRED = false)
    stall          : in  std_logic;  -- from hazard_unit (load-use or SWAP-A hold)
    stop_fetch     : in  std_logic;  -- from hazard_unit (StopFetch now / in flight / LoadPC)
    mem_op         : in  std_logic;  -- memory busy with MEM stage (already 0 during rst)
    halted         : in  std_logic;  -- from int_reset_halt
    pc_src         : out sel2_t;     -- PCSRC_PC1 / PCSRC_Q / PCSRC_REDIR
    pc_write       : out std_logic;
    load_pc        : out std_logic;  -- PC <- q this cycle
    vec_read       : out std_logic;  -- memory reads a vector this cycle
    jump_any       : out std_logic;  -- ImmWait . (JumpID + IsJcc . PredT)
    fetch_valid    : out std_logic   -- the word fetched now is a real instruction (IF/ID Valid)
  );
end entity pc_control;

architecture rtl of pc_control is
  signal vec_load_r : std_logic;  -- VecRead delayed one cycle (1 out of reset)
  signal load_pc_i  : std_logic;
  signal vec_read_i : std_logic;
  signal jump_any_i : std_logic;
  signal hold_i     : std_logic;
begin

  vec_load_proc : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        vec_load_r <= '1';                 -- M[0] is read on the reset edge
      else
        vec_load_r <= wb_is_int_vec;       -- vector read this cycle -> LoadPC next cycle
      end if;
    end if;
  end process vec_load_proc;

  load_pc_i  <= wb_is_ret_load or vec_load_r;
  vec_read_i <= rst or wb_is_int_vec;
  jump_any_i <= imm_wait and (jump_id or (is_jcc_id and pred_t));

  -- no useful fetch this cycle: PC must not advance (unless redirected)
  hold_i <= stall or mem_op or stop_fetch or halted or vec_read_i;

  -- Priority: LoadPC > Mispredict > JumpAny > hold > PC+1 (reset is inside pc_unit)
  pc_src <= PCSRC_Q     when load_pc_i = '1'  else
            PCSRC_REDIR when mispredict = '1' else
            PCSRC_Q     when jump_any_i = '1' else
            PCSRC_PC1;

  pc_write <= load_pc_i or mispredict or jump_any_i or not hold_i;

  -- IF/ID Valid: the word read at PC now is the next instruction on the right path
  fetch_valid <= not (hold_i or load_pc_i or mispredict or jump_any_i);

  load_pc  <= load_pc_i;
  vec_read <= vec_read_i;
  jump_any <= jump_any_i;

end architecture rtl;
