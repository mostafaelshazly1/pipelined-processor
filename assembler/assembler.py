#!/usr/bin/env python3
"""
Assembler for the CMPS 301 pipelined processor (Team 12).

Owner  : Mahmoud Aboelelaa (D, docs/TEAM.md)
Status : SKELETON - the tables are filled in from docs/ISA.md, the functions are TODO.

Usage
    python assembler/assembler.py programs/basic.asm
        -> programs/build/basic.mem   (ModelSim: mem load -format hex)
        -> programs/build/basic.mif   (Quartus memory init file)
    python assembler/assembler.py prog.asm -o out_dir

Source syntax (see programs/*.asm)
    ; comment               (also // and #)
    label:                  a name for the current address
    .org 0x10               set the address
    .word main              store a value or a label (used for the vector table M[0..3])
    LDM R1, 5               instructions, case-insensitive, operands separated by commas
    LDD R1, 4(R2)           offset(Rn)
    Numbers: decimal, -decimal, 0x hex, or a label.

Rules
    - 2-word instructions put the 16-bit value in word 2, extended to 32 bits:
      sign-extended for IADD and LDD/STD offsets, zero-extended for everything else.
    - Two passes: pass 1 finds label addresses, pass 2 encodes.
    - Report every error with its line number; write no files if there is any error.
    - Standard library only.

Test: python -m unittest assembler/test_assembler.py   (compares with tests/golden/*.json)
"""
import argparse
import os
import re
import sys

MEM_SIZE = 4096

# opcode (5 bits) for every mnemonic - docs/ISA.md
OPCODES = {
    'NOP': 0b00000, 'HLT': 0b00001, 'SETC': 0b00010, 'OUT': 0b00011, 'IN': 0b00100,
    'PUSH': 0b00101, 'POP': 0b00110,
    'NOT': 0b01000, 'INC': 0b01001, 'MOV': 0b01010, 'SWAP': 0b01011,
    'ADD': 0b01100, 'SUB': 0b01101, 'AND': 0b01110, 'CMP': 0b01111,
    'IADD': 0b10000, 'SHL': 0b10001, 'SHR': 0b10010, 'LDM': 0b10011, 'LDD': 0b10100, 'STD': 0b10101,
    'JZ': 0b11000, 'JN': 0b11001, 'JC': 0b11010, 'JMP': 0b11011, 'CALL': 0b11100, 'INT': 0b11101,
    'RET': 0b11110, 'RTI': 0b11111,
}

# How each instruction fills the fields. Operand names refer to the source operands in order.
#   fields: which operand goes to rdst / rs1 / rs2 (None = 0)
#   imm   : None (1 word), 'sext' (sign-extended word 2), 'zext' (zero-extended), 'target', 'index'
FORMATS = {
    'NOP':  dict(ops=[],                    rdst=None, rs1=None, rs2=None, imm=None),
    'HLT':  dict(ops=[],                    rdst=None, rs1=None, rs2=None, imm=None),
    'SETC': dict(ops=[],                    rdst=None, rs1=None, rs2=None, imm=None),
    'RET':  dict(ops=[],                    rdst=None, rs1=None, rs2=None, imm=None),
    'RTI':  dict(ops=[],                    rdst=None, rs1=None, rs2=None, imm=None),
    'OUT':  dict(ops=['Rsrc'],              rdst=None, rs1='Rsrc', rs2=None, imm=None),
    'IN':   dict(ops=['Rdst'],              rdst='Rdst', rs1=None, rs2=None, imm=None),
    'PUSH': dict(ops=['Rsrc'],              rdst=None, rs1=None, rs2='Rsrc', imm=None),
    'POP':  dict(ops=['Rdst'],              rdst='Rdst', rs1=None, rs2=None, imm=None),
    'NOT':  dict(ops=['Rdst'],              rdst='Rdst', rs1='Rdst', rs2=None, imm=None),
    'INC':  dict(ops=['Rdst'],              rdst='Rdst', rs1='Rdst', rs2=None, imm=None),
    'MOV':  dict(ops=['Rdst', 'Rsrc'],      rdst='Rdst', rs1='Rsrc', rs2=None, imm=None),
    'SWAP': dict(ops=['Rdst', 'Rsrc'],      rdst='Rdst', rs1='Rsrc', rs2='Rdst', imm=None),
    'ADD':  dict(ops=['Rdst', 'Rs1', 'Rs2'], rdst='Rdst', rs1='Rs1', rs2='Rs2', imm=None),
    'SUB':  dict(ops=['Rdst', 'Rs1', 'Rs2'], rdst='Rdst', rs1='Rs1', rs2='Rs2', imm=None),
    'AND':  dict(ops=['Rdst', 'Rs1', 'Rs2'], rdst='Rdst', rs1='Rs1', rs2='Rs2', imm=None),
    'CMP':  dict(ops=['Rs1', 'Rs2'],        rdst=None, rs1='Rs1', rs2='Rs2', imm=None),
    'IADD': dict(ops=['Rdst', 'Rsrc', 'Imm'], rdst='Rdst', rs1='Rsrc', rs2=None, imm='sext'),
    'SHL':  dict(ops=['Rdst', 'Imm'],       rdst='Rdst', rs1='Rdst', rs2=None, imm='zext'),
    'SHR':  dict(ops=['Rdst', 'Imm'],       rdst='Rdst', rs1='Rdst', rs2=None, imm='zext'),
    'LDM':  dict(ops=['Rdst', 'Imm'],       rdst='Rdst', rs1=None, rs2=None, imm='zext'),
    'LDD':  dict(ops=['Rdst', 'Off(Rb)'],   rdst='Rdst', rs1='Rb', rs2=None, imm='sext'),
    'STD':  dict(ops=['Rsrc', 'Off(Rb)'],   rdst=None, rs1='Rb', rs2='Rsrc', imm='sext'),
    'JZ':   dict(ops=['Imm'],               rdst=None, rs1=None, rs2=None, imm='target'),
    'JN':   dict(ops=['Imm'],               rdst=None, rs1=None, rs2=None, imm='target'),
    'JC':   dict(ops=['Imm'],               rdst=None, rs1=None, rs2=None, imm='target'),
    'JMP':  dict(ops=['Imm'],               rdst=None, rs1=None, rs2=None, imm='target'),
    'CALL': dict(ops=['Imm'],               rdst=None, rs1=None, rs2=None, imm='target'),
    'INT':  dict(ops=['Imm'],               rdst=None, rs1=None, rs2=None, imm='index'),
}


