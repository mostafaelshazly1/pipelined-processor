# 6-Stage Pipelined Von Neumann Processor (VHDL)

> **368-ALM build** | [TA demo and live edits](TA_DEMO.md) | Run `do sim/ta/run_all.do` in ModelSim from the project root. Open `quartus/processor.qpf` in Quartus Lite 16.1 for the static build.

CMPS 301 Computer Architecture, Fall 2026 · Cairo University · **Team 12**

A 32-bit RISC-like processor with a 6-stage pipeline (IF, ID, EX1, EX2, MEM, WB) and **one memory for both program and data** (4K × 32, M10K, synchronous read).

| Phase | What | Status |
|---|---|---|
| Phase 1 | Design, schematic, report | ✅ Submitted: [`docs/phase1/`](docs/phase1/) (with the TA's comments) |
| Phase 2 | Updated design, VHDL, testbenches, assembler, Quartus | 🚧 In progress: [`docs/phase2/`](docs/phase2/) |

> **New to the repo?** Read [`CONTRIBUTING.md`](CONTRIBUTING.md) (the rules), [`docs/TEAM.md`](docs/TEAM.md) (who does what), and [`docs/phase2/DESIGN_CHANGES.md`](docs/phase2/DESIGN_CHANGES.md) (**#12–#19**: latest ALM optimizations & TA compliance updates) first.

---

## Features

- **6 stages:** Fetch, Decode, Execute 1 (ALU), Execute 2 (branch resolution, LDD/STD address), Memory, Write-back.
- **Von Neumann memory:** one port shared by fetch, vector reads and the Memory stage. The Memory stage has priority (structural hazard → fetch waits 1 cycle).
- **2-word instructions:** the 16-bit Imm/Offset is in a second memory word. Word 1 waits in IR Hold while word 2 is fetched.
- **Forwarding** from EX1/EX2, EX2/MEM and WB into EX1. Load-use stalls are 2 cycles at distance 1, and 1 cycle at distance 2.
- **Static branch prediction** (not taken, resolved in EX2, penalty 3). JMP/CALL jump in Decode (penalty 1).
- **Bonus:** 2-bit dynamic predictor (16-entry BHT), switched by the generic `DYN_PRED`.
- **Register file with one write port.** SWAP runs as two MOVs (SWAP-A, SWAP-B). The `SwapB` signal blocks forwarding from EX1/EX2.
- **HLT handled in Decode:** the Halt flip-flop is set at once. A mispredict clears it if the HLT was on the wrong path.
- **Interrupts:** a non-maskable `INTR.IN` (rising edge) is injected at fetch as a HW-INT pseudo-instruction. `INT 0/1` and `RTI` are supported, and the flags are saved and restored.
- **Area-aware (Cyclone V ALMs) & TA-compliant:** 12-bit PC/SP, 1-port synchronous M10K, mandatory 2-word format with 14-bit IR Hold (`[31:18]`), 1-cycle reset support, 20-bit control word (no redundant `addr_src`/`save_ccr`/`mtor`/`in_sel`), no `Data2` in `EX1/EX2` or `EX2/MEM`, `AluSrc` folded into Decode (`Imm12` in `ID/EX1`), single-adder/single-33b-logical-shifter ALU with `IN.PORT` folded in, and un-reset pipeline data registers (311 total pipeline + IR Hold FFs, down from 423).

## Repository layout

```
.
├── README.md               you are here
├── CONTRIBUTING.md         rules: tools, VHDL style, git workflow, definition of done
├── docs/
│   ├── TEAM.md             work split, file ownership, milestones
│   ├── GITHUB_SETUP.md     how the repo was set up (branch protection, labels, board)
│   ├── ISA.md              instruction format and opcodes
│   ├── CONTROL_SIGNALS.md  control word bit map + signals per instruction
│   ├── PIPELINE.md         stages, pipeline registers, hazards, interrupts
│   ├── phase1/             as submitted in Phase 1 + the TA's comments
│   └── phase2/             current design: updated report, schematic, simulator, spec, design changes
├── rtl/                    synthesizable VHDL, one entity per file
│   ├── pkg/                cpu_pkg.vhd: shared types, opcodes, control records
│   ├── memory/             memory (M10K), address select
│   ├── fetch/              PC, PC control, vectors, interrupts/halt, BHT
│   ├── decode/             control unit, register file, hazard unit, IR Hold/InstrSel
│   ├── execute/            ALU, forwarding, CCR, branch unit, SP, address calc
│   ├── mem_wb/             MEM stage, WB stage
│   ├── pipeline_regs/      IF/ID, ID/EX1, EX1/EX2, EX2/MEM, MEM/WB
│   └── top/                processor.vhd (integration)
├── tb/
│   ├── unit/               one self-checking testbench per RTL unit (<name>_tb.vhd)
│   └── system/             processor_tb.vhd (runs a program)
├── sim/                    ModelSim scripts
│   ├── compile.do          compiles all RTL in order
│   ├── unit/<name>.do      runs one unit testbench
│   └── system/             run_program.do, run_all.do (regression), wave.do (demo waveform)
├── assembler/              Python assembler: .asm → .mem (ModelSim) + .mif (Quartus)
├── programs/               test programs (.asm) with expected results
└── quartus/                Quartus Prime Lite 16.1 project (5CSEMA5F31C6)
```

## Quick start

**1. Assemble a program**
```bash
python assembler/assembler.py programs/basic.asm      # → programs/build/basic.mem / .mif
```

**2. Simulate in ModelSim.** In the ModelSim transcript, `cd` to the repo root first.
```tcl
do sim/unit/alu.do                                                 # one unit test
do sim/system/run_program.do programs/build/basic.mem 300    # whole CPU, 300 cycles
do sim/system/run_all.do                                     # every program, both builds, self-checking
```

**3. Synthesize:** open `quartus/processor.qpf` in Quartus Prime Lite **16.1**, then *Processing → Start Compilation* and check *Flow Summary*. See [`quartus/README.md`](quartus/README.md).

## Unit status

Update this table in the same PR that finishes a unit. Mark ✅ when the RTL is written **and** its testbench passes.

| Unit | Owner | RTL | Testbench |
|---|---|---|---|
| cpu_pkg | all | ✅ | – |
| memory, addr_sel | A | ✅ | ✅ |
| pc_unit, pc_control, vector_addr | A | ✅ | ✅ |
| int_reset_halt, bht (bonus) | A | ✅ | ✅ |
| if_id_reg | A | ✅ | ✅ |
| control_unit, register_file | B | ✅ | ✅ |
| hazard_unit, instr_sel | B | ✅ | ✅ |
| id_ex1_reg | B | ✅ | ✅ |
| alu, forwarding_unit, ccr_unit | C | ✅ | ✅ |
| branch_unit, sp_unit, addr_calc | C | ✅ | ✅ |
| ex1_ex2_reg, ex2_mem_reg | C | ✅ | ✅ |
| mem_stage, wb_stage, mem_wb_reg | D | ✅ | ✅ |
| processor (top) | D + all | ✅ | ✅ |
| assembler | D | ✅ | ✅ |

## Team

| | Name | ID | GitHub | Area |
|---|---|---|---|---|
| A | Moaz Amr | 91250759 | [Moaz-Amr-Mohammed](https://github.com/Moaz-Amr-Mohammed) | Fetch, memory system, interrupts, BHT |
| B | Mostafa Elshazly | 91250756 | [mostafaelshazly1](https://github.com/mostafaelshazly1) | Decode: control unit, register file, hazard unit |
| C | Youssif Ahmed | 91250874 | [EngYoussifAhmedFouad](https://github.com/EngYoussifAhmedFouad) | Execute 1 & 2: ALU, forwarding, flags, branch, SP |
| D | Mahmoud Aboelelaa | 91250690 | [mahmoudaboelelaa9-lab](https://github.com/mahmoudaboelelaa9-lab) | MEM/WB, integration, assembler, system tests, Quartus |

Details are in [`docs/TEAM.md`](docs/TEAM.md).
