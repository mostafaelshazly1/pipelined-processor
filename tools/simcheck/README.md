# simcheck: RTL vs. reference simulator, cycle by cycle

`sim/system/run_all.do` (ModelSim) checks the **final** state and the completion cycle of every `programs/*.asm` against the expected values in its header, using the Python assembler. `simcheck` checks something different: after **every clock edge** it compares the RTL state (PC, R0–R7, SP, Z N C, Halt, OUT.PORT) with the cycle-accurate reference model in `docs/phase2/Pipeline_simulator.html`. Keep both. They are independent: the simulator and the RTL could share a bug, and a header could be wrong.

```sh
sh tools/simcheck/run.sh            # quick: 228 runs, the simulator's 17 programs × both builds + the directed cases below (~15 min)
sh tools/simcheck/run.sh reset      # a 1-cycle reset in mid-run must restart exactly like a fresh run (140 runs, ~10 min)
sh tools/simcheck/run.sh sweep      # INTR at every cycle 1..40 of every program, plus a 4-pulse burst (1,394 runs, ~1.5 h)
sh tools/simcheck/run.sh all        # everything
ONLY='^callretry' sh tools/simcheck/run.sh   # only the runs whose NAME (e.g. basic_0, sw_hwint_9_1) matches an extended regex; '^basic_0$' works
```

Run from the repo root, in Git Bash or any POSIX shell (it uses `grep -E/-o`, `awk`, `sed`, `cmp`). It needs **node** and **GHDL** with VHDL-2008 on `PATH`. It was tested with node v24.18.0 and GHDL 6.0.0 on Windows 11, including a path with spaces. The versions are printed at the start of each run.

- Each suite copies the RTL and testbench sources into `tools/simcheck/out/<suite>/src/` first and simulates that snapshot. GHDL re-reads sources at every elaboration, so without the snapshot, editing the RTL during a long run would silently change the later runs (this happened once: it gave false mismatches). The output goes to `tools/simcheck/out/<suite>/` (git-ignored), guarded by `out/<suite>.lock`. Different suites can run at the same time; a second run of the same suite stops. Ctrl-C or a TERM signal stops the suite and releases the lock. Only a hard kill (or a closed terminal on some systems) leaves a stale lock folder; delete it after checking that no GHDL process is still running. A run also stops (exit 2) if the inputs of a fixture cannot be staged, naming that fixture.
- The **exit code** is 0 only if at least one run was compared and all of them matched. An empty selection (`ONLY` matches nothing), an invalid regex, a GHDL error or a missing trace is a failure. So is an **assertion from our own sources** in the GHDL log (e.g. `sp_unit`'s invalid-`sp_op` check), even when the trace matches; the IEEE library's metavalue warnings up to and including the reset edge (5 ns) are ignored; a later one fails the run. For each failing run the first differing cycle is printed:

```
MISMATCH callretry_at7_0
  columns: cycle PC R0 R1 R2 R3 R4 R5 R6 R7 SP ZNC Halt OUT.PORT
  RTL       11 01B 00000000 ...
  simulator 11 01A 00000000 ...
```

The RTL trace (`<run>.got`) and the GHDL log (`<run>.ghdl.log`) of a failing run are kept in `out/<suite>/`.

## What it tests, and what it does not

- **The programs come from the simulator, not from `programs/`.** `gen.js` uses the simulator's built-in program list (`const S`) and the simulator's JavaScript assembler, plus the directed cases below. Editing a file in `programs/` does **not** change simcheck. Those files, and the Python assembler, are checked by `run_all.do` and `assembler/test_assembler.py`.
- **Every fixture must end in HLT** in the simulator; `gen.js` stops with an error otherwise. Each trace runs until the program has completed (Halt set and the pipeline empty for 4 cycles) **and** every requested INTR pulse has been applied. A pulse can therefore never fall outside the trace, and a match means the whole run matched, not just a prefix.
- **Interrupt coverage is reported honestly.** `gen.js` prints the INTR statistics of the **whole suite**, before any `ONLY` filter, counted **per run** (a trace replayed after 4 reset positions counts 4 times), twice: as rising edges (INTR is edge-triggered) and as high samples (they differ only for held pulses such as `reg_held`). Each is classified by the simulator state at that cycle: *running*; *sustained halt*, which must be ignored and is checked to be; or *halt cleared by a mispredict* in that same cycle (a wrong-path HLT), where the request is kept (DESIGN_CHANGES #22). Sweep: 680 running, 814 sustained halt, 2 cleared (`sw_hltwrong_9_*`, injected in cycle 10). Reset runs also print the pulses driven *before* the mid-run reset (not compared, only reset away). Reset suite: 16 compared edges, 10 before the reset; `gen.js` checks these two numbers. Every fixture's trace also has to run past its last pulse, or `gen.js` stops with an error.
- **Reset suite:** every program × both builds, with a second 1-cycle reset at cycles 3, 7, 12 and 20. After that reset the trace must equal the fresh run. This assumes the RAM writes done before the reset do not change the replay. That holds for these programs, because they write the same values again. `rststore` checks the opposite case explicitly: the reset edge falls on the STD's EX2 cycle and on its MEM write cycle, and the program reads the target word before storing to it. So a store that leaks through reset changes the replay. With the leak, the store would even hit M[0], because during reset the address mux selects the reset vector.
- The memory model `mem_file.vhd` loads the image itself. The production `memory.vhd`, with its M10K template and `ram_init_file`, is checked by its unit test, ModelSim `run_all.do` and Quartus.

## Files

| File | Does |
|---|---|
| `gen.js` | Loads the simulator core (between `CORE START` and `CORE END`) and its program list. For every run it writes `<run>.mem` (memory image), `<run>.cfg` (IN.PORT, cycle count, INTR cycles), `<run>.exp` (the simulator state after every cycle) and a line in `list.txt` (`<run> <dyn> <reset cycle>`). |
| `mem_file.vhd` | GHDL-only architecture `filesim` of `memory`. It uses the same logic as `rtl/memory/memory.vhd` and loads `prog.mem`. It is analyzed last, so it becomes the default binding. |
| `simcheck_tb.vhd` | VHDL-2008 testbench. It applies a 1-cycle reset (and optionally a second one at cycle `RST_AT`), pulses INTR, and writes the same columns as `gen.js`. It reads internal state through external names, so the RTL needs no debug ports. |
| `run.sh` | Analyzes the RTL listed in `sim/compile.do` plus these two files, runs every entry of `list.txt`, and compares the results. |

None of these files go into Quartus or `sim/compile.do`.

## Directed cases (quick suite)

- `reg_wronghlt`: a wrong-path HLT, with INTR in the flush cycle. This is the Astra round-2 bug: the interrupt must not be lost.
- `reg_held`: INTR held high for 8 cycles. It must count as one request, because INTR is edge-triggered.
- `hwint_at<c>`, `intbranch_at<c>`: INTR at every cycle of the two interrupt programs.
- `callretry`, `callretry_at<c>`: a store takes the memory port while CALL's word 2 is being fetched, so word 2 is fetched again. There is INTR at cycles 1–30. CALL must jump once and push once, and an injection must wait for the retry and the jump.
- `smc_hdr_k<k>`, `smc_w2_k<k>`: STD overwrites a later instruction header, or LDM's word 2, with k NOPs in between. See "Stores into code" in `docs/PIPELINE.md`.

When you change the simulator or the RTL, run `quick` and `reset` before the PR, and `all` before a demo.
