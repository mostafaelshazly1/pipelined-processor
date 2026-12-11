"""
Tests for assembler.py. Run from the repo root:
    python -m unittest assembler/test_assembler.py -v

tests/golden/<program>.json holds the expected non-zero memory words of every
programs/<program>.asm (address and word in hex), produced by the reference
assembler inside docs/phase2/Pipeline_simulator.html.
"""
import glob
import json
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import assembler  # noqa: E402

PROGRAMS = os.path.join(HERE, '..', 'programs')


class TestEncoding(unittest.TestCase):
    def test_word1(self):
        # INC R1 = 01001 001 001 000 0... = 0x49200000
        self.assertEqual(assembler.encode_word1(0b01001, 1, 1, 0), 0x49200000)

    def test_registers(self):
        self.assertEqual(assembler.parse_register('r7'), 7)
        with self.assertRaises(assembler.AsmError):
            assembler.parse_register('R8')

    def test_extend(self):
        self.assertEqual(assembler.extend16(-1, 'sext'), 0xFFFFFFFF)
        self.assertEqual(assembler.extend16(0xBEEF, 'zext'), 0x0000BEEF)

    def test_errors_have_line_numbers(self):
        mem, errors = assembler.assemble('NOP\nFOO R1\n')
        self.assertTrue(errors and '2' in errors[0])


class TestGolden(unittest.TestCase):
    def test_all_programs(self):
        for path in sorted(glob.glob(os.path.join(PROGRAMS, '*.asm'))):
            name = os.path.splitext(os.path.basename(path))[0]
            with self.subTest(program=name):
                with open(path, encoding='utf-8') as f:
                    mem, errors = assembler.assemble(f.read())
                self.assertEqual(errors, [])
                with open(os.path.join(HERE, 'tests', 'golden', name + '.json')) as f:
                    golden = {int(a, 16): int(w, 16) for a, w in json.load(f).items()}
                got = {a: w for a, w in enumerate(mem) if w}
                self.assertEqual(got, golden)


if __name__ == '__main__':
    unittest.main()
