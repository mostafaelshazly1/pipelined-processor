# Instruction set and encoding

Source: updated Phase 1 report (`docs/phase2/Phase1_Report.docx`), section 1, plus TA clarifications. Opcode constants are in `rtl/pkg/cpu_pkg.vhd`.

## Format

```
 31     27 26    24 23    21 20    18 17                0
+---------+--------+--------+--------+-------------------+
| opcode  |  Rdst  |  Rs1   |  Rs2   |    unused (0)     |   word 1
+---------+--------+--------+--------+-------------------+
|        Imm / Offset / jump target / INT index          |   word 2 (2-word instructions only)
+--------------------------------------------------------+
```

- **2-word instructions are required by the TA** (for extendibility). Only bits `[31:18]` (14 bits) of word 1 are stored in IR Hold / InstrSel; word 2 is read directly from `q[31:0]`.
- Word 2 is extended to 32 bits **by the assembler**: sign-extended for IADD and offsets, zero-extended otherwise. When `alu_src = 1`, Decode loads the full 32-bit `q[31:0]` into `ID/EX1.Data2` (supporting full 32-bit immediates with zero extension hardware); `ID/EX1` keeps only `Imm[11:0]` for EX2 offsets and branch targets.
- JZ/JN/JC: `op[28:27]` is `00` Z, `01` N, `10` C (mapped to `JCC_Z/N/C` in `control_unit`).
- Addresses are 12 bits (4K words). Jump targets are absolute.
- Registers `R0..R7` are all general-purpose writable registers (do not hardwire R0 to 0 unless explicitly instructed otherwise).

## Instructions

| Instr | Opcode | Words | Syntax | Rdst | Rs1 | Rs2 | Word 2 |
|---|---|---|---|---|---|---|---|
| NOP | 00000 | 1 | `NOP` | | | | |
| HLT | 00001 | 1 | `HLT` | | | | |
| SETC | 00010 | 1 | `SETC` | | | | |
| OUT | 00011 | 1 | `OUT Rsrc` | | Rsrc | | |
| IN | 00100 | 1 | `IN Rdst` | Rdst | | | |
| PUSH | 00101 | 1 | `PUSH Rsrc` | | | Rsrc | |
| POP | 00110 | 1 | `POP Rdst` | Rdst | | | |
| *HW-INT* | 00111 | 1 | injected by hardware | | | | |
| NOT | 01000 | 1 | `NOT Rdst` | Rdst | Rdst | | |
| INC | 01001 | 1 | `INC Rdst` | Rdst | Rdst | | |
| MOV | 01010 | 1 | `MOV Rdst, Rsrc` | Rdst | Rsrc | | |
| SWAP | 01011 | 1 | `SWAP Rdst, Rsrc` | Rdst | Rsrc | Rdst | |
| ADD | 01100 | 1 | `ADD Rdst, Rsrc1, Rsrc2` | Rdst | Rsrc1 | Rsrc2 | |
| SUB | 01101 | 1 | `SUB Rdst, Rsrc1, Rsrc2` | Rdst | Rsrc1 | Rsrc2 | |
| AND | 01110 | 1 | `AND Rdst, Rsrc1, Rsrc2` | Rdst | Rsrc1 | Rsrc2 | |
| CMP | 01111 | 1 | `CMP Rdst, Rsrc` | | Rdst | Rsrc | |
| IADD | 10000 | 2 | `IADD Rdst, Rsrc, Imm` | Rdst | Rsrc | | Imm (sign-ext) |
| SHL | 10001 | 2 | `SHL Rdst, Imm` | Rdst | Rdst | | Imm |
| SHR | 10010 | 2 | `SHR Rdst, Imm` | Rdst | Rdst | | Imm |
| LDM | 10011 | 2 | `LDM Rdst, Imm` | Rdst | | | Imm (zero-ext) |
| LDD | 10100 | 2 | `LDD Rdst, offset(Rsrc)` | Rdst | Rsrc | | Offset (sign-ext) |
| STD | 10101 | 2 | `STD Rsrc1, offset(Rsrc2)` | | Rsrc2 | Rsrc1 | Offset (sign-ext) |
| JZ | 11000 | 2 | `JZ Imm` | | | | target |
| JN | 11001 | 2 | `JN Imm` | | | | target |
| JC | 11010 | 2 | `JC Imm` | | | | target |
| JMP | 11011 | 2 | `JMP Imm` | | | | target |
| CALL | 11100 | 2 | `CALL Imm` | | | | target |
| INT | 11101 | 2 | `INT index` (0 or 1) | | | | index |
| RET | 11110 | 1 | `RET` | | | | |
| RTI | 11111 | 1 | `RTI` | | | | |

*(Unused opcodes `10110` and `10111` decode as a NOP in `control_unit.vhd`, the same as the reference simulator: DESIGN_CHANGES #24.)*

## Flags

| Instr | Z | N | C |
|---|---|---|---|
| NOT, AND, SHR | ✓ | ✓ | keep previous (TA confirmed) |
| INC, ADD, SUB, CMP, IADD, SHL | ✓ | ✓ | ✓ |
| SETC | – | – | 1 |
| JZ/JN/JC taken | the tested flag ← 0 | | |
| RTI | restored | restored | restored |

**Confirmed rules (TA + team decisions):**
- **Shifts (`SHL`, `SHR`):** **logical** shifts (TA confirmed); shift amount = `Imm[4:0]`.
- **Carry on `NOT`, `AND`, `SHR`:** keeps its previous value (TA confirmed).
- **Carry on `SUB`/`CMP`:** borrow, so `C = 1` when `Rsrc1 < Rsrc2` (unsigned).
- **Carry on `SHL`:** the last bit shifted out (`bit 32` of a 33-bit left shift; `0` when shift amount is `0`).

## Memory map

| Address | Content |
|---|---|
| M[0] | reset vector (PC ← M[0]) |
| M[1] | hardware interrupt handler address |
| M[2], M[3] | INT 0 / INT 1 handler addresses |
| … | program and data |
| M[4095] | top of stack (SP starts at 4095, grows down) |
