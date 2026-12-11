# ModelSim scripts

Always start from the **repo root**. In the ModelSim transcript type `cd C:/path/to/pipelined-processor`.

| Command | Does |
|---|---|
| `do sim/compile.do` | creates `work` and compiles all RTL in order |
| `do sim/unit/alu.do` | compiles everything + `tb/unit/alu_tb.vhd`, runs it, shows all signals |
| `do sim/system/run_program.do programs/build/basic.mem 300` | loads the program into `u_memory/ram`, shows the demo wave, runs 300 cycles |

- Predictor on: edit the `vsim` line in `run_program.do` to `vsim -gDYN_PRED=true ...`
- Interrupt: `vsim -gINTR_CYCLE=20 ...`
- New RTL file? Add it to `compile.do` (and to `quartus/processor.qsf`).
