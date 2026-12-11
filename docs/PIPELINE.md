# Pipeline, hazards and interrupts

Source: the updated Phase 1 report and schematic (`docs/phase2/`). Open `docs/phase2/Pipeline_simulator.html` in a browser to step through any program cycle by cycle. **The simulator is the reference model**: when your VHDL disagrees with it, one of them is wrong, so find out which.

## Stages

| Stage | Does | Units |
|---|---|---|
| IF | Reads memory at PC (q is the instruction next cycle), picks the next PC, injects HW-INT | `pc_unit`, `pc_control`, `int_reset_halt`, `bht`, `addr_sel`, `memory` |
| ID | Decodes, reads registers, hazard checks, splits SWAP, sets Halt on HLT, JMP/CALL jump | `instr_sel`, `control_unit`, `register_file`, `hazard_unit` |
| EX1 | Forwarding, ALU, IN.PORT, flags | `forwarding_unit`, `alu`, `ccr_unit` |
| EX2 | Resolves JZ/JN/JC, SP ± 1, memory address, save/restore flags | `branch_unit`, `sp_unit`, `addr_calc` |
| MEM | Memory read/write (has priority over fetch) | `mem_stage`, `memory` |
| WB | Register write (from Result or q), OUT.PORT, LoadPC, vector read | `wb_stage` |

## Pipeline registers

| Register | Bits | Fields |
|---|---|---|
| IF/ID | 14 | PC field 12 · Valid 1 · IntInj 1 (the instruction is the memory output q) |
| ID/EX1 | 130 (131) | ctrl 28 · PC field 12 · Data1 32 · Data2 32 · Imm 17 · Rdst, Rs1, Rs2 9 (+ Pred) |
| EX1/EX2 | 108 (109) | ctrl 17 · PC field 12 · Result 32 · Data2 32 · Imm[11:0] 12 · Rdst 3 (+ Pred) |
| EX2/MEM | 99 | ctrl 8 · PC field 12 · Result 32 · Data2 32 · MemAddr 12 · Rdst 3 |
| MEM/WB | 40 | ctrl 5 · Result 32 · Rdst 3 (load data is read from q in WB) |

PC field = PC + 1 (the address after word 2 for a 2-word instruction), or PC for an injected HW-INT.

## Data hazards

- **Forwarding** into EX1 from EX1/EX2.Result, EX2/MEM.Result and the WB data (after the MtoR mux). The newest one wins. A source is used only if `reg_write = 1` and its Rdst matches.
- **Register file:** a write in WB is seen by a read in the same cycle (bypass).
- **Load-use (LDD, POP):** the data exists only in WB. That costs 2 stalls at distance 1 and 1 stall at distance 2. The check only counts registers the instruction really reads (`uses_rs1/2`).
- **SWAP:** stays 2 cycles in Decode (SwapPhase). SWAP-A = MOV Rdst ← Rsrc. SWAP-B = MOV Rsrc ← old Rdst, which reads Rdst on port 2, uses the Rdst mux to pick the Rs1 field, and sets `swap_b = 1` so forwarding skips EX1/EX2. SWAP-A checks both registers for load-use. No interrupt can be injected between the two halves.

## Structural hazards

- **One memory port:** a MEM-stage access takes the port, fetch waits 1 cycle (PC holds, IF/ID Valid ← 0).
- **2-word instructions:** word 1 waits in IR Hold while word 2 is fetched (1 bubble, ImmWait flip-flop).
- **One register write port:** SWAP takes two pipeline slots.

## Control hazards

| Case | Penalty |
|---|---|
| JZ/JN/JC not taken (static) | 0 |
| JZ/JN/JC taken (static) → mispredict, flush IF/ID, ID/EX1, EX1/EX2 | 3 |
| JMP/CALL (jump in Decode when word 2 arrives) | 1 |
| RET / RTI (fetch stopped until PC ← q in WB) | 5 |
| INT (fetch stopped, vector read in WB, LoadPC next cycle) | 6 |
| With DYN_PRED: correct not taken 0, correct taken 1, mispredict 3 | |

A flushed instruction must not write flags. Mispredict clears ImmWait, UseHold and SwapPhase.

PC priority: **Reset > LoadPC > Mispredict > JumpAny > hold > PC+1**. JumpAny = JumpID + IsJcc · ImmWait · PredT.

## Interrupts, reset, halt

- **Reset:** everything cleared, SP = 4095. The memory reads M[0] (vector read), and the next cycle LoadPC puts it in PC.
- **INTR.IN:** a rising-edge detector sets the INTR latch. The interrupt is injected at fetch as a HW-INT (IF/ID IntInj = 1, PC field = PC). Injection is blocked during JumpAny, Mispredict, LoadPC, a word-2 fetch, a Decode stall (including SWAP-A), StopFetch, or Halt.
- HW-INT acts like a push: in EX2 SP−1 and save flags, in MEM store PC, in WB read M[1], then PC ← M[1].
- **IntClr** = EX1/EX2.IsIntVec · HWIntInFlight clears the latch as the HW-INT leaves EX2. HWIntInFlight is cleared on a flush, so a flushed HW-INT is injected again. A new edge in the same cycle wins.
- **HW-INT vs INT in WB:** both have `is_int_vec`. Delay IntClr by 2 flip-flops (EX2 → MEM → WB never stall) to know that the one in WB is the HW-INT.
- **INT n:** pushes PC field, saves flags, then in WB reads M[2 + n] (index = Result[0]).
- **RTI:** pops PC, restores flags.
- **HLT:** handled in Decode. The Halt flip-flop is set at once, PC freezes and NOPs are fed, and older instructions finish. Halt is cleared by reset, or by a mispredict if the HLT was on the wrong path.
