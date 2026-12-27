# 6-Stage Pipelined Von Neumann Processor (VHDL · Cyclone V)

> **547 ALMs · 653 registers · 85.13 MHz · 0 DSPs · 16 M10Ks (131,072 bits)** | [Interactive Pipeline Simulator](docs/phase2/Pipeline_simulator.html) | [TA Demo & Test Suite](TA_DEMO.md) | [Design Changes (#1–#25)](docs/phase2/DESIGN_CHANGES.md)

CMPS 301 Computer Architecture · Cairo University · **Team 12**

A synthesizable 32-bit RISC-like processor written in VHDL with a **6-stage pipeline** (`IF`, `ID`, `EX1`, `EX2`, `MEM`, `WB`) and a **single unified Von Neumann memory** (`4K × 32`, 1-port synchronous M10K) shared by instructions, interrupt vectors, and data.

| Phase | Deliverables | Status |
|---|---|---|
| Phase 1 | Architecture design, schematic, report | ✅ Completed — [`docs/phase1/`](docs/phase1/) |
| Phase 2 | Final RTL, testbenches, assembler, interactive simulator, TA suite, Quartus synthesis | ✅ Completed — [`docs/phase2/`](docs/phase2/) |

---

## FPGA Synthesis Results (Cyclone V `5CSEMA5F31C6`)

Compiled with Quartus Prime Lite (default settings, static build `DYN_PRED = false`, top entity `processor`):

| Metric | Value | Notes |
|---|---|---|
| **Logic utilization (ALMs)** | **547 / 32,070 (2%)** | Pure-LUT datapath & control |
| **Total registers** | **653** | Includes 256 resettable FFs for `u_regfile` in Decode |
| **Block memory bits / M10Ks** | **131,072 bits · 16 / 397 (4%)** | **100% exclusively `u_memory`** (4K × 32 main RAM; 0 auxiliary ROMs/MLABs) |
| **DSP blocks** | **0 / 87 (0%)** | Zero DSP usage |
| **Slow-corner Fmax (85 °C)** | **85.13 MHz** | Informational (unconstrained default pins) |

> The optional dynamic branch prediction build (`DYN_PRED = true`) adds a 16-entry 2-bit BHT while keeping **0 DSPs** and **16 M10Ks**.

---

## Architecture Highlights

- **6-stage pipeline:** Fetch (`IF`), Decode (`ID`), Execute 1 (`EX1`, ALU & forwarding), Execute 2 (`EX2`, branch resolution, shared 12-bit SP/address adder), Memory (`MEM`), Write-back (`WB`).
- **Unified Von Neumann memory:** single synchronous M10K port shared by instruction fetch, interrupt vector reads, and `MEM` stage (`MEM` has priority; structural hazard holds fetch for 1 cycle).
- **2-word instructions:** 16/32-bit immediates and offsets live in word 2; word 1's active 14-bit header (`q[31:18]`) waits in `IR Hold` while word 2 is fetched.
- **Full forwarding & hazard control:** newest-wins forwarding from `EX1/EX2`, `EX2/MEM`, and `MEM/WB` into `EX1`. Load-use stalls are 2 cycles at distance 1 and 1 cycle at distance 2.
- **Static & dynamic branch prediction:** default static not-taken (`DYN_PRED = false`, resolved in `EX2`, 3-cycle penalty), plus a **2-bit 16-entry BHT** bonus (`DYN_PRED = true`). `JMP`/`CALL` redirect in Decode (`JumpAny = ImmWait · (JumpID + IsJcc · PredT)`, 1-cycle penalty).
- **Single write-port register file in Decode:** `R0–R7` (all writable) stored in 256 resettable flip-flops with falling-edge WB writes (`NEG_EDGE_WR = true`) so WB writes are visible to Decode reads with zero bypass muxes. `SWAP` executes as two MOVs (`SWAP-A`, `SWAP-B`) with `SwapB` blocking forwarding from `EX1/EX2`.
- **HLT handled in Decode:** sets the `Halt` flip-flop immediately and freezes fetch while older instructions drain; cleared automatically if the `HLT` was on a mispredicted branch path.
- **Interrupts & 1-cycle reset:** rising-edge-triggered non-maskable `INTR.IN` injected at fetch as a `HW-INT` pseudo-instruction, plus software `INT 0/1` and `RTI` with saved/restored CCR flags. Full 1-cycle reset compliance.
- **Area-optimized pure-LUT RTL ([DESIGN_CHANGES #1–#25](docs/phase2/DESIGN_CHANGES.md)):** 12-bit PC/SP, 20-bit control word, 14-bit `IR Hold`, `AluSrc` folded into Decode, `AND` folded into the 32-bit adder, `PASSB`/`NOT` folded into the 5-stage bidirectional barrel shifter, `IN.PORT` and `StoreSel` folded into the EX1 ALU result mux, one shared 12-bit EX2 adder for `SP ± 1` and `Rs + Offset`, deterministic NOP decoding for unused opcodes, and un-reset pipeline data registers.
- **Interactive cycle-accurate simulator:** open [`docs/phase2/Pipeline_simulator.html`](docs/phase2/Pipeline_simulator.html) in any browser to step through scenarios, inspect live forwarding/hazards/BHT state, or assemble custom programs.

---

## Repository Layout

```text
.
├── README.md                 project overview and synthesis results
├── TA_DEMO.md                ModelSim & Quartus demo guide for all 9 TA test cases
├── CONTRIBUTING.md           coding style, tools, and workflow guidelines
├── docs/
│   ├── ISA.md                instruction formats and opcodes
│   ├── CONTROL_SIGNALS.md    20-bit control word bit map and per-instruction table
│   ├── PIPELINE.md           stages, pipeline registers, hazards, interrupts
│   ├── TEAM.md               module ownership and milestones
│   ├── phase1/               Phase 1 submission (report, schematic, initial simulator)
│   └── phase2/               final design: DESIGN_CHANGES.md, Pipeline_simulator.html,
│                             TEST_PLAN.md, Schematic.drawio(.svg), report
├── rtl/                      synthesizable VHDL (one entity per file)
│   ├── pkg/                  cpu_pkg.vhd: shared types, opcodes, control records
│   ├── memory/               memory.vhd (M10K), addr_sel.vhd
│   ├── fetch/                pc_unit, pc_control, vector_addr, int_reset_halt, bht
│   ├── decode/               control_unit, register_file, hazard_unit, instr_sel
│   ├── execute/              alu, forwarding_unit, ccr_unit, branch_unit, sp_unit, addr_calc
│   ├── mem_wb/               mem_stage, wb_stage
│   ├── pipeline_regs/        if_id_reg, id_ex1_reg, ex1_ex2_reg, ex2_mem_reg, mem_wb_reg
│   └── top/                  processor.vhd (top-level integration)
├── tb/
│   ├── unit/                 self-checking unit testbenches (<unit>_tb.vhd)
│   └── system/               processor_tb.vhd (full-CPU program runner)
├── TestCases/                all 9 TA test cases (5 pre-demo + 4 live discussion cases)
├── sim/
│   ├── compile.do            compiles all RTL in dependency order
│   ├── unit/<unit>.do        runs individual unit testbenches
│   ├── system/               run_program.do, run_all.do (team regression), wave.do
│   └── ta/                   TA suite scripts (run_all.do + per-case .do scripts)
├── assembler/                Python assembler (.asm → .mem for ModelSim + .mif for Quartus)
├── programs/                 team regression test programs (.asm)
├── tools/simcheck/           cycle-by-cycle RTL vs. reference simulator verification
└── quartus/                  Quartus Prime Lite project (Cyclone V 5CSEMA5F31C6)
```

---

## Quick Start

### 1. Interactive Browser Simulator
Open [`docs/phase2/Pipeline_simulator.html`](docs/phase2/Pipeline_simulator.html) directly in any browser — no server or build step required.

### 2. Assemble a Program
```bash
python assembler/assembler.py programs/basic.asm                  # → programs/build/basic.mem / .mif
python assembler/assembler.py --ta-hex TestCases/Memory.asm -o TestCases/build
```

### 3. Simulate in ModelSim
In the ModelSim transcript, `cd` to the repository root first:
```tcl
do sim/ta/run_all.do                                              # all 9 TA test cases, static + dynamic (18/18)
do sim/system/run_all.do                                          # full team regression suite, both builds
do sim/unit/alu.do                                                # single unit testbench
do sim/system/run_program.do programs/build/basic.mem 300         # single program, 300 cycles
```

### 4. Synthesize in Quartus
Open `quartus/processor.qpf` in Quartus Prime Lite (**16.1 / 20.1**), run *Processing → Start Compilation*, and inspect *Flow Summary* and *Fitter → Resource Utilization by Entity*. See [`quartus/README.md`](quartus/README.md) and [`TA_DEMO.md`](TA_DEMO.md).

---

## Verification & Unit Status

| Unit | Owner | RTL | Testbench |
|---|---|---|---|
| `cpu_pkg` | All | ✅ | – |
| `memory`, `addr_sel` | A | ✅ | ✅ |
| `pc_unit`, `pc_control`, `vector_addr` | A | ✅ | ✅ |
| `int_reset_halt`, `bht` (bonus) | A | ✅ | ✅ |
| `if_id_reg` | A | ✅ | ✅ |
| `control_unit`, `register_file` | B | ✅ | ✅ |
| `hazard_unit`, `instr_sel` | B | ✅ | ✅ |
| `id_ex1_reg` | B | ✅ | ✅ |
| `alu`, `forwarding_unit`, `ccr_unit` | C | ✅ | ✅ |
| `branch_unit`, `sp_unit`, `addr_calc` | C | ✅ | ✅ |
| `ex1_ex2_reg`, `ex2_mem_reg` | C | ✅ | ✅ |
| `mem_stage`, `wb_stage`, `mem_wb_reg` | D | ✅ | ✅ |
| `processor` (top) | D + All | ✅ | ✅ |
| `assembler` | D | ✅ | ✅ |

---

## Team

| | Name | GitHub | Ownership |
|---|---|---|---|
| A | Moaz Amr | [Moaz-Amr-Mohammed](https://github.com/Moaz-Amr-Mohammed) | Fetch, memory system, interrupts, BHT |
| B | Mostafa Elshazly | [mostafaelshazly1](https://github.com/mostafaelshazly1) | Decode: control unit, register file, hazard unit |
| C | Youssif Ahmed | [EngYoussifAhmedFouad](https://github.com/EngYoussifAhmedFouad) | Execute 1 & 2: ALU, forwarding, flags, branch, SP |
| D | Mahmoud Aboelelaa | [mahmoudaboelelaa9-lab](https://github.com/mahmoudaboelelaa9-lab) | MEM/WB, integration, assembler, system tests, Quartus |

More details in [`docs/TEAM.md`](docs/TEAM.md).
