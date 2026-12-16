-------------------------------------------------------------------------------
-- File        : control_unit.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : Control unit: opcode -> 20-bit control word + Decode-only signals.
--               SWAP becomes SWAP-A (swap_phase = 0), then SWAP-B (swap_phase = 1).
--               HLT asserts both id_ctrl.is_hlt and id_ctrl.stop_fetch (ctrl stays all zero).
--               Unused opcodes ("10110", "10111") are assigned don't-cares ('-') for Cyclone V LUTs.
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

  constant CTRL_DC : ctrl_t := (
    ex1 => (alu_op => "----", alu_src => '-', flag_op => "--", swap_b => '-'),
    ex2 => (jcc_op => "--", sp_op => "--", store_sel => '-', restore_ccr => '-'),
    mem => (mem_read => '-', mem_write => '-'),
    wb  => (reg_write => '-', out_en => '-', is_ret_load => '-', is_int_vec => '-')
  );
  constant ID_CTRL_DC : id_ctrl_t := (others => '-');

begin

  process (opcode, swap_phase)
  begin
    -- Defaults for every output (prevents inferred latches)
    ctrl    <= CTRL_NOP;
    id_ctrl <= ID_CTRL_NOP;

    case opcode is
      when OP_NOP =>
        null;

      when OP_HLT =>
        -- stop_fetch blocks fetching the instruction after HLT on this cycle
        -- before the Halt FF latches on the rising edge (matches Pipeline_simulator.html).
        id_ctrl.is_hlt     <= '1';
        id_ctrl.stop_fetch <= '1';

      when OP_SETC =>
        ctrl.ex1.flag_op <= FLAGOP_SETC;

      when OP_OUT =>
        ctrl.ex1.alu_op  <= ALU_PASSA;
        ctrl.wb.out_en   <= '1';
        id_ctrl.uses_rs1 <= '1';

      when OP_IN =>
        ctrl.ex1.alu_op   <= ALU_INPORT;
        ctrl.wb.reg_write <= '1';

      when OP_PUSH =>
        ctrl.ex1.alu_op    <= ALU_PASSB;
        ctrl.ex2.sp_op     <= SPOP_DEC;
        ctrl.mem.mem_write <= '1';
        id_ctrl.uses_rs2   <= '1';

      when OP_POP =>
        ctrl.ex2.sp_op    <= SPOP_INC;
        ctrl.mem.mem_read <= '1';
        ctrl.wb.reg_write <= '1';

      when OP_HWINT =>
        ctrl.ex2.sp_op     <= SPOP_DEC;
        ctrl.ex2.store_sel <= '1';
        ctrl.mem.mem_write <= '1';
        ctrl.wb.is_int_vec <= '1';
        id_ctrl.stop_fetch <= '1';

      when OP_NOT =>
        ctrl.ex1.alu_op   <= ALU_NOT;
        ctrl.ex1.flag_op  <= FLAGOP_ZN;
        ctrl.wb.reg_write <= '1';
        id_ctrl.uses_rs1  <= '1';

      when OP_INC =>
        ctrl.ex1.alu_op   <= ALU_INC;
        ctrl.ex1.flag_op  <= FLAGOP_ZNC;
        ctrl.wb.reg_write <= '1';
        id_ctrl.uses_rs1  <= '1';

      when OP_MOV =>
        ctrl.ex1.alu_op   <= ALU_PASSA;
        ctrl.wb.reg_write <= '1';
        id_ctrl.uses_rs1  <= '1';

      when OP_SWAP =>
        if swap_phase = '0' then
          -- SWAP-A: MOV Rdst <- Rsrc (check both operands for load-use)
          ctrl.ex1.alu_op   <= ALU_PASSA;
          ctrl.wb.reg_write <= '1';
          id_ctrl.uses_rs1  <= '1';
          id_ctrl.uses_rs2  <= '1';
          id_ctrl.is_swap   <= '1';
        else
          -- SWAP-B: MOV Rsrc <- old Rdst (Rdst mux picks Rs1; SwapB skips EX1/EX2 fwd)
          ctrl.ex1.alu_op   <= ALU_PASSB;
          ctrl.ex1.alu_src  <= '0';
          ctrl.ex1.swap_b   <= '1';
          ctrl.wb.reg_write <= '1';
          id_ctrl.uses_rs2  <= '1';
        end if;

      when OP_ADD =>
        ctrl.ex1.alu_op   <= ALU_ADD;
        ctrl.ex1.flag_op  <= FLAGOP_ZNC;
        ctrl.wb.reg_write <= '1';
        id_ctrl.uses_rs1  <= '1';
        id_ctrl.uses_rs2  <= '1';

      when OP_SUB =>
        ctrl.ex1.alu_op   <= ALU_SUB;
        ctrl.ex1.flag_op  <= FLAGOP_ZNC;
        ctrl.wb.reg_write <= '1';
        id_ctrl.uses_rs1  <= '1';
        id_ctrl.uses_rs2  <= '1';

      when OP_AND =>
        ctrl.ex1.alu_op   <= ALU_AND;
        ctrl.ex1.flag_op  <= FLAGOP_ZN;
        ctrl.wb.reg_write <= '1';
        id_ctrl.uses_rs1  <= '1';
        id_ctrl.uses_rs2  <= '1';

      when OP_CMP =>
        ctrl.ex1.alu_op  <= ALU_SUB;
        ctrl.ex1.flag_op <= FLAGOP_ZNC;
        id_ctrl.uses_rs1 <= '1';
        id_ctrl.uses_rs2 <= '1';

      when OP_IADD =>
        ctrl.ex1.alu_op   <= ALU_ADD;
        ctrl.ex1.alu_src  <= '1';
        ctrl.ex1.flag_op  <= FLAGOP_ZNC;
        ctrl.wb.reg_write <= '1';
        id_ctrl.has_imm   <= '1';
        id_ctrl.uses_rs1  <= '1';

      when OP_SHL =>
        ctrl.ex1.alu_op   <= ALU_SHL;
        ctrl.ex1.alu_src  <= '1';
        ctrl.ex1.flag_op  <= FLAGOP_ZNC;
        ctrl.wb.reg_write <= '1';
        id_ctrl.has_imm   <= '1';
        id_ctrl.uses_rs1  <= '1';

      when OP_SHR =>
        ctrl.ex1.alu_op   <= ALU_SHR;
        ctrl.ex1.alu_src  <= '1';
        ctrl.ex1.flag_op  <= FLAGOP_ZN;
        ctrl.wb.reg_write <= '1';
        id_ctrl.has_imm   <= '1';
        id_ctrl.uses_rs1  <= '1';

      when OP_LDM =>
        ctrl.ex1.alu_op   <= ALU_PASSB;
        ctrl.ex1.alu_src  <= '1';
        ctrl.wb.reg_write <= '1';
        id_ctrl.has_imm   <= '1';

      when OP_LDD =>
        ctrl.mem.mem_read <= '1';
        ctrl.wb.reg_write <= '1';
        id_ctrl.has_imm   <= '1';
        id_ctrl.uses_rs1  <= '1';

      when OP_STD =>
        ctrl.ex1.alu_op    <= ALU_PASSB;
        ctrl.mem.mem_write <= '1';
        id_ctrl.has_imm    <= '1';
        id_ctrl.uses_rs1   <= '1';
        id_ctrl.uses_rs2   <= '1';

      when OP_JZ =>
        ctrl.ex2.jcc_op <= JCC_Z;
        id_ctrl.has_imm <= '1';
        id_ctrl.is_jcc  <= '1';

      when OP_JN =>
        ctrl.ex2.jcc_op <= JCC_N;
        id_ctrl.has_imm <= '1';
        id_ctrl.is_jcc  <= '1';

      when OP_JC =>
        ctrl.ex2.jcc_op <= JCC_C;
        id_ctrl.has_imm <= '1';
        id_ctrl.is_jcc  <= '1';

      when OP_JMP =>
        id_ctrl.has_imm <= '1';
        id_ctrl.jump_id <= '1';

      when OP_CALL =>
        ctrl.ex2.sp_op     <= SPOP_DEC;
        ctrl.ex2.store_sel <= '1';
        ctrl.mem.mem_write <= '1';
        id_ctrl.has_imm    <= '1';
        id_ctrl.jump_id    <= '1';

      when OP_INT =>
        ctrl.ex1.alu_op    <= ALU_PASSB;
        ctrl.ex1.alu_src   <= '1';
        ctrl.ex2.sp_op     <= SPOP_DEC;
        ctrl.ex2.store_sel <= '1';
        ctrl.mem.mem_write <= '1';
        ctrl.wb.is_int_vec <= '1';
        id_ctrl.has_imm    <= '1';
        id_ctrl.stop_fetch <= '1';

      when OP_RET =>
        ctrl.ex2.sp_op      <= SPOP_INC;
        ctrl.mem.mem_read   <= '1';
        ctrl.wb.is_ret_load <= '1';
        id_ctrl.stop_fetch  <= '1';

      when OP_RTI =>
        ctrl.ex2.sp_op       <= SPOP_INC;
        ctrl.ex2.restore_ccr <= '1';
        ctrl.mem.mem_read    <= '1';
        ctrl.wb.is_ret_load  <= '1';
        id_ctrl.stop_fetch   <= '1';

      when "10110" | "10111" =>
        -- Unused opcodes: don't-cares minimize Cyclone V LUTs.
        ctrl    <= CTRL_DC;
        id_ctrl <= ID_CTRL_DC;

      when others =>
        ctrl    <= CTRL_NOP;
        id_ctrl <= ID_CTRL_NOP;
    end case;
  end process;

end architecture rtl;
