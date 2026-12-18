"""Regression tests for opt-in TA syntax and the original decimal mode."""
from pathlib import Path
import sys
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parent))
import assembler as asm


class TAFormat(unittest.TestCase):
    def test_origins_and_vectors(self):
        image, errors = asm.assemble(".ORG 0 # reset\n200\n.ORG 200\nLDM R1, FFFC\nSTD R1,50(R0)", ta_hex=True)
        self.assertFalse(errors)
        self.assertEqual((image[0], image[0x201], image[0x203]), (0x200, 0xFFFC, 0x50))
        self.assertEqual(image[200], 0)

    def test_sign_and_labels(self):
        image, errors = asm.assemble("JMP done\nIADD R2,R2,-10\ndone: .word FFFFFFFF", ta_hex=True)
        self.assertFalse(errors)
        self.assertEqual((image[1], image[3], image[4]), (4, 0xFFFFFFF0, 0xFFFFFFFF))

    def test_legacy(self):
        image, errors = asm.assemble(".ORG 200\n.word 10")
        self.assertFalse(errors)
        self.assertEqual(image[200], 10)
        self.assertTrue(asm.assemble("200")[1])

    def test_errors(self):
        for source in [".ORG 1000", "LDM R0, 10000", "JMP 10G", "ADD"]:
            self.assertTrue(asm.assemble(source, ta_hex=True)[1], source)
