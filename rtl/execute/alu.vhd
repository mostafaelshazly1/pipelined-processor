-------------------------------------------------------------------------------
-- File        : alu.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : ALU: 10 operations (including IN.PORT) and Z, N, C flags.
--               Area rules (Cyclone V ALMs):
--                 1. ONE 32-bit adder handles PASSA (A+0), PASSB (0+B), NOT (~A+0), INC (A+0+1), ADD (A+B), SUB (A+~B+1).
--                 2. ONE 33-bit logical left shifter ('0' & a): bit 32 is SHL carry-out (0 if shamt = 0);
--                    logical SHR = reverse(SHL(reverse(a))) (TA rule: both shifts are logical).
--                 3. ONE 4-to-1 final result mux: Adder / AND / Shifter / in_port (eliminates separate InSel mux).
-- TODO        :
--   * Shift amount = b(4 downto 0). Both SHL and SHR are LOGICAL shifts (TA confirmed).
--   * SUB/CMP: carry is a borrow (C = 1 when a < b, unsigned).
--   * SHL: C = last bit shifted out (bit 32 of 33-bit left shift; 0 when shamt = 0).
--   * NOT/AND/SHR: C is not written by ccr_unit (FLAGOP_ZN keeps previous C per TA rule).
--   * Z = (alu_core_result = 0), N = alu_core_result(31). (IN does not write flags.)
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity alu is
  port (
    a       : in  word_t;
    b       : in  word_t;   -- FwdB output (register Rs2 or 32-bit Imm loaded in Decode)
    in_port : in  word_t;   -- IN.PORT (selected when op = ALU_INPORT)
    op      : in  aluop_t;  -- ALU_* constants
    result  : out word_t;
    flags   : out flags_t   -- (FLAG_Z, FLAG_N, FLAG_C)
  );
end entity alu;

architecture rtl of alu is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
