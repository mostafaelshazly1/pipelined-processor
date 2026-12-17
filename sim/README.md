# ModelSim scripts

Always start from the **repo root**. In the ModelSim transcript type `cd C:/path/to/pipelined-processor`.

| Command | Does |
|---|---|
| `do sim/compile.do` | creates `work` and compiles all RTL in order |
| `do sim/unit/alu.do` | compiles everything + `tb/unit/alu_tb.vhd`, runs it, shows all signals |
| `do sim/system/run_program.do programs/build/basic.mem 300` | loads the program into `u_memory/ram`, shows the demo wave, runs 300 cycles |
| `do sim/system/run_all.do` | **regression**: assembles every `programs/*.asm` (and `programs/ta/*.asm`), runs each in both builds after a 1-cycle reset for exactly the header's cycle count, and checks R0–R7, SP, flags, OUT.PORT and Halt against the `EXPECTED` header. Every run is PASS, FAIL, UNCHECKED (no `EXPECTED` header: it only prints the final state, and TIMEOUT if it never halts) or ASM ERROR (never simulated). The cycle count is exact: a run completes when Halt has been 1 for 6 cycles, which is the count the reference simulator prints. `do sim/system/run_all.do <dir>` runs one folder. In batch (`vsim -c -do "do sim/system/run_all.do; quit -f"`), the exit code is 1 on any FAIL or ASM ERROR. Header fields must each appear exactly once with a whole, valid value; anything else is a FAIL (MALFORMED), never a silent default. Today: `38 PASS, 0 FAIL, 0 UNCHECKED, 0 ASM ERROR` (19 programs) |
| `do sim/system/run_all.do programs sim/system/runner_tests` | **self-test of the runner**: `sim/system/runner_tests/` holds 6 headers that are malformed on purpose (duplicate field, `0X0G`, bare `0x`, 9-digit IN.PORT, INTR cycle `9.5`, `recycles:`). They are not in the default set. Expected: `38 PASS, 12 FAIL, 0 UNCHECKED, 0 ASM ERROR`, exit code 1, and every FAIL must be MALFORMED. Run it after any change to `run_all.do` |
| `sh tools/simcheck/run.sh` | cycle-by-cycle comparison of the RTL with the reference simulator (GHDL + node; see `tools/simcheck/README.md`) |

- Predictor on: edit the `vsim` line in `run_program.do` to `vsim -gDYN_PRED=true ...`
- Interrupt: `vsim -gINTR_CYCLE=20 ...`
- New RTL file? Add it to `compile.do` (and to `quartus/processor.qsf`).
