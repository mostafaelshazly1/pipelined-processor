-------------------------------------------------------------------------------
-- File        : hazard_unit.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : Hazard detection unit with the ImmWait, UseHold and SwapPhase flip-flops:
--               load-use stall, 2-word sequence, SWAP second cycle, StopFetch, InstrSel, HoldEn, Bubble.
--               isel is driven strictly by FFs with priority HOLD > HWINT > NOP > Q (HWINT does not
--               require ifid_valid = 1). fetch_valid feeds ONLY the synchronous ImmWait FF (no comb loop).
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
  signal use_hold_r     : std_logic;
  signal imm_wait_r     : std_logic;
  signal swap_phase_r   : std_logic;

  signal isel_i         : sel2_t;
  signal check_haz      : std_logic;
  signal ex1_match      : std_logic;
  signal ex2_match      : std_logic;
  signal load_use_stall : std_logic;
  signal word1          : std_logic;
  signal swap_a         : std_logic;
  signal issuing        : std_logic;
begin

  -- Driven strictly by flip-flops (no combinational loop through Decode).
  -- Priority: HOLD > HWINT > NOP > Q. HWINT does not require ifid_valid = '1'.
  isel_i <= ISEL_HOLD  when use_hold_r = '1'   else
            ISEL_HWINT when ifid_int_inj = '1' else
            ISEL_NOP   when ifid_valid = '0'   else
            ISEL_Q;

  -- Load-use check (R0..R7 all writable; EX1/EX2 mem_read pre-filtered with reg_write in top).
  -- Skipped during the ImmWait (word-2) cycle and during SWAP-B.
  check_haz <= not ((id_ctrl.has_imm and imm_wait_r) or swap_phase_r);

  ex1_match <= '1' when (ex1_mem_read = '1') and
                        (((id_ctrl.uses_rs1 = '1') and (ex1_rdst = rs1)) or
                         ((id_ctrl.uses_rs2 = '1') and (ex1_rdst = rs2)))
               else '0';

  ex2_match <= '1' when (ex2_mem_read = '1') and
                        (((id_ctrl.uses_rs1 = '1') and (ex2_rdst = rs1)) or
                         ((id_ctrl.uses_rs2 = '1') and (ex2_rdst = rs2)))
               else '0';

  load_use_stall <= (ex1_match or ex2_match) and check_haz and (not flush);

  -- Word 1 of a 2-word instruction (bubble to EX1 while word 2 is fetched).
  word1 <= (not flush) and (not load_use_stall) and id_ctrl.has_imm and (not imm_wait_r);

  -- First half of SWAP: SWAP-A issues (bubble = 0), PC and IF/ID hold (stall = 1).
  swap_a <= (not flush) and (not load_use_stall) and id_ctrl.is_swap and (not swap_phase_r);

  -- Current Decode instruction is issuing (not flushed, not stalled on load-use, not word 1).
  issuing <= (not flush) and (not load_use_stall) and (not word1);

  -- Outputs (none depend combinationally on fetch_valid or mem_op -> zero comb loop with pc_control).
  stall       <= load_use_stall or swap_a;
  bubble      <= load_use_stall or word1;
  stop_fetch  <= (issuing and id_ctrl.stop_fetch) or stop_in_flight or load_pc;
  second_word <= word1;
  imm_wait    <= imm_wait_r;
  swap_phase  <= swap_phase_r;
  isel        <= isel_i;
  hold_en     <= (load_use_stall or word1 or swap_a) when isel_i = ISEL_Q else '0';

  -- State flip-flops: fetch_valid feeds ONLY the synchronous ImmWait FF.
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' or flush = '1' then
        use_hold_r   <= '0';
        imm_wait_r   <= '0';
        swap_phase_r <= '0';
      elsif load_use_stall = '1' then
        use_hold_r   <= '1';
        imm_wait_r   <= '0';
        swap_phase_r <= '0';
      elsif word1 = '1' then
        use_hold_r   <= '1';
        imm_wait_r   <= fetch_valid and (not mem_op);
        swap_phase_r <= '0';
      elsif swap_a = '1' then
        use_hold_r   <= '1';
        imm_wait_r   <= '0';
        swap_phase_r <= '1';
      else
        use_hold_r   <= '0';
        imm_wait_r   <= '0';
        swap_phase_r <= '0';
      end if;
    end if;
  end process;

end architecture rtl;
