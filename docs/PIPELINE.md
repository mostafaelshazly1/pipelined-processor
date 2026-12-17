# Pipeline, hazards and interrupts

Source: updated Phase 1 report and schematic (`docs/phase2/`), plus Phase 2 ALM/TA updates (`docs/phase2/DESIGN_CHANGES.md` #12–#19). Open `docs/phase2/Pipeline_simulator.html` in a browser to step through any program cycle by cycle. **The simulator is the reference model for cycle-by-cycle behavior**: when your VHDL disagrees with it, one of them is wrong, so find out which.

## Stages

| Stage | Does | Units |
|---|---|---|
| IF | Reads memory at PC (q is the instruction next cycle), picks the next PC (3:1 mux), injects HW-INT | `pc_unit`, `pc_control`, `int_reset_halt`, `bht`, `addr_sel`, `memory` |
| ID | Decodes (14-bit header), reads registers, muxes `q[31:0]` into Data2 when `alu_src=1`, hazard checks, splits SWAP, sets Halt on HLT, JMP/CALL jump | `instr_sel`, `control_unit`, `register_file`, `hazard_unit` |
| EX1 | Forwarding (suppresses `fwd_b` when `alu_src=1`), single-adder/single-shifter ALU (with IN.PORT folded in), flags, `pc_or_base` mux (`FwdA[11:0]` for LDD/STD else `pc_field`) | `forwarding_unit`, `alu`, `ccr_unit` |
| EX2 | Resolves JZ/JN/JC, **one** 12-bit adder for both SP ± 1 and the memory address (operands and address muxed by `sp_op`, #23), save/restore flags (`save_ccr = is_int_vec`), `StoreSel` mux into `EX2/MEM.Result` | `branch_unit`, `sp_unit`, `addr_calc` |
| MEM | Memory read/write (has priority over fetch; suppressed during `rst = 1` for 1-cycle reset compliance) | `mem_stage`, `memory` |
| WB | Register write (from Result or q via `MEM/WB.mtor`), OUT.PORT, LoadPC, vector read (using `MEM/WB.int_idx`) | `wb_stage` |

## Pipeline registers (311 FFs total including 14-bit IR Hold)

Data/address/register-index fields are **not** reset or flushed (only control/valid/pred/mtor FFs are), so Cyclone V packs FFs cleanly into ALMs.

| Register | Bits | Fields |
|---|---|---|
| IF/ID | 14 | PC field 12 · Valid 1 · IntInj 1 (the instruction is the memory output q) |
| IR Hold (`instr_sel`) | 14 | Word-1 header `q[31:18]` (opcode 5 · Rdst 3 · Rs1 3 · Rs2 3) |
| ID/EX1 | 117 (118) | ctrl 20 · PC field 12 · Data1 32 · Data2 32 (RF Rs2 or 32-bit `q`) · Imm12 12 · Rdst, Rs1, Rs2 9 (+ Pred) |
| EX1/EX2 | 71 (72) | ctrl 12 · pc_or_base 12 · Result 32 (holds store data for PUSH/STD via `ALU_PASSB`) · Imm12 12 · Rdst 3 (+ Pred) |
| EX2/MEM | 54 | ctrl 6 · Result 32 (ALU result, store data, or zero-ext `pc_or_base` after EX2 `StoreSel`) · MemAddr 12 · Rdst 3 · int_idx 1 |
| MEM/WB | 41 | wb_ctrl 4 · mtor 1 (from `EX2/MEM.mem_read`) · Result 32 · Rdst 3 · int_idx 1 (load data is read from q in WB) |

PC field = PC + 1 (the address after word 2 for a 2-word instruction), or PC for an injected HW-INT.

## Data hazards

- **Forwarding** into EX1 from `EX1/EX2.Result`, `EX2/MEM.Result` and the WB data (after the MtoR mux). The newest one wins. A source is used only if `reg_write = 1` and its Rdst matches. **R0..R7 are all writable** (do not exclude R0). When `alu_src = 1`, `fwd_b` is forced to `FWD_RF` so the 32-bit immediate in `ID/EX1.Data2` is never overwritten.
- **Register file:** a write in WB is seen by a read in the same cycle (bypass). In Decode, `alu_src = 1` muxes `q[31:0]` into `ID/EX1.Data2` alongside the WB-bypass mux.
- **Load-use (LDD, POP):** the data exists only in WB. That costs 2 stalls at distance 1 and 1 stall at distance 2. The check only counts registers the instruction really reads (`uses_rs1/2`).
- **SWAP:** stays 2 cycles in Decode (SwapPhase) — hardware solution (TA requirement). SWAP-A = MOV Rdst ← Rsrc. SWAP-B = MOV Rsrc ← old Rdst, which reads Rdst on port 2, uses the Rdst mux to pick the Rs1 field, and sets `swap_b = 1` so forwarding skips EX1/EX2. SWAP-A checks both registers for load-use. No interrupt can be injected between the two halves.

## Structural hazards

- **One memory port (synchronous M10K, TA requirement):** a MEM-stage access takes the port, fetch waits 1 cycle (PC holds, IF/ID Valid ← 0).
- **2-word instructions (TA requirement for extendibility):** word 1 (`[31:18]`) waits in the 14-bit IR Hold while word 2 is fetched (1 bubble, ImmWait flip-flop).
- **One register write port:** SWAP takes two pipeline slots.
- **Stores into code (self-modifying code):** the design does not check for it, and nothing is replayed. A store writes memory in its MEM cycle. Words fetched **before** that cycle are already in the pipeline and run unchanged; only words fetched **after** it see the new value. In the measured sequence (`LDD`, then `STD` with its load-use stall, then k NOPs), the first 3 words after the STD's word 2 are already fetched. An overwritten header k+1 words later runs the **old** instruction for k = 0–2, and the new one for k ≥ 3. An overwritten word 2 (k+2 words later) uses the old value for k = 0–1 and the new one for k ≥ 2. Stalls change the spacing. The reference simulator and the RTL agree on all of these cases (`tools/simcheck`, cases `smc_*`). If the TA expects a write to be visible at once to instructions already fetched, a replay mechanism would be needed (open question for the TA).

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

PC priority: **Reset > LoadPC > Mispredict > JumpAny > hold > PC+1**. JumpAny = ImmWait · (JumpID + IsJcc · PredT): a jump only counts in the ImmWait cycle, when word 2 (the target) is on `q`. `control_unit` decodes `jump_id` / `is_jcc` from the raw opcode, so they are also 1 on word 1, when `q[11:0]` is the header (always 0). Both LoadPC and JumpAny select `PCSRC_Q` (`q[11:0]`).

## Interrupts, reset, halt

- **1-cycle Reset (TA requirement: cannot assume reset ≥ 2 cycles):** while `rst = 1`, `mem_stage` suppresses `mem_op` and `mem_we` (so a mid-run reset never writes RAM or blocks vector 0), `pc_control` drives `vec_read = 1` and sets `VecLoad <= 1`, `int_reset_halt` drives `VEC_RESET` (`addr = 0`), and `memory` latches `addr = 0` on that very clock edge. On the next cycle (`rst = 0`), `q = M[0]` and `VecLoad = 1` (`LoadPC`) puts `M[0]` into `PC`. Everything else clears (`SP = 4095`). Works for both 1-cycle and multi-cycle reset pulses.
- **INTR.IN (no nested interrupts required):** a rising-edge detector sets the INTR latch. The interrupt is injected at fetch as a HW-INT (IF/ID IntInj = 1, PC field = PC). Injection is blocked during JumpAny, Mispredict, LoadPC, a word-2 fetch, a Decode stall (including SWAP-A), StopFetch, or Halt.
- HW-INT acts like a push: in EX2 SP−1, save flags (`save_ccr = is_int_vec`), and `StoreSel` puts zero-extended `PC` into `EX2/MEM.Result`; in MEM store PC; in WB read M[1], then PC ← M[1].
- **IntClr** = EX1/EX2.IsIntVec · HWIntInFlight clears the latch as the HW-INT leaves EX2. HWIntInFlight is cleared on a flush, so a flushed HW-INT is injected again. A new edge in the same cycle wins.
- **HW-INT vs INT in WB:** both have `is_int_vec`. Delay IntClr by 2 flip-flops (EX2 → MEM → WB never stall) to know that the one in WB is the HW-INT.
- **INT n:** in EX1 `ALU_PASSB` puts `index` in `EX1/EX2.Result`; in EX2 `EX1/EX2.Result[0]` is latched into 1-bit `EX2/MEM.int_idx` (and `MEM/WB.int_idx`) while `StoreSel` pushes PC field; saves flags; then in WB reads `M[2 + int_idx]`.
- **RTI:** pops PC, restores flags.
- **HLT:** handled in Decode. The Halt flip-flop is set at once, PC freezes and NOPs are fed, and older instructions finish. Halt is cleared by reset, or by a mispredict if the HLT was on the wrong path.
