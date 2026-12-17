# Team, work split and milestones

The split follows the pipeline: each member owns one area end to end (RTL + unit testbench), the pipeline register at the end of it, and helps integrate it. Swap units between you if one area turns out bigger, then update this file.

> **Grading reminder (spec):** members can get different grades, and a member who did not work can get zero. Your commits and PRs on GitHub are the record of who did what, so commit your own work from your own account.

## Members

| | Name | ID | GitHub |
|---|---|---|---|
| **A** | Moaz Amr | 91250759 | [Moaz-Amr-Mohammed](https://github.com/Moaz-Amr-Mohammed) |
| **B** | Mostafa Elshazly | 91250756 | [mostafaelshazly1](https://github.com/mostafaelshazly1) |
| **C** | Youssif Ahmed | 91250874 | [EngYoussifAhmedFouad](https://github.com/EngYoussifAhmedFouad) |
| **D** | Mahmoud Aboelelaa | 91250690 | [mahmoudaboelelaa9-lab](https://github.com/mahmoudaboelelaa9-lab) |

---

## A · Moaz Amr: Fetch, memory system, interrupts

| File | What |
|---|---|
| `rtl/memory/memory.vhd` | 4K × 32 M10K, one port, synchronous read |
| `rtl/memory/addr_sel.vhd` | MEM stage > vector read > fetch |
| `rtl/fetch/pc_unit.vhd` | PC register, 3-to-1 PC mux (`PCSRC_PC1/Q/REDIR`), +1 |
| `rtl/fetch/pc_control.vhd` | PC priority, 1-cycle reset VecRead/LoadPC, JumpAny, IF/ID Valid |
| `rtl/fetch/vector_addr.vhd` | reset 0, HW 1, INT 2+idx |
| `rtl/fetch/int_reset_halt.vhd` | INTR edge detector, INTR latch, HWIntInFlight, Halt FF |
| `rtl/fetch/bht.vhd` | **bonus**: 2-bit predictor, `DYN_PRED` generic |
| `rtl/pipeline_regs/if_id_reg.vhd` | IF/ID (14 bits) |

**Watch out for:** the **1-cycle reset** sequence (TA rule: reset may last only 1 cycle — `vec_read = 1` with `VEC_RESET` during `rst`, `VecLoad <= 1` on that edge, `LoadPC` next cycle), and that the interrupt is never injected in a blocked cycle. The memory **must** be 1-port synchronous M10K, or the design is not ranked. Do not reset `IF/ID.pc_field`.

## B · Mostafa Elshazly: Decode

| File | What |
|---|---|
| `rtl/decode/control_unit.vhd` | opcode → 20-bit control word (`flag_op`, `jcc_op`, `sp_op`, `ALU_INPORT`, `PUSH/STD`=`PASSB`, `'-'` on unused), SWAP-A / SWAP-B |
| `rtl/decode/register_file.vhd` | R0–R7 (all writable), 2 read ports, **1 write port**, write-then-read bypass |
| `rtl/decode/hazard_unit.vhd` | load-use, ImmWait, UseHold, SwapPhase, InstrSel, HoldEn, Bubble |
| `rtl/decode/instr_sel.vhd` | 14-bit IR Hold (`[31:18]`, un-reset) + InstrSel mux |
| `rtl/pipeline_regs/id_ex1_reg.vhd` | ID/EX1 (117 bits, 118 with Pred; `imm12` 12-bit, data un-reset) |

**Watch out for:** InstrSel must come from flip-flops only (no combinational loop), and there is no hazard check in the ImmWait or SWAP-B cycle. Write `docs/CONTROL_SIGNALS.md` into the control unit exactly (20-bit `ctrl_t`; `10110`/`10111` decode as a NOP, DESIGN_CHANGES #24). `ID/EX1.Data2` receives full 32-bit `q` when `alu_src = 1` (muxed in top).

## C · Youssif Ahmed: Execute 1 and Execute 2

| File | What |
|---|---|
| `rtl/execute/alu.vhd` | 10 ops (incl. `ALU_INPORT`), flags; **one adder (`PASSA/PASSB/NOT/INC/ADD/SUB`), one 33-bit logical left shifter (`bit 32 = SHL C`, `SHR = rev(SHL(rev))`), 4:1 final mux** |
| `rtl/execute/forwarding_unit.vhd` | newest-wins (R0 writable), `SwapB` skips EX1/EX2, `alu_src=1` forces `fwd_b = FWD_RF` |
| `rtl/execute/ccr_unit.vhd` | `flag_op` (2-bit), CCR, Saved CCR (`save_ccr = is_int_vec`) |
| `rtl/execute/branch_unit.vhd` | `jcc_op` (2-bit), `pc_or_base`, Mispredict, RedirTarget, ClrFlag, BHT update |
| `rtl/execute/sp_unit.vhd` | SP register (12-bit, reset 4095); its next value comes from the one EX2 adder in `addr_calc` (DESIGN_CHANGES #23) |
| `rtl/execute/addr_calc.vhd` | the **one** EX2 12-bit adder: `pc_or_base` + Offset (LDD/STD) or SP ± 1 (stack), operands and address muxed by `sp_op` (#23) |
| `rtl/pipeline_regs/ex1_ex2_reg.vhd` | EX1/EX2 (71 bits, 72 with Pred; no Data2; `pc_or_base`) |
| `rtl/pipeline_regs/ex2_mem_reg.vhd` | EX2/MEM (54 bits; no Data2/PC; 1-bit `int_idx`) |

**Watch out for:** a flushed instruction in EX1 must not write flags, `NOT`/`AND`/`SHR` keep previous Carry, `SHL`/`SHR` are logical shifts, and SUB/CMP carry is borrow (`a < b` unsigned). Do NOT reset pipeline data/address fields.

## D · Mahmoud Aboelelaa: MEM/WB, integration, tools

| File | What |
|---|---|
| `rtl/mem_wb/mem_stage.vhd` | memory request (`rst=1` suppresses `mem_op`/`mem_we` for 1-cycle reset), `store_data` pass-through (`StoreSel` is in EX2) |
| `rtl/mem_wb/wb_stage.vhd` | MtoR mux (`mtor` from `MEM/WB`), `int_idx_in`, OUT.PORT register |
| `rtl/pipeline_regs/mem_wb_reg.vhd` | MEM/WB (41 bits: `wb_ctrl` 4 + `mtor` 1 + `result` 32 + `rdst` 3 + `int_idx` 1) |
| `rtl/top/processor.vhd` | **integration lead**: wires all units, Decode `alu_src` mux, EX1 `pc_or_base` mux, EX2 `StoreSel` mux |
| `tb/system/processor_tb.vhd`, `sim/system/*` | system test, demo waveform |
| `assembler/assembler.py` | .asm → .mem + .mif |
| `programs/*.asm` | our own test programs |
| `quartus/` | project, Flow Summary screenshots |

**Watch out for:** the system test and the waveform are what the TA sees at the demo. Start the assembler first, because everyone needs it to test.

---

## Milestones

Fill in the dates. The Phase 2 demo is in **week 13**.

| # | Goal | Who | Done when | Date |
|---|---|---|---|---|
| M0 | Repo set up, everyone cloned, `do sim/compile.do` runs | all | every skeleton compiles | |
| M1 | Leaf units written + unit testbenches pass | each owner | all ✅ in README status table | |
| M1 | Assembler works on all `programs/*.asm` | D | `.mem` files load in ModelSim | |
| M2 | Integration step 1–2: Fetch + Decode | A, B, D | NOP/INC program shows the right PC and IF/ID | ✅ 2026-12-17 |
| M3 | Integration step 3–5: whole pipeline | all | `basic.asm`, `two_word.asm`, `forwarding.asm`, `io.asm`, `flags.asm`, `swap.asm` pass | ✅ 2026-12-17 |
| M4 | Memory, branches, hazards | all | `load_use.asm`, `structural.asm`, `stack.asm`, `branch.asm` pass | ✅ 2026-12-17 |
| M5 | Interrupts, CALL/RET/INT/RTI, HLT | A, D | `call_ret.asm`, `int.asm`, `hwint.asm`, `int_branch.asm`, `halt.asm`, `halt_wrong_path.asm` pass | ✅ 2026-12-17 |
| M6 | Quartus: static build, Flow Summary, no latches, M10K bits > 0 | D + all | screenshot in `docs/phase2/` | |
| M7 | Bonus: `DYN_PRED = true` passes **all** programs (try `dyn_loop.asm`) | A, C | both builds pass | ✅ 2026-12-17 (simulation) |
| M8 | Phase 2 report: design changes + hazards | all | `docs/phase2/` | |

## Integration order

Integrate one step at a time, and run a program after each step.

1. Memory + addr_sel + pc_unit + pc_control + IF/ID + instr_sel → PC counts, q shows the program.
2. + control_unit, register_file, hazard_unit, ID/EX1 → control words look right in the wave.
3. + forwarding, ALU, CCR, EX1/EX2.
4. + branch_unit, sp_unit, addr_calc, EX2/MEM.
5. + mem_stage, MEM/WB, wb_stage → registers get written: run `programs/basic.asm`.
6. + int_reset_halt and vector_addr fully, then `DYN_PRED = true` with the BHT.

Owner of each step: the person whose units are added, pairing with D.

## Reviews

PRs need no approval: anyone can merge their own. If you want a review, ask:

| PR from | Reviewed by |
|---|---|
| A | B (Decode reads what Fetch makes) |
| B | C (Execute reads what Decode makes) |
| C | D (MEM/WB reads what Execute makes) |
| D | A |