class AsmError(Exception):
    """An error in the source, with its line number."""


def encode_word1(opcode, rdst=0, rs1=0, rs2=0):
    """[31:27] opcode | [26:24] Rdst | [23:21] Rs1 | [20:18] Rs2 | [17:0] 0"""
    # TODO
    raise NotImplementedError


def parse_number(token, labels):
    """Decimal, -decimal, 0x hex, or a label name (case-insensitive)."""
    # TODO
    raise NotImplementedError


def parse_register(token):
    """'R0'..'R7' -> 0..7, else AsmError."""
    # TODO
    raise NotImplementedError


def extend16(value, kind):
    """Check the 16-bit range and extend to 32 bits ('sext' or 'zext').
    'target' must be 0..4095, 'index' must be 0 or 1."""
    # TODO
    raise NotImplementedError


def first_pass(lines):
    """Return (labels, items): label -> address, and the list of (address, line_no, text) to encode.
    Handles comments, labels, .org, and counts 2 words for instructions with FORMATS[...]['imm']."""
    # TODO
    raise NotImplementedError


def second_pass(items, labels):
    """Return (mem, errors): mem is a list of MEM_SIZE ints."""
    # TODO
    raise NotImplementedError


def assemble(text):
    """Source text -> (mem, errors). Used by the tests."""
    labels, items = first_pass(text.splitlines())
    return second_pass(items, labels)


def write_mem(mem, path):
    """ModelSim 'mem load -format hex': one 8-digit hex word per line, address 0 first."""
    # TODO
    raise NotImplementedError


def write_mif(mem, path):
    """Quartus MIF: WIDTH=32; DEPTH=4096; ADDRESS_RADIX=HEX; DATA_RADIX=HEX; CONTENT BEGIN ... END;"""
    # TODO
    raise NotImplementedError


def main():
    ap = argparse.ArgumentParser(description='Assemble a program for the pipelined processor.')
    ap.add_argument('source')
    ap.add_argument('-o', '--out-dir', default=os.path.join(os.path.dirname(__file__), '..', 'programs', 'build'))
    args = ap.parse_args()
    with open(args.source, encoding='utf-8') as f:
        mem, errors = assemble(f.read())
    if errors:
        for e in errors:
            print('error:', e, file=sys.stderr)
        sys.exit(1)
    os.makedirs(args.out_dir, exist_ok=True)
    base = os.path.join(args.out_dir, os.path.splitext(os.path.basename(args.source))[0])
    write_mem(mem, base + '.mem')
    write_mif(mem, base + '.mif')
    print('wrote', base + '.mem', 'and', base + '.mif')


if __name__ == '__main__':
    main()
