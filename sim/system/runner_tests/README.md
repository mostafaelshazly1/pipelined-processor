# Negative fixtures for `run_all.do`

Each `.asm` here has a deliberately malformed `EXPECTED` header, and `run_all.do` must reject it as **FAIL (MALFORMED)** before simulating it. They are **not** in the default program set (`programs/`, `programs/ta/`). Run them together with the real programs:

```tcl
do sim/system/run_all.do programs sim/system/runner_tests
```

Expected result: `38 PASS, 12 FAIL, 0 UNCHECKED, 0 ASM ERROR`. That is the 19 real programs × 2 builds passing, and the 6 fixtures × 2 builds failing as malformed. In batch mode the exit code is 1. The normal `do sim/system/run_all.do` must still exit 0.

| Fixture | Defect |
|---|---|
| `dup_field.asm` | `R1` is given twice, with different values |
| `partial_hex.asm` | `R1 = 0X0G`: only a prefix is hex |
| `no_hex_digits.asm` | `R1 = 0x` with no digits |
| `in_port_9digit.asm` | `IN.PORT` wider than 32 bits |
| `intr_fraction.asm` | `raise INTR.IN in cycle 9.5` |
| `recycles_key.asm` | `recycles:` must not count as the `cycles:` field |

The assembled images go to `sim/system/runner_tests/build/`, which is git-ignored.
