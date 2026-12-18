-------------------------------------------------------------------------------
-- File        : control_unit.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : Control unit: opcode -> 20-bit control word + Decode-only signals.
--               SWAP becomes SWAP-A (swap_phase = 0), then SWAP-B (swap_phase = 1).
--               HLT asserts both id_ctrl.is_hlt and id_ctrl.stop_fetch (ctrl stays all zero).
--               Unused opcodes ("10110", "10111") decode as a NOP (DESIGN_CHANGES #24), the same as the
--               reference simulator, so an issued or wrong-path reserved word is harmless and deterministic.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity control_unit is
  port (
    opcode     : in  opcode_t;  -- instr_hdr[31:27]
    swap_phase : in  std_logic; -- from hazard_unit: 1 = make SWAP-B
    ctrl       : out ctrl_t;    -- immediate Decode controls. The issued ROM feeds EX1.
    id_ctrl    : out id_ctrl_t;
    clk, kill  : in  std_logic;
    issued     : out ctrl_t
  );
end entity control_unit;

architecture rtl of control_unit is
  type decoded_t is record
    pipeline : ctrl_t;
    local_id : id_ctrl_t;
  end record;
  function decode(op_code : opcode_t; phase : std_logic) return decoded_t is
    variable pipe_ctrl : ctrl_t;
    variable local_ctrl : id_ctrl_t;
  begin
    -- Defaults for every output (prevents inferred latches)
    pipe_ctrl    := CTRL_NOP;
    local_ctrl := ID_CTRL_NOP;

    case op_code is
      when OP_NOP =>
        null;

      when OP_HLT =>
        -- stop_fetch blocks fetching the instruction after HLT on this cycle
        -- before the Halt FF latches on the rising edge (matches Pipeline_simulator.html).
        local_ctrl.is_hlt     := '1';
        local_ctrl.stop_fetch := '1';

      when OP_SETC =>
        pipe_ctrl.ex1.flag_op := FLAGOP_SETC;

      when OP_OUT =>
        pipe_ctrl.ex1.alu_op  := ALU_PASSA;
        pipe_ctrl.wb.out_en   := '1';
        local_ctrl.uses_rs1 := '1';

      when OP_IN =>
        pipe_ctrl.ex1.alu_op   := ALU_INPORT;
        pipe_ctrl.wb.reg_write := '1';

      when OP_PUSH =>
        pipe_ctrl.ex1.alu_op    := ALU_PASSB;
        pipe_ctrl.ex2.sp_op     := SPOP_DEC;
        pipe_ctrl.mem.mem_write := '1';
        local_ctrl.uses_rs2   := '1';

      when OP_POP =>
        pipe_ctrl.ex2.sp_op    := SPOP_INC;
        pipe_ctrl.mem.mem_read := '1';
        pipe_ctrl.wb.reg_write := '1';

      when OP_HWINT =>
        pipe_ctrl.ex2.sp_op     := SPOP_DEC;
        pipe_ctrl.ex2.store_sel := '1';
        pipe_ctrl.mem.mem_write := '1';
        pipe_ctrl.wb.is_int_vec := '1';
        local_ctrl.stop_fetch := '1';

      when OP_NOT =>
        pipe_ctrl.ex1.alu_op   := ALU_NOT;
        pipe_ctrl.ex1.flag_op  := FLAGOP_ZN;
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.uses_rs1  := '1';

      when OP_INC =>
        pipe_ctrl.ex1.alu_op   := ALU_INC;
        pipe_ctrl.ex1.flag_op  := FLAGOP_ZNC;
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.uses_rs1  := '1';

      when OP_MOV =>
        pipe_ctrl.ex1.alu_op   := ALU_PASSA;
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.uses_rs1  := '1';

      when OP_SWAP =>
        if phase = '0' then
          -- SWAP-A: MOV Rdst <- Rsrc (check both operands for load-use)
          pipe_ctrl.ex1.alu_op   := ALU_PASSA;
          pipe_ctrl.wb.reg_write := '1';
          local_ctrl.uses_rs1  := '1';
          local_ctrl.uses_rs2  := '1';
          local_ctrl.is_swap   := '1';
        else
          -- SWAP-B: MOV Rsrc <- old Rdst (Rdst mux picks Rs1; SwapB skips EX1/EX2 fwd)
          pipe_ctrl.ex1.alu_op   := ALU_PASSB;
          pipe_ctrl.ex1.alu_src  := '0';
          pipe_ctrl.ex1.swap_b   := '1';
          pipe_ctrl.wb.reg_write := '1';
          local_ctrl.uses_rs2  := '1';
        end if;

      when OP_ADD =>
        pipe_ctrl.ex1.alu_op   := ALU_ADD;
        pipe_ctrl.ex1.flag_op  := FLAGOP_ZNC;
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.uses_rs1  := '1';
        local_ctrl.uses_rs2  := '1';

      when OP_SUB =>
        pipe_ctrl.ex1.alu_op   := ALU_SUB;
        pipe_ctrl.ex1.flag_op  := FLAGOP_ZNC;
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.uses_rs1  := '1';
        local_ctrl.uses_rs2  := '1';

      when OP_AND =>
        pipe_ctrl.ex1.alu_op   := ALU_AND;
        pipe_ctrl.ex1.flag_op  := FLAGOP_ZN;
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.uses_rs1  := '1';
        local_ctrl.uses_rs2  := '1';

      when OP_CMP =>
        pipe_ctrl.ex1.alu_op  := ALU_SUB;
        pipe_ctrl.ex1.flag_op := FLAGOP_ZNC;
        local_ctrl.uses_rs1 := '1';
        local_ctrl.uses_rs2 := '1';

      when OP_IADD =>
        pipe_ctrl.ex1.alu_op   := ALU_ADD;
        pipe_ctrl.ex1.alu_src  := '1';
        pipe_ctrl.ex1.flag_op  := FLAGOP_ZNC;
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.has_imm   := '1';
        local_ctrl.uses_rs1  := '1';

      when OP_SHL =>
        pipe_ctrl.ex1.alu_op   := ALU_SHL;
        pipe_ctrl.ex1.alu_src  := '1';
        pipe_ctrl.ex1.flag_op  := FLAGOP_ZNC;
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.has_imm   := '1';
        local_ctrl.uses_rs1  := '1';

      when OP_SHR =>
        pipe_ctrl.ex1.alu_op   := ALU_SHR;
        pipe_ctrl.ex1.alu_src  := '1';
        pipe_ctrl.ex1.flag_op  := FLAGOP_ZN;
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.has_imm   := '1';
        local_ctrl.uses_rs1  := '1';

      when OP_LDM =>
        pipe_ctrl.ex1.alu_op   := ALU_PASSB;
        pipe_ctrl.ex1.alu_src  := '1';
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.has_imm   := '1';

      when OP_LDD =>
        pipe_ctrl.mem.mem_read := '1';
        pipe_ctrl.wb.reg_write := '1';
        local_ctrl.has_imm   := '1';
        local_ctrl.uses_rs1  := '1';

      when OP_STD =>
        pipe_ctrl.ex1.alu_op    := ALU_PASSB;
        pipe_ctrl.mem.mem_write := '1';
        local_ctrl.has_imm    := '1';
        local_ctrl.uses_rs1   := '1';
        local_ctrl.uses_rs2   := '1';

      when OP_JZ =>
        pipe_ctrl.ex2.jcc_op := JCC_Z;
        local_ctrl.has_imm := '1';
        local_ctrl.is_jcc  := '1';

      when OP_JN =>
        pipe_ctrl.ex2.jcc_op := JCC_N;
        local_ctrl.has_imm := '1';
        local_ctrl.is_jcc  := '1';

      when OP_JC =>
        pipe_ctrl.ex2.jcc_op := JCC_C;
        local_ctrl.has_imm := '1';
        local_ctrl.is_jcc  := '1';

      when OP_JMP =>
        local_ctrl.has_imm := '1';
        local_ctrl.jump_id := '1';

      when OP_CALL =>
        pipe_ctrl.ex2.sp_op     := SPOP_DEC;
        pipe_ctrl.ex2.store_sel := '1';
        pipe_ctrl.mem.mem_write := '1';
        local_ctrl.has_imm    := '1';
        local_ctrl.jump_id    := '1';

      when OP_INT =>
        pipe_ctrl.ex1.alu_op    := ALU_PASSB;
        pipe_ctrl.ex1.alu_src   := '1';
        pipe_ctrl.ex2.sp_op     := SPOP_DEC;
        pipe_ctrl.ex2.store_sel := '1';
        pipe_ctrl.mem.mem_write := '1';
        pipe_ctrl.wb.is_int_vec := '1';
        local_ctrl.has_imm    := '1';
        local_ctrl.stop_fetch := '1';

      when OP_RET =>
        pipe_ctrl.ex2.sp_op      := SPOP_INC;
        pipe_ctrl.mem.mem_read   := '1';
        pipe_ctrl.wb.is_ret_load := '1';
        local_ctrl.stop_fetch  := '1';

      when OP_RTI =>
        pipe_ctrl.ex2.sp_op       := SPOP_INC;
        pipe_ctrl.ex2.restore_ccr := '1';
        pipe_ctrl.mem.mem_read    := '1';
        pipe_ctrl.wb.is_ret_load  := '1';
        local_ctrl.stop_fetch   := '1';

      when others =>   -- includes the unused opcodes 10110 and 10111: a NOP (#24)
        pipe_ctrl    := CTRL_NOP;
        local_ctrl := ID_CTRL_NOP;
    end case;
    return (pipe_ctrl,local_ctrl);
  end;
  signal dec_c    : decoded_t;
  signal issued_r : ctrl_t;
begin
  dec_c   <= decode(opcode, swap_phase);
  ctrl    <= dec_c.pipeline;
  id_ctrl <= dec_c.local_id;

  -- Registered EX1 control word (synchronous clear on rst/flush/bubble -> packs into LUT ALMs)
  process (clk)
  begin
    if rising_edge(clk) then
      if kill = '1' then
        issued_r <= CTRL_NOP;
      else
        issued_r <= dec_c.pipeline;
      end if;
    end if;
  end process;

  issued <= issued_r;
end architecture rtl;

