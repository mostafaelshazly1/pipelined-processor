# Control signals

Source: updated Phase 1 report (`docs/phase2/Phase1_Report.docx`), section 2. The VHDL records are in `rtl/pkg/cpu_pkg.vhd` (`ctrl_t`, `id_ctrl_t`).

## Control word: 28 bits (`ctrl_t`)

The field order matches the records.

| Stage | Field | Bits | Meaning |
|---|---|---|---|
| **EX1** (11) | `alu_op` | 4 | 0000 Pass-A, 0001 Pass-B, 0010 NOT, 0011 INC, 0100 ADD, 0101 SUB, 0110 AND, 0111 SHL, 1000 SHR |
| | `alu_src` | 1 | ALU B: 0 register, 1 Imm |
| | `in_sel` | 1 | Result: 0 ALU, 1 IN.PORT |
| | `flag_en` | 3 | write enable of Z, N, C |
| | `setc` | 1 | C ← 1 |
| | `swap_b` | 1 | SWAP-B: no forwarding from EX1/EX2 |
| **EX2** (9) | `is_jcc` | 1 | conditional branch |
| | `cond` | 2 | 00 Z, 01 N, 10 C |
| | `sp_op` | 2 | 00 keep, 01 SP+1, 10 SP−1 |
| | `addr_src` | 2 | 00 Rs+Offset, 01 SP, 10 SP+1 |
| | `save_ccr` | 1 | INT, HW-INT |
| | `restore_ccr` | 1 | RTI |
| **MEM** (3) | `mem_read` | 1 | |
| | `mem_write` | 1 | |
| | `store_sel` | 1 | write data: 0 Data2, 1 PC field |
| **WB** (5) | `reg_write` | 1 | write Rdst (one write port) |
| | `mtor` | 1 | 0 Result, 1 memory q |
| | `out_en` | 1 | OUT.PORT ← Result |
| | `is_ret_load` | 1 | RET, RTI: PC ← q |
| | `is_int_vec` | 1 | INT, HW-INT: vector read, then PC ← vector |

Down the pipeline: ID/EX1 has 28, EX1/EX2 has 17, EX2/MEM has 8, MEM/WB has 5. With `DYN_PRED`, ID/EX1 and EX1/EX2 also carry `pred`.

## Decode-only signals (`id_ctrl_t`, never stored)

| Signal | Meaning |
|---|---|
| `has_imm` | 2-word instruction |
| `jump_id` | JMP/CALL jump in Decode |
| `is_jcc` | JZ/JN/JC (for JumpAny with DYN_PRED) |
| `stop_fetch` | RET, RTI, INT, HW-INT |
| `uses_rs1` | OUT, NOT, INC, MOV, SWAP, ADD, SUB, AND, CMP, IADD, SHL, SHR, LDD, STD |
| `uses_rs2` | PUSH, SWAP, ADD, SUB, AND, CMP, STD |
| `is_hlt` | HLT: sets the Halt flip-flop |
| `is_swap` | SWAP: stays 2 cycles in Decode |

## Signals per instruction

Anything not listed is 0. `alu_op` defaults to Pass-A.

| Instr | Signals |
|---|---|
| NOP | all 0 |
| HLT | `is_hlt` (Decode only; the control word stays all zero) |
| SETC | `setc` |
| OUT | alu Pass-A, `out_en`, `uses_rs1` |
| IN | `in_sel`, `reg_write` |
| PUSH | `sp_op`=SP−1, `addr_src`=SP, `mem_write`, `uses_rs2` |
| POP | `sp_op`=SP+1, `addr_src`=SP+1, `mem_read`, `reg_write`, `mtor` |
| NOT | alu NOT, `flag_en`=ZN, `reg_write`, `uses_rs1` |
| INC | alu INC, `flag_en`=ZNC, `reg_write`, `uses_rs1` |
| MOV | alu Pass-A, `reg_write`, `uses_rs1` |
| SWAP (A) | alu Pass-A, `reg_write`, `uses_rs1`, `uses_rs2`, `is_swap` → Rdst ← Rsrc |
| SWAP (B) | alu Pass-B (`alu_src`=0), `reg_write`, `uses_rs2`, `swap_b`; Rdst mux picks the Rs1 field → Rsrc ← old Rdst |
| ADD | alu ADD, `flag_en`=ZNC, `reg_write`, `uses_rs1`, `uses_rs2` |
| SUB | alu SUB, `flag_en`=ZNC, `reg_write`, `uses_rs1`, `uses_rs2` |
| AND | alu AND, `flag_en`=ZN, `reg_write`, `uses_rs1`, `uses_rs2` |
| CMP | alu SUB, `flag_en`=ZNC, `uses_rs1`, `uses_rs2` |
| IADD | alu ADD, `alu_src`, `flag_en`=ZNC, `reg_write`, `has_imm`, `uses_rs1` |
| SHL | alu SHL, `alu_src`, `flag_en`=ZNC, `reg_write`, `has_imm`, `uses_rs1` |
| SHR | alu SHR, `alu_src`, `flag_en`=ZN, `reg_write`, `has_imm`, `uses_rs1` |
| LDM | alu Pass-B, `alu_src`, `reg_write`, `has_imm` |
| LDD | alu Pass-A, `addr_src`=Rs+Off, `mem_read`, `reg_write`, `mtor`, `has_imm`, `uses_rs1` |
| STD | alu Pass-A, `addr_src`=Rs+Off, `mem_write`, `has_imm`, `uses_rs1`, `uses_rs2` |
| JZ / JN / JC | `is_jcc`, `cond`=00/01/10, `has_imm` (and `id_ctrl.is_jcc`) |
| JMP | `has_imm`, `jump_id` |
| CALL | `sp_op`=SP−1, `addr_src`=SP, `mem_write`, `store_sel`, `has_imm`, `jump_id` |
| INT | alu Pass-B, `alu_src`, `sp_op`=SP−1, `addr_src`=SP, `save_ccr`, `mem_write`, `store_sel`, `is_int_vec`, `has_imm`, `stop_fetch` |
| RET | `sp_op`=SP+1, `addr_src`=SP+1, `mem_read`, `is_ret_load`, `stop_fetch` |
| RTI | `sp_op`=SP+1, `addr_src`=SP+1, `restore_ccr`, `mem_read`, `is_ret_load`, `stop_fetch` |
| HW-INT | `sp_op`=SP−1, `addr_src`=SP, `save_ccr`, `mem_write`, `store_sel`, `is_int_vec`, `stop_fetch` |
