-------------------------------------------------------------------------------
-- File        : control_unit.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Control unit: opcode -> 20-bit control word + Decode-only signals. SWAP becomes SWAP-A, then SWAP-B when swap_phase = 1.
-- TODO        :
--   * Follow docs/CONTROL_SIGNALS.md exactly (one row per instruction).
--   * Default: ctrl <= CTRL_NOP; id_ctrl <= ID_CTRL_NOP; then set fields in a case on opcode (no latches).
--   * Unused opcodes ("10110", "10111"): assign don't-cares ('-') or leave as others => don't-care to shrink Cyclone V LUTs.
--   * IN: alu_op = ALU_INPORT, reg_write = 1 (no separate in_sel bit).
--   * PUSH and STD: alu_op = ALU_PASSB (routes store data FwdB through EX1/EX2.Result; no EX1/EX2.Data2).
--   * SWAP, swap_phase = 0: SWAP-A = AluOp PASSA, RegWrite, UsesRs1, UsesRs2, IsSwap.
--   * SWAP, swap_phase = 1: SWAP-B = AluOp PASSB, AluSrc 0, RegWrite, UsesRs2, SwapB.
--   * HLT: only id_ctrl.is_hlt = 1 (ctrl stays all zero).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity control_unit is
  port (
    opcode     : in  opcode_t;  -- instr_hdr[31:27]
    swap_phase : in  std_logic; -- from hazard_unit: 1 = make SWAP-B
    ctrl       : out ctrl_t;    -- 20-bit control word to the bubble mux -> ID/EX1
    id_ctrl    : out id_ctrl_t  -- Decode-only signals
  );
end entity control_unit;

architecture rtl of control_unit is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
