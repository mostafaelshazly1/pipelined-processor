#!/usr/bin/env python3
"""
Assembler for the CMPS 301 pipelined processor (Team 12).

Owner  : Mahmoud Aboelelaa (D, docs/TEAM.md)
Status : DONE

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
    return (
        ((opcode & 0x1F) << 27)
        | ((rdst & 0x7) << 24)
        | ((rs1 & 0x7) << 21)
        | ((rs2 & 0x7) << 18)
    )


def parse_number(token, labels, ta_hex=False):
    """Decimal, -decimal, 0x hex, or a label name (case-insensitive)."""
    t = str(token).strip()
    if re.fullmatch(r'-?0[xX][0-9a-fA-F]+', t):
        return int(t, 16)
    if ta_hex and re.fullmatch(r'-?[0-9A-Fa-f]+', t) and t.lower() not in labels:
        return int(t, 16)
    if re.fullmatch(r'-?\d+', t):
        return int(t, 10)
    key = t.lower()
    if key in labels:
        return labels[key]
    raise AsmError(f'unknown value "{t}"')


def parse_register(token):
    """'R0'..'R7' -> 0..7, else AsmError."""
    t = str(token).strip()
    m = re.fullmatch(r'[rR]([0-7])', t)
    if not m:
        raise AsmError(f'expected a register (R0..R7), got "{t}"')
    return int(m.group(1))


def extend16(value, kind):
    """Check the 16-bit range and extend to 32 bits ('sext' or 'zext').
    'target' must be 0..4095, 'index' must be 0 or 1."""
    if kind == 'sext':
        if value < -32768 or value > 65535:
            raise AsmError(f'{value} does not fit in 16 bits')
        v16 = value & 0xFFFF
        return (v16 | 0xFFFF0000) if (v16 & 0x8000) else v16
    if kind == 'zext':
        if value < 0 or value > 65535:
            raise AsmError(f'{value} is not a 16-bit unsigned value')
        return value & 0xFFFF
    if kind == 'target':
        if value < 0 or value >= MEM_SIZE:
            raise AsmError(f'target {value} is outside 0..{MEM_SIZE - 1}')
        return value
    if kind == 'index':
        if value not in (0, 1):
            raise AsmError(f'INT index must be 0 or 1, got {value}')
        return value
    raise AsmError(f'unknown immediate kind "{kind}"')


def first_pass(lines, ta_hex=False):
    """Return (labels, items): label -> address, and the list of (address, line_no, text) to encode.
    Handles comments, labels, .org, and counts 2 words for instructions with FORMATS[...]['imm']."""
    labels = {}
    items = []
    pc = 0
    for line_no, raw in enumerate(lines, start=1):
        line = re.sub(r'(;|//|#).*$', '', raw).strip()
        if not line:
            continue
        while True:
            m_lbl = re.match(r'^([A-Za-z_]\w*)\s*:\s*', line)
            if not m_lbl:
                break
            labels[m_lbl.group(1).lower()] = pc
            line = line[m_lbl.end():]
        if not line:
            continue
        m_org = re.match(r'^\.org\s+(.+)$', line, re.IGNORECASE)
        if m_org:
            arg = m_org.group(1).strip()
            addr = None
            if re.fullmatch(r'0[xX][0-9a-fA-F]+', arg):
                addr = int(arg, 16)
            elif ta_hex and re.fullmatch(r'[0-9a-fA-F]+', arg):
                addr = int(arg, 16)
            elif re.fullmatch(r'\d+', arg):
                addr = int(arg, 10)
            if addr is not None and 0 <= addr < MEM_SIZE:
                pc = addr
                continue
            items.append((pc, line_no, line))
            continue
        if ta_hex and re.fullmatch(r'-?(?:0[xX])?[0-9a-fA-F]+', line) and line.upper() not in FORMATS:
            line = '.word ' + line
        m_op = re.match(r'^(\.?\w+)', line)
        op = m_op.group(1).upper() if m_op else ''
        items.append((pc, line_no, line))
        if op in FORMATS and FORMATS[op]['imm'] is not None:
            pc += 2
        else:
            pc += 1
    return labels, items


def second_pass(items, labels, ta_hex=False):
    """Return (mem, errors): mem is a list of MEM_SIZE ints."""
    mem = [0] * MEM_SIZE
    errors = []
    for addr, line_no, text in items:
        try:
            m = re.match(r'^(\.?\w+)(?:\s+(.*))?$', text)
            if not m:
                raise AsmError(f'syntax error "{text}"')
            op = m.group(1).upper()
            rest = (m.group(2) or '').strip()
            operands = [s.strip() for s in rest.split(',')] if rest else []
            if any(o == '' for o in operands):
                raise AsmError('empty operand')

            if op == '.ORG':
                raise AsmError(f'invalid .org directive "{text}"')

            if op == '.WORD':
                if len(operands) != 1:
                    raise AsmError(f'.word takes 1 operand, got {len(operands)}')
                if not (0 <= addr < MEM_SIZE):
                    raise AsmError(f'address {addr} is outside 0..{MEM_SIZE - 1}')
                val = parse_number(operands[0], labels, ta_hex)
                if val < -(1 << 31) or val > 0xFFFFFFFF:
                    raise AsmError(f'{val} does not fit in 32 bits')
                mem[addr] = val & 0xFFFFFFFF
                continue

            if op not in FORMATS:
                raise AsmError(f'unknown instruction "{op}"')

            fmt = FORMATS[op]
            expected_ops = fmt['ops']
            if len(operands) != len(expected_ops):
                raise AsmError(
                    f'{op} takes {len(expected_ops)} operand(s), got {len(operands)}'
                )

            regs = {}
            imm_val = None
            for spec, tok in zip(expected_ops, operands):
                if spec == 'Imm':
                    imm_val = parse_number(tok, labels, ta_hex)
                elif spec == 'Off(Rb)':
                    m_mem = re.fullmatch(r'(.+?)\s*\(\s*([^)]+?)\s*\)', tok)
                    if not m_mem:
                        raise AsmError(f'expected offset(Rn), got "{tok}"')
                    imm_val = parse_number(m_mem.group(1), labels, ta_hex)
                    regs['Rb'] = parse_register(m_mem.group(2))
                else:
                    regs[spec] = parse_register(tok)

            rdst = regs[fmt['rdst']] if fmt['rdst'] is not None else 0
            rs1 = regs[fmt['rs1']] if fmt['rs1'] is not None else 0
            rs2 = regs[fmt['rs2']] if fmt['rs2'] is not None else 0
            word1 = encode_word1(OPCODES[op], rdst, rs1, rs2)

            if fmt['imm'] is not None:
                word2 = extend16(imm_val, fmt['imm'])
                if addr < 0 or addr + 1 >= MEM_SIZE:
                    raise AsmError(
                        f'2-word instruction at address {addr} exceeds 0..{MEM_SIZE - 1}'
                    )
                mem[addr] = word1
                mem[addr + 1] = word2
            else:
                if not (0 <= addr < MEM_SIZE):
                    raise AsmError(f'address {addr} is outside 0..{MEM_SIZE - 1}')
                mem[addr] = word1
        except AsmError as exc:
            errors.append(f'line {line_no}: {exc}')
    return mem, errors


def assemble(text, ta_hex=False):
    """Source text -> (mem, errors). Used by the tests."""
    labels, items = first_pass(text.splitlines(), ta_hex)
    return second_pass(items, labels, ta_hex)


def write_mem(mem, path):
    """ModelSim 'mem load -format hex': one 8-digit hex word per line, address 0 first."""
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        for word in mem:
            f.write(f'{word & 0xFFFFFFFF:08X}\n')


def write_mif(mem, path):
    """Quartus MIF: WIDTH=32; DEPTH=4096; ADDRESS_RADIX=HEX; DATA_RADIX=HEX; CONTENT BEGIN ... END;"""
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('WIDTH=32;\n')
        f.write(f'DEPTH={len(mem)};\n\n')
        f.write('ADDRESS_RADIX=HEX;\n')
        f.write('DATA_RADIX=HEX;\n\n')
        f.write('CONTENT BEGIN\n')
        i = 0
        n = len(mem)
        while i < n:
            val = mem[i] & 0xFFFFFFFF
            j = i + 1
            while j < n and (mem[j] & 0xFFFFFFFF) == val:
                j += 1
            if j - 1 == i:
                f.write(f'  {i:03X} : {val:08X};\n')
            else:
                f.write(f'  [{i:03X}..{j - 1:03X}] : {val:08X};\n')
            i = j
        f.write('END;\n')


def main():
    ap = argparse.ArgumentParser(description='Assemble a program for the pipelined processor.')
    ap.add_argument('source')
    ap.add_argument('--ta-hex', action='store_true', help='Bare hex literals, origins and standalone data words')
    ap.add_argument('-o', '--out-dir', default=os.path.join(os.path.dirname(__file__), '..', 'programs', 'build'))
    args = ap.parse_args()
    with open(args.source, encoding='utf-8-sig') as f:
        mem, errors = assemble(f.read(), ta_hex=args.ta_hex)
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
