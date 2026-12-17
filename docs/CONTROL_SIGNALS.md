# Control signals

Source: updated Phase 1 report (`docs/phase2/Phase1_Report.docx`), section 2, plus Phase 2 ALM/TA optimizations (`docs/phase2/DESIGN_CHANGES.md` #12–#19). The VHDL records are in `rtl/pkg/cpu_pkg.vhd` (`ctrl_t`, `id_ctrl_t`).

## Control word: 20 bits (`ctrl_t`)

The field order matches the records. Redundant fields were removed or merged to save ALMs and pipeline flip-flops:
- `addr_src` deleted → `addr_calc` uses `ex2.sp_op` directly (`SPOP_KEEP/DEC/INC`).
- `save_ccr` deleted → `ccr_unit.save_ccr` is wired directly from `EX1/EX2.wb_ctrl.is_int_vec`.
- `mtor` deleted from `ctrl_t` → `MEM/WB.mtor` is latched from `EX2/MEM.mem_ctrl.mem_read`.
- `in_sel` deleted → encoded as `ALU_INPORT` in `alu_op` (folds `IN.PORT` into the ALU 4:1 result mux).
- `flag_en` (3) + `setc` (1) → 2-bit `flag_op`.
- `is_jcc` (1) + `cond` (2) → 2-bit `jcc_op`.
- `store_sel` moved from `MEM` to `EX2` (the `StoreSel` mux runs in EX2, eliminating `EX2/MEM.Data2` and `EX2/MEM.PC_field`).

| Stage | Field | Bits | Meaning |
|---|---|---|---|
| **EX1** (8) | `alu_op` | 4 | `0000` Pass-A, `0001` Pass-B, `0010` NOT, `0011` INC, `0100` ADD, `0101` SUB, `0110` AND, `0111` SHL, `1000` SHR, `1001` IN.PORT |
| | `alu_src` | 1 | Decode muxes `q[31:0]` into `ID/EX1.Data2`; EX1 `forwarding_unit` forces `fwd_b = FWD_RF` |
| | `flag_op` | 2 | `00` NONE, `01` ZN (keep C), `10` ZNC, `11` SETC (`C ← 1`, keep ZN) |
| | `swap_b` | 1 | SWAP-B: no forwarding from EX1/EX2 |
| **EX2** (6) | `jcc_op` | 2 | `00` none, `01` JZ, `10` JN, `11` JC (`is_jcc = (jcc_op /= "00")`) |
| | `sp_op` | 2 | `00` keep (`Rs+Off`), `01` SP−1 (addr `SP`), `10` SP+1 (addr `SP+1`) |
| | `store_sel` | 1 | EX2 mux into `EX2/MEM.Result`: 0 `EX1/EX2.Result`, 1 zero-ext `pc_or_base` |
| | `restore_ccr` | 1 | RTI |
| **MEM** (2) | `mem_read` | 1 | Also feeds `MEM/WB.mtor` (1 bit) |
| | `mem_write` | 1 | Suppressed with `mem_op` when `rst = 1` (1-cycle reset compliance) |
| **WB** (4) | `reg_write` | 1 | Write Rdst (one write port) |
| | `out_en` | 1 | OUT.PORT ← Result |
| | `is_ret_load` | 1 | RET, RTI: PC ← q |
| | `is_int_vec` | 1 | INT, HW-INT: SaveCCR in EX2, VecRead in WB → PC ← vector |

Down the pipeline: ID/EX1 has 20, EX1/EX2 has 12, EX2/MEM has 6, MEM/WB has 5 (`wb_ctrl` 4 + `mtor` 1). With `DYN_PRED`, ID/EX1 and EX1/EX2 also carry `pred`.

## Decode-only signals (`id_ctrl_t`, never stored)

| Signal | Meaning |
|---|---|
| `has_imm` | 2-word instruction |
| `jump_id` | JMP/CALL jump in Decode |
| `is_jcc` | JZ/JN/JC (for JumpAny with DYN_PRED) |
| `stop_fetch` | HLT, RET, RTI, INT, HW-INT |
| `uses_rs1` | OUT, NOT, INC, MOV, SWAP, ADD, SUB, AND, CMP, IADD, SHL, SHR, LDD, STD |
| `uses_rs2` | PUSH, SWAP, ADD, SUB, AND, CMP, STD |
| `is_hlt` | HLT: sets the Halt flip-flop |
| `is_swap` | SWAP: stays 2 cycles in Decode |

## Signals per instruction

Anything not listed is 0 (`alu_op` defaults to `ALU_PASSA`, `flag_op` to `FLAGOP_NONE`, `jcc_op` to `JCC_NONE`, `sp_op` to `SPOP_KEEP`). Unused opcodes (`10110`, `10111`) decode as a NOP (`CTRL_NOP`, `ID_CTRL_NOP`) in `control_unit.vhd`, the same as the reference simulator (DESIGN_CHANGES #24).

| Instr | Signals |
|---|---|
| NOP | all 0 |
| HLT | `is_hlt`, `stop_fetch` (Decode only; the control word stays all zero; `stop_fetch` prevents fetching the next instruction on HLT's Decode cycle before the Halt FF latches) |
| SETC | `flag_op`=SETC |
| OUT | alu Pass-A, `out_en`, `uses_rs1` |
| IN | alu IN.PORT (`ALU_INPORT`), `reg_write` |
| PUSH | alu Pass-B, `sp_op`=SP−1, `mem_write`, `uses_rs2` |
| POP | `sp_op`=SP+1, `mem_read`, `reg_write` |
| NOT | alu NOT, `flag_op`=ZN, `reg_write`, `uses_rs1` |
| INC | alu INC, `flag_op`=ZNC, `reg_write`, `uses_rs1` |
| MOV | alu Pass-A, `reg_write`, `uses_rs1` |
| SWAP (A) | alu Pass-A, `reg_write`, `uses_rs1`, `uses_rs2`, `is_swap` → Rdst ← Rsrc |
| SWAP (B) | alu Pass-B (`alu_src`=0), `reg_write`, `uses_rs2`, `swap_b`; Rdst mux picks the Rs1 field → Rsrc ← old Rdst |
| ADD | alu ADD, `flag_op`=ZNC, `reg_write`, `uses_rs1`, `uses_rs2` |
| SUB | alu SUB, `flag_op`=ZNC, `reg_write`, `uses_rs1`, `uses_rs2` |
| AND | alu AND, `flag_op`=ZN, `reg_write`, `uses_rs1`, `uses_rs2` |
| CMP | alu SUB, `flag_op`=ZNC, `uses_rs1`, `uses_rs2` |
| IADD | alu ADD, `alu_src`, `flag_op`=ZNC, `reg_write`, `has_imm`, `uses_rs1` |
| SHL | alu SHL, `alu_src`, `flag_op`=ZNC, `reg_write`, `has_imm`, `uses_rs1` |
| SHR | alu SHR, `alu_src`, `flag_op`=ZN, `reg_write`, `has_imm`, `uses_rs1` |
| LDM | alu Pass-B, `alu_src`, `reg_write`, `has_imm` |
| LDD | `mem_read`, `reg_write`, `has_imm`, `uses_rs1` *(base `FwdA[11:0]` routed via `EX1/EX2.pc_or_base`)* |
| STD | alu Pass-B, `mem_write`, `has_imm`, `uses_rs1`, `uses_rs2` *(store data `FwdB` via `Result`; base `FwdA[11:0]` via `pc_or_base`)* |
| JZ / JN / JC | `jcc_op`=Z/N/C, `has_imm`, `id_ctrl.is_jcc` |
| JMP | `has_imm`, `jump_id` |
| CALL | `sp_op`=SP−1, `store_sel`, `mem_write`, `has_imm`, `jump_id` |
| INT | alu Pass-B, `alu_src`, `sp_op`=SP−1, `store_sel`, `mem_write`, `is_int_vec`, `has_imm`, `stop_fetch` |
| RET | `sp_op`=SP+1, `mem_read`, `is_ret_load`, `stop_fetch` |
| RTI | `sp_op`=SP+1, `restore_ccr`, `mem_read`, `is_ret_load`, `stop_fetch` |
| HW-INT | `sp_op`=SP−1, `store_sel`, `mem_write`, `is_int_vec`, `stop_fetch` |
