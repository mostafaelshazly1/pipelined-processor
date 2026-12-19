-------------------------------------------------------------------------------
-- File        : control_unit_tb.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for control_unit. Self-checking: tests all 30 used opcodes,
--               the unused opcodes 10110/10111 (a NOP, DESIGN_CHANGES #24), SWAP-A / SWAP-B,
--               and HLT (is_hlt + stop_fetch).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity control_unit_tb is
end entity control_unit_tb;

architecture sim of control_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk, kill : std_logic := '0';
  signal issued : ctrl_t;
  signal opcode     : opcode_t := (others => '0');
  signal swap_phase : std_logic := '0';
  signal ctrl       : ctrl_t := CTRL_NOP;
  signal id_ctrl    : id_ctrl_t := ID_CTRL_NOP;
begin

  dut : entity work.control_unit
    port map (
      clk        => clk,
      kill       => kill,
      issued     => issued,
      opcode     => opcode,
      swap_phase => swap_phase,
      ctrl       => ctrl,
      id_ctrl    => id_ctrl
    );

  stim : process
    variable errors   : natural := 0;
    variable checks   : natural := 0;
    variable exp_ctrl : ctrl_t;
    variable exp_id   : id_ctrl_t;

    procedure check(ok : boolean; msg : string) is
    begin
      checks := checks + 1;
      if ok then
        report "PASS: " & msg severity note;
      else
        errors := errors + 1;
        report "FAIL: " & msg severity error;
      end if;
    end procedure;

    procedure run_case(
      op_in   : opcode_t;
      sp_in   : std_logic;
      c_exp   : ctrl_t;
      id_exp  : id_ctrl_t;
      label_s : string
    ) is
    begin
      opcode     <= op_in;
      swap_phase <= sp_in;
      wait for CLK_PERIOD;
      check(ctrl = c_exp, label_s & ": 20-bit ctrl matches spec");
      check(id_ctrl = id_exp, label_s & ": 8-bit id_ctrl matches spec");
    end procedure;
  begin
    -- 1. NOP (00000)
    exp_ctrl := CTRL_NOP;
    exp_id   := ID_CTRL_NOP;
    run_case(OP_NOP, '0', exp_ctrl, exp_id, "NOP");

    -- 2. HLT (00001): MUST set BOTH id_ctrl.is_hlt = '1' AND id_ctrl.stop_fetch = '1',
    --    while ctrl remains CTRL_NOP (all zero).
    exp_ctrl           := CTRL_NOP;
    exp_id             := ID_CTRL_NOP;
    exp_id.is_hlt      := '1';
    exp_id.stop_fetch  := '1';
    run_case(OP_HLT, '0', exp_ctrl, exp_id, "HLT");
    check(id_ctrl.is_hlt = '1' and id_ctrl.stop_fetch = '1',
          "HLT explicit: is_hlt = '1' and stop_fetch = '1'");
    check(ctrl = CTRL_NOP, "HLT explicit: ctrl stays all zero (CTRL_NOP)");

    -- 3. SETC (00010)
    exp_ctrl             := CTRL_NOP;
    exp_id               := ID_CTRL_NOP;
    exp_ctrl.ex1.flag_op := FLAGOP_SETC;
    run_case(OP_SETC, '0', exp_ctrl, exp_id, "SETC");

    -- 4. OUT (00011)
    exp_ctrl            := CTRL_NOP;
    exp_id              := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op := ALU_PASSA;
    exp_ctrl.wb.out_en  := '1';
    exp_id.uses_rs1     := '1';
    run_case(OP_OUT, '0', exp_ctrl, exp_id, "OUT");

    -- 5. IN (00100): uses ALU_INPORT (no separate in_sel bit)
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_INPORT;
    exp_ctrl.wb.reg_write := '1';
    run_case(OP_IN, '0', exp_ctrl, exp_id, "IN");

    -- 6. PUSH (00101): uses ALU_PASSB (routes store data via EX1/EX2.Result)
    exp_ctrl               := CTRL_NOP;
    exp_id                 := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op    := ALU_PASSB;
    exp_ctrl.ex2.sp_op     := SPOP_DEC;
    exp_ctrl.mem.mem_write := '1';
    exp_id.uses_rs2        := '1';
    run_case(OP_PUSH, '0', exp_ctrl, exp_id, "PUSH");

    -- 7. POP (00110)
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex2.sp_op    := SPOP_INC;
    exp_ctrl.mem.mem_read := '1';
    exp_ctrl.wb.reg_write := '1';
    run_case(OP_POP, '0', exp_ctrl, exp_id, "POP");

    -- 8. HW-INT (00111)
    exp_ctrl               := CTRL_NOP;
    exp_id                 := ID_CTRL_NOP;
    exp_ctrl.ex2.sp_op     := SPOP_DEC;
    exp_ctrl.ex2.store_sel := '1';
    exp_ctrl.mem.mem_write := '1';
    exp_ctrl.wb.is_int_vec := '1';
    exp_id.stop_fetch      := '1';
    run_case(OP_HWINT, '0', exp_ctrl, exp_id, "HW-INT");

    -- 9. NOT (01000): FLAGOP_ZN keeps previous Carry
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_NOT;
    exp_ctrl.ex1.flag_op  := FLAGOP_ZN;
    exp_ctrl.wb.reg_write := '1';
    exp_id.uses_rs1       := '1';
    run_case(OP_NOT, '0', exp_ctrl, exp_id, "NOT");

    -- 10. INC (01001)
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_INC;
    exp_ctrl.ex1.flag_op  := FLAGOP_ZNC;
    exp_ctrl.wb.reg_write := '1';
    exp_id.uses_rs1       := '1';
    run_case(OP_INC, '0', exp_ctrl, exp_id, "INC");

    -- 11. MOV (01010)
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_PASSA;
    exp_ctrl.wb.reg_write := '1';
    exp_id.uses_rs1       := '1';
    run_case(OP_MOV, '0', exp_ctrl, exp_id, "MOV");

    -- 12a. SWAP-A (01011, swap_phase = '0')
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_PASSA;
    exp_ctrl.wb.reg_write := '1';
    exp_id.uses_rs1       := '1';
    exp_id.uses_rs2       := '1';
    exp_id.is_swap        := '1';
    run_case(OP_SWAP, '0', exp_ctrl, exp_id, "SWAP-A (swap_phase=0)");

    -- 12b. SWAP-B (01011, swap_phase = '1')
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_PASSB;
    exp_ctrl.ex1.alu_src  := '0';
    exp_ctrl.ex1.swap_b   := '1';
    exp_ctrl.wb.reg_write := '1';
    exp_id.uses_rs2       := '1';
    run_case(OP_SWAP, '1', exp_ctrl, exp_id, "SWAP-B (swap_phase=1)");

    -- 13. ADD (01100)
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_ADD;
    exp_ctrl.ex1.flag_op  := FLAGOP_ZNC;
    exp_ctrl.wb.reg_write := '1';
    exp_id.uses_rs1       := '1';
    exp_id.uses_rs2       := '1';
    run_case(OP_ADD, '0', exp_ctrl, exp_id, "ADD");

    -- 14. SUB (01101)
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_SUB;
    exp_ctrl.ex1.flag_op  := FLAGOP_ZNC;
    exp_ctrl.wb.reg_write := '1';
    exp_id.uses_rs1       := '1';
    exp_id.uses_rs2       := '1';
    run_case(OP_SUB, '0', exp_ctrl, exp_id, "SUB");

    -- 15. AND (01110): FLAGOP_ZN keeps previous Carry
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_AND;
    exp_ctrl.ex1.flag_op  := FLAGOP_ZN;
    exp_ctrl.wb.reg_write := '1';
    exp_id.uses_rs1       := '1';
    exp_id.uses_rs2       := '1';
    run_case(OP_AND, '0', exp_ctrl, exp_id, "AND");

    -- 16. CMP (01111)
    exp_ctrl             := CTRL_NOP;
    exp_id               := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op  := ALU_SUB;
    exp_ctrl.ex1.flag_op := FLAGOP_ZNC;
    exp_id.uses_rs1      := '1';
    exp_id.uses_rs2      := '1';
    run_case(OP_CMP, '0', exp_ctrl, exp_id, "CMP");

    -- 17. IADD (10000)
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_ADD;
    exp_ctrl.ex1.alu_src  := '1';
    exp_ctrl.ex1.flag_op  := FLAGOP_ZNC;
    exp_ctrl.wb.reg_write := '1';
    exp_id.has_imm        := '1';
    exp_id.uses_rs1       := '1';
    run_case(OP_IADD, '0', exp_ctrl, exp_id, "IADD");

    -- 18. SHL (10001)
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_SHL;
    exp_ctrl.ex1.alu_src  := '1';
    exp_ctrl.ex1.flag_op  := FLAGOP_ZNC;
    exp_ctrl.wb.reg_write := '1';
    exp_id.has_imm        := '1';
    exp_id.uses_rs1       := '1';
    run_case(OP_SHL, '0', exp_ctrl, exp_id, "SHL");

    -- 19. SHR (10010): FLAGOP_ZN keeps previous Carry
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_SHR;
    exp_ctrl.ex1.alu_src  := '1';
    exp_ctrl.ex1.flag_op  := FLAGOP_ZN;
    exp_ctrl.wb.reg_write := '1';
    exp_id.has_imm        := '1';
    exp_id.uses_rs1       := '1';
    run_case(OP_SHR, '0', exp_ctrl, exp_id, "SHR");

    -- 20. LDM (10011)
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_PASSB;
    exp_ctrl.ex1.alu_src  := '1';
    exp_ctrl.wb.reg_write := '1';
    exp_id.has_imm        := '1';
    run_case(OP_LDM, '0', exp_ctrl, exp_id, "LDM");

    -- 21. LDD (10100)
    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.mem.mem_read := '1';
    exp_ctrl.wb.reg_write := '1';
    exp_id.has_imm        := '1';
    exp_id.uses_rs1       := '1';
    run_case(OP_LDD, '0', exp_ctrl, exp_id, "LDD");

    -- 22. STD (10101): uses ALU_PASSB (routes store data via EX1/EX2.Result)
    exp_ctrl               := CTRL_NOP;
    exp_id                 := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op    := ALU_PASSB;
    exp_ctrl.mem.mem_write := '1';
    exp_id.has_imm         := '1';
    exp_id.uses_rs1        := '1';
    exp_id.uses_rs2        := '1';
    run_case(OP_STD, '0', exp_ctrl, exp_id, "STD");

    -- Unused opcodes 10110 and 10111 decode as a NOP (#24), with either swap_phase
    run_case("10110", '0', CTRL_NOP, ID_CTRL_NOP, "unused 10110 = NOP");
    run_case("10111", '0', CTRL_NOP, ID_CTRL_NOP, "unused 10111 = NOP");
    run_case("10110", '1', CTRL_NOP, ID_CTRL_NOP, "unused 10110 = NOP (swap_phase 1)");

    -- 23. JZ (11000)
    exp_ctrl            := CTRL_NOP;
    exp_id              := ID_CTRL_NOP;
    exp_ctrl.ex2.jcc_op := JCC_Z;
    exp_id.has_imm      := '1';
    exp_id.is_jcc       := '1';
    run_case(OP_JZ, '0', exp_ctrl, exp_id, "JZ");

    -- 24. JN (11001)
    exp_ctrl            := CTRL_NOP;
    exp_id              := ID_CTRL_NOP;
    exp_ctrl.ex2.jcc_op := JCC_N;
    exp_id.has_imm      := '1';
    exp_id.is_jcc       := '1';
    run_case(OP_JN, '0', exp_ctrl, exp_id, "JN");

    -- 25. JC (11010)
    exp_ctrl            := CTRL_NOP;
    exp_id              := ID_CTRL_NOP;
    exp_ctrl.ex2.jcc_op := JCC_C;
    exp_id.has_imm      := '1';
    exp_id.is_jcc       := '1';
    run_case(OP_JC, '0', exp_ctrl, exp_id, "JC");

    -- 26. JMP (11011)
    exp_ctrl       := CTRL_NOP;
    exp_id         := ID_CTRL_NOP;
    exp_id.has_imm := '1';
    exp_id.jump_id := '1';
    run_case(OP_JMP, '0', exp_ctrl, exp_id, "JMP");

    -- 27. CALL (11100)
    exp_ctrl               := CTRL_NOP;
    exp_id                 := ID_CTRL_NOP;
    exp_ctrl.ex2.sp_op     := SPOP_DEC;
    exp_ctrl.ex2.store_sel := '1';
    exp_ctrl.mem.mem_write := '1';
    exp_id.has_imm         := '1';
    exp_id.jump_id         := '1';
    run_case(OP_CALL, '0', exp_ctrl, exp_id, "CALL");

    -- 28. INT (11101)
    exp_ctrl               := CTRL_NOP;
    exp_id                 := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op    := ALU_PASSB;
    exp_ctrl.ex1.alu_src   := '1';
    exp_ctrl.ex2.sp_op     := SPOP_DEC;
    exp_ctrl.ex2.store_sel := '1';
    exp_ctrl.mem.mem_write := '1';
    exp_ctrl.wb.is_int_vec := '1';
    exp_id.has_imm         := '1';
    exp_id.stop_fetch      := '1';
    run_case(OP_INT, '0', exp_ctrl, exp_id, "INT");

    -- 29. RET (11110)
    exp_ctrl                := CTRL_NOP;
    exp_id                  := ID_CTRL_NOP;
    exp_ctrl.ex2.sp_op      := SPOP_INC;
    exp_ctrl.mem.mem_read   := '1';
    exp_ctrl.wb.is_ret_load := '1';
    exp_id.stop_fetch       := '1';
    run_case(OP_RET, '0', exp_ctrl, exp_id, "RET");

    -- 30. RTI (11111)
    exp_ctrl                 := CTRL_NOP;
    exp_id                   := ID_CTRL_NOP;
    exp_ctrl.ex2.sp_op       := SPOP_INC;
    exp_ctrl.ex2.restore_ccr := '1';
    exp_ctrl.mem.mem_read    := '1';
    exp_ctrl.wb.is_ret_load  := '1';
    exp_id.stop_fetch        := '1';
    run_case(OP_RTI, '0', exp_ctrl, exp_id, "RTI");

    -- Defensive check: swap_phase = '1' does not affect non-SWAP instructions
    exp_ctrl          := CTRL_NOP;
    exp_id            := ID_CTRL_NOP;
    exp_id.is_hlt     := '1';
    exp_id.stop_fetch := '1';
    run_case(OP_HLT, '1', exp_ctrl, exp_id, "HLT with swap_phase=1");

    exp_ctrl              := CTRL_NOP;
    exp_id                := ID_CTRL_NOP;
    exp_ctrl.ex1.alu_op   := ALU_ADD;
    exp_ctrl.ex1.flag_op  := FLAGOP_ZNC;
    exp_ctrl.wb.reg_write := '1';
    exp_id.uses_rs1       := '1';
    exp_id.uses_rs2       := '1';
    run_case(OP_ADD, '1', exp_ctrl, exp_id, "ADD with swap_phase=1");

    for k in 0 to 63 loop
      opcode <= std_logic_vector(to_unsigned(k mod 32,5));
      if k > 31 then swap_phase <= '1'; else swap_phase <= '0'; end if;
      kill <= '0'; wait for 1 ns; clk <= '1'; wait for 1 ns;
      check(issued = ctrl,"control ROM entry" & integer'image(k));
      clk <= '0'; kill <= '1'; wait for 1 ns; clk <= '1'; wait for 1 ns;
      check(issued = CTRL_NOP,"kill ROM entry" & integer'image(k));
      clk <= '0';
    end loop;
    report "control_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    wait;
  end process;

end architecture sim;

