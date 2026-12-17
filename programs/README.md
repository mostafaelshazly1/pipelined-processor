# Test programs

Every program starts with the vector table (M[0] reset, M[1] HW interrupt, M[2..3] INT 0/1), has the code at 0x10, and ends with `HLT`. The header of each file gives the **expected registers, SP, OUT.PORT and flags after HLT**. These come from the reference simulator (`docs/phase2/Pipeline_simulator.html`), where you can also watch the program cycle by cycle.

```bash
python assembler/assembler.py programs/basic.asm          # -> programs/build/basic.mem / .mif
```
```tcl
do sim/system/run_program.do programs/build/basic.mem 300
```

| File | Tests |
|---|---|
| `basic.asm` | Reset and a hazard-free run |
| `two_word.asm` | Two-word instructions and IR Hold |
| `forwarding.asm` | Forwarding: all three taps |
| `load_use.asm` | Load-use stall |
| `structural.asm` | Structural hazard: one memory port |
| `branch.asm` | JZ: taken, then not taken |
| `dyn_loop.asm` | A loop: static vs dynamic prediction |
| `call_ret.asm` | CALL and RET |
| `stack.asm` | PUSH and POP |
| `swap.asm` | SWAP as two MOVs (one write port) |
| `io.asm` | IN and OUT |
| `io_all_ones.asm` | IN.PORT = 0xFFFFFFFF: all 32 bits reach R1 and OUT.PORT; INC wraps to 0 |
| `io_bit31.asm` | IN.PORT = 0x80000000: only bit 31 set (the case a signed TB generic can break) |
| `int.asm` | INT instruction and RTI |
| `hwint.asm` | Hardware interrupt (INTR.IN) |
| `int_branch.asm` | Interrupt meets a mispredicted branch |
| `flags.asm` | Flags, shifts and JC |
| `halt.asm` | HLT (handled in Decode) |
| `halt_wrong_path.asm` | HLT on the wrong path |

The TA gives his own test programs at the demo. Put them in `programs/ta/` when we get them. Add your own programs here too, with an expected-results header in the same format.

`programs/build/` is generated, so it is git-ignored.
