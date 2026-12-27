# Team 12 | TA discussion kit

Open ModelSim in the repository root (or double-click **Start-TA.cmd** to start the Memory case) and type the commands below in Transcript. Python 3 must be on PATH. The launcher looks for Quartus Lite 16.1's ModelSim installation on C: and then checks PATH. In a ZIP extraction, use a writable folder. Close any other simulation using this work library. The scripts rebuild work and close the currently loaded design.

## Run one at a time

**Official TA test cases:**
```tcl
do sim/ta/Memory.do
do sim/ta/OneOperand.do
do sim/ta/TwoOperand.do
do sim/ta/Branch.do
do sim/ta/BranchPrediction.do
do sim/ta/BranchPredictionDynamic.do
```

**Live TA discussion test cases:**
```tcl
do sim/ta/BranchLive.do
do sim/ta/BranchPredictionLive.do
do sim/ta/BranchPredictionLiveDynamic.do
do sim/ta/Live5.do
do sim/ta/Live.do
```

Each command assembles the local **TestCases** source, recompiles VHDL, reloads RAM, resets for one edge and runs to HLT plus pipeline drain. Look for **TA PASS**. Data and addresses are hex. Cycle counts are decimal. See [the test plan](docs/phase2/TEST_PLAN.md) for expected results and [the rehearsal](docs/phase2/DISCUSSION_PLAN.md) for roles.

## Show memory and waves

In **Memory List**, double-click **ram** under `/processor_tb/dut/u_memory` (4096 words × 32 bits). Choose hexadecimal address and data radix. Look at 000, 200, 650, 651, 7F5, FFE and FFF. If the panes were closed, type `do sim/ta/windows.do`. Expand Memory in Wave to show both writes to 7F5. The first writes 0010FE19, the second writes 000007F5. Final memory alone cannot show that ordering.

Wave includes reset, clock, interrupt, halt, PC, SP, Z/N/C, R0 through R7, IN.PORT and OUT.PORT. Expand Pipeline and Prediction as needed. Read Predicted and Taken only with Valid high. All signal paths use the RTL testbench, not the fitted netlist.

## Live changes

1. Edit a local file such as `TestCases/Memory.asm`, changing both 50(R0) offsets to 52(R0). Save.
2. Run `do sim/ta/Memory.do live`. Check 652 in Memory List. R4 still loads 7F5.
3. Undo and save. Rerun without live to check the original expectations.
4. To change inputs without modifying source, try `do sim/ta/OneOperand.do live 1 2`. Expect OUT 00000002 then FFFFFFF8. Supply one space-separated hex word per executed IN, without a 0x prefix. Comments do not drive inputs. Defaults are in `sim/ta/cases.tcl`. If you add an IN, provide the full replacement sequence.

Live mode skips the original golden checks. It still stops on missing inputs, assembly errors or a 4096-cycle timeout. After a failed command, fix the source and rerun. A stale image is never loaded after an assembly failure.

## Rehearse the whole set

```tcl
do sim/ta/run_all.do
```

Expect **TA ALL PASS 18/18 (10 checked + 8 live)** (all 9 TA test cases across both static and dynamic builds). For a faster check without the GUI, run `vsim -c -do "do sim/ta/run_all.do; quit -f"` with ModelSim on PATH. The existing decimal-mode suite uses `do sim/system/run_all.do programs sim/system/directed`. Run assembler tests with `python -B -m unittest discover -s assembler -v`.

## Quartus compilation

Open `quartus/processor.qpf` in Quartus Prime Lite (20.1 / 16.1). Verify device 5CSEMA5F31C6, top processor, DYN_PRED false, and default compiler settings. Choose Processing > Start Compilation. Show Flow Summary and Fitter > Resource Section > Resource Utilization by Entity. Search for `u_regfile`. After compilation, the reports in `quartus/output_files` show **547 ALMs, 653 registers, 0 DSPs and 16 M10Ks** (`131,072` block memory bits — **100% exclusively `u_memory`** 4K × 32 main memory, zero auxiliary ROMs/RAMs, zero MLABs). The register file (`u_regfile`) uses **256 flip-flops, 0 Block Memory Bits, 0 M10Ks, 0 MLABs and 0 DSPs**.

Quartus uses `programs/build/basic.mif`. ModelSim edits update only `TestCases/build`. For an optional Quartus image change in a spare copy, assemble with `python assembler/assembler.py --ta-hex TestCases/Memory.asm -o TestCases/build`, copy Memory.mif over programs/build/basic.mif and compile. Restore with `python assembler/assembler.py programs/basic.asm` and recompile. The testbench supplies external inputs only in simulation.

Default pin assignments and the missing processor.sdc produce critical warnings. Timing requirements are reported unmet. The 85.13 MHz slow-corner (85C) estimate is informational. Do not program a board from this unconstrained build. The optional dynamic build (`DYN_PRED = true`) adds the 16-entry 2-bit BHT while keeping **0 DSPs and 16 M10Ks**. For comparison during discussion use the two prediction scripts.
