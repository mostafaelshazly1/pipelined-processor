# Phase 2: updated design

The design we implement in VHDL. It is the Phase 1 design updated after the TA's comments. **Write the code from these files, not from `../phase1/`.**

| File | What |
|---|---|
| `Phase1_Report.docx` | **Phase 1 report, updated** after the TA's comments |
| `Schematic.drawio` | **Architectural datapath schematic (v11)** — post-Phase-1 baseline (open in [draw.io](https://app.diagrams.net); see `DESIGN_CHANGES.md` #12–#25 for subsequent RTL area optimizations) |
| `Schematic.drawio.svg` | **Architectural datapath schematic (v11)** as an SVG image (opens in any browser) |
| `Pipeline_simulator.html` | cycle-accurate simulator of the updated design: the reference model for our VHDL and for `programs/*.asm` |
| `Architecture_Project_F26.pdf` | the project spec |
| `DESIGN_CHANGES.md` | every change after Phase 1 (`#1–#25`, through the final 547-ALM build) |
| `TEST_PLAN.md` | official TA test plan (5 pre-demo + 4 live discussion cases) |


## TA comments and what we changed

| # | TA comment | What we changed |
|---|---|---|
| 1 | Details of SP | New report section 1.2 and more detail on the schematic. SP is 12 bits and resets to 4095. It is read and written only in EX2, so it is never flushed and has no hazard. SPOp is 00 keep (`Rs+Off`), 01 SP−1 (PUSH, CALL, INT, HW-INT; addr SP), 10 SP+1 (POP, RET, RTI; addr SP+1), and SPWrite = SPOp ≠ 00. One 12-bit adder computes SP ± 1 (which also drives the pop address) and, for LDD/STD, `Rs+Off`; since #23 it is shared with the address calculation. |
| 2 | Optimization of HLT | HLT is handled in Decode. The Halt flip-flop is set at once, PC freezes and NOPs are fed, while older instructions finish. HLT no longer travels to WB, so the IsHLT bit is removed from every pipeline register. A mispredict clears Halt in case the HLT was on the wrong path. |
| 3 | One register-file write port | The second write port is removed, together with everything that fed it: the Rsrcidx field, Data2 in MEM/WB, and RegWrite2. SWAP stays in Decode for two cycles (new SwapPhase flip-flop): SWAP-A = MOV Rdst ← Rsrc, then SWAP-B = MOV Rsrc ← old Rdst. A new Rdst mux picks the Rs1 field for SWAP-B. The old SWAP stall is gone. |
| 4 | Signal to the Forwarding Unit for SWAP | New control bit **SwapB** (EX1 field), drawn as its own wire into the Forwarding Unit. When SwapB = 1 the unit skips EX1/EX2, because that stage holds SWAP-A's new value and SWAP-B needs the old one. EX2/MEM and MEM/WB are still used. |

Other changes we made for Cyclone V ALM optimization and TA Q&A compliance (1-cycle reset, 20-bit control word, 14-bit IR Hold, removing EX1/EX2 & EX2/MEM Data2, folding AluSrc & IN.PORT, shared EX2 12-bit adder, deterministic NOP on unused opcodes, and zero-DSP / memory-only-M10K pure-LUT optimization to **547 ALMs, 653 registers, 85.13 MHz, 0 DSPs, 16 M10Ks**) are documented in [`DESIGN_CHANGES.md`](DESIGN_CHANGES.md) (`#12–#25`).

## Phase 2 deliverables (spec checklist)

- [x] VHDL for every component (`rtl/`)
- [x] One VHDL file that integrates everything (`rtl/top/processor.vhd`)
- [x] Simulation testbench that loads a program file and runs it (`tb/system/`, `sim/system/run_program.do`; regression: `sim/system/run_all.do`; TA suite: `sim/ta/run_all.do`)
- [x] Waveform with **main signals only**: CLK, Reset, Interrupt, PC, SP, Flags, R0–R7, IN.PORT, OUT.PORT (`sim/system/wave.do`, `sim/ta/wave.do`)
- [x] Assembler: `.asm` → `.mem` / `.mif` (`assembler/`)
- [x] Design changes after Phase 1 documented ([`DESIGN_CHANGES.md`](DESIGN_CHANGES.md), `#1–#25`)
- [x] Hazards handled and documented ([`../PIPELINE.md`](../PIPELINE.md), [`Pipeline_simulator.html`](Pipeline_simulator.html))
- [x] Quartus compilation verified on Cyclone V `5CSEMA5F31C6` (**547 ALMs, 653 registers, 85.13 MHz, 0 DSPs, 16 M10Ks**)
- [x] Flow Summary "Total block memory bits" is **non-zero** (`131,072` bits = 16 M10K blocks, 100% `u_memory`; `u_regfile` = 256 FFs / 0 RAM)
- [x] Both builds (`DYN_PRED = false` and `true`) pass the full regression (`sim/system/run_all.do`) and all 9 TA test cases (`sim/ta/run_all.do`, 18/18)
