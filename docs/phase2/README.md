# Phase 2: updated design

The design we implement in VHDL. It is the Phase 1 design updated after the TA's comments. **Write the code from these files, not from `../phase1/`.**

| File | What |
|---|---|
| `Phase1_Report.docx` | **Phase 1 report, updated** after the TA's comments |
| `Schematic.drawio` | **Phase 1 schematic, updated** (open it in [draw.io](https://app.diagrams.net): *File → Open from → Device*) |
| `Schematic.drawio.svg` | **Phase 1 schematic, updated**, as an image (opens in any browser, no draw.io needed) |
| `Pipeline_simulator.html` | cycle-accurate simulator of the updated design: the reference model for our VHDL and for `programs/*.asm` |
| `Architecture_Project_F26.pdf` | the project spec |
| `DESIGN_CHANGES.md` | every change after Phase 1 (needed for the Phase 2 report) |


**Links**
- Simulator website: <!-- add the link here -->
- Schematic online: <!-- add the link here -->

## TA comments and what we changed

| # | TA comment | What we changed |
|---|---|---|
| 1 | Details of SP | New report section 1.2 and more detail on the schematic. SP is 12 bits and resets to 4095. It is read and written only in EX2, so it is never flushed and has no hazard. SPOp is 00 keep (`Rs+Off`), 01 SP−1 (PUSH, CALL, INT, HW-INT; addr SP), 10 SP+1 (POP, RET, RTI; addr SP+1), and SPWrite = SPOp ≠ 00. One 12-bit adder computes SP ± 1 (which also drives the pop address) and, for LDD/STD, `Rs+Off`; since #23 it is shared with the address calculation. |
| 2 | Optimization of HLT | HLT is handled in Decode. The Halt flip-flop is set at once, PC freezes and NOPs are fed, while older instructions finish. HLT no longer travels to WB, so the IsHLT bit is removed from every pipeline register. A mispredict clears Halt in case the HLT was on the wrong path. |
| 3 | One register-file write port | The second write port is removed, together with everything that fed it: the Rsrcidx field, Data2 in MEM/WB, and RegWrite2. SWAP stays in Decode for two cycles (new SwapPhase flip-flop): SWAP-A = MOV Rdst ← Rsrc, then SWAP-B = MOV Rsrc ← old Rdst. A new Rdst mux picks the Rs1 field for SWAP-B. The old SWAP stall is gone. |
| 4 | Signal to the Forwarding Unit for SWAP | New control bit **SwapB** (EX1 field), drawn as its own wire into the Forwarding Unit. When SwapB = 1 the unit skips EX1/EX2, because that stage holds SWAP-A's new value and SWAP-B needs the old one. EX2/MEM and MEM/WB are still used. |

Other changes we made for Cyclone V ALM optimization and TA Q&A compliance (1-cycle reset, 20-bit control word, 14-bit IR Hold, removing EX1/EX2 & EX2/MEM Data2, folding AluSrc & IN.PORT, ALU/SP area) are listed in [`DESIGN_CHANGES.md`](DESIGN_CHANGES.md) (#12–#19). **Reminder:** update `Schematic.drawio` / `Schematic.drawio.svg` and `Phase1_Report.docx` to match changes #12–#19 before Phase 2 submission.

## Phase 2 deliverables (spec checklist)

- [x] VHDL for every component (`rtl/`)
- [x] One VHDL file that integrates everything (`rtl/top/processor.vhd`)
- [x] Simulation testbench that loads a program file and runs it (`tb/system/`, `sim/system/run_program.do`; regression: `sim/system/run_all.do`)
- [x] Waveform with **main signals only**: CLK, Reset, Interrupt, PC, SP, Flags, R0–R7, IN.PORT, OUT.PORT (`sim/system/wave.do`)
- [x] Assembler: .asm → memory file (`assembler/`)
- [ ] Report: design changes after Phase 1 ([DESIGN_CHANGES.md](DESIGN_CHANGES.md))
- [ ] Report: hazards handled and how
- [ ] Quartus Flow Summary screenshot, **static build** (`DYN_PRED = false`), and the dynamic build if different. Save them here.
- [ ] Flow Summary "Total block memory bits" is **non-zero** (memory in M10K)
- [x] Both builds pass all test programs (`do sim/system/run_all.do`: 34/34)
