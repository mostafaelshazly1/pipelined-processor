# Assembler

`assembler.py` turns an `.asm` file into
- `programs/build/<name>.mem`: one 8-digit hex word per line, 4096 lines. ModelSim loads it with `mem load -format hex` (see `sim/system/run_program.do`).
- `programs/build/<name>.mif`: Quartus memory init file for the M10K.

```bash
python assembler/assembler.py programs/basic.asm
python -m unittest assembler/test_assembler.py -v        # must pass before any PR
```

**Status:** DONE (owner: D). All unit tests and 17 golden program tests pass (`python assembler/test_assembler.py -v`).

**Golden tests:** `tests/golden/<program>.json` has the exact non-zero words every `programs/<program>.asm` must produce. They were made by the reference assembler in the simulator. When the tests pass, the assembler matches the design exactly.

Syntax: comments `;` `//` `#`, `label:`, `.org <addr>`, `.word <value or label>`, `offset(Rn)`, numbers in decimal, negative or `0x` hex. Word 2 is sign-extended for IADD and offsets, zero-extended otherwise. Targets are 0..4095, the INT index is 0 or 1.
