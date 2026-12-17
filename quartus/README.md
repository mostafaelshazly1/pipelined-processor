# Quartus project

Quartus Prime **Lite 16.1** (16.1.0.196) with Cyclone V support, device **5CSEMA5F31C6**, **default compiler settings**.

1. *File → Open Project* → `quartus/processor.qpf`.
2. *Processing → Start Compilation*.
3. *Compilation Report → Flow Summary*: take a screenshot into `docs/phase2/` (`flow_summary_static.png`).

Before submitting, check:
- **Total block memory bits > 0**, so the memory really is in M10K. If it is 0, the design is **not ranked**: check that `memory.vhd` reads synchronously and does not reset the array.
- No *inferred latch* warnings (Processing → Messages, search "latch").
- The ranking uses **ALMs**, ties are broken by **total registers**, and the **static** build is the one ranked.
- Bonus build: change `set_parameter -name DYN_PRED false` to `true` in `processor.qsf` (not `OFF`/`ON`: Quartus rejects those for a VHDL boolean generic), compile again, and save `flow_summary_dynamic.png`.

Memory init for the board: point the `ram_init_file` attribute in `memory.vhd` at a `programs/build/<prog>.mif`.

`db/`, `incremental_db/` and `output_files/` are generated and git-ignored.
