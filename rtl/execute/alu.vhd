-------------------------------------------------------------------------------
-- File        : alu.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : ALU: 9 operations and the Z, N, C flags. Area rule: ONE adder (ADD, SUB, CMP, INC, IADD) and ONE left shifter (SHR = reverse(SHL(reverse(A)))).
-- TODO        :
--   * Shift amount = b(4 downto 0).
--   * SUB/CMP: carry is a borrow (C = 1 when a < b, unsigned). Write the choice in docs/ISA.md.
--   * SHL: C = last bit shifted out. SHR: C not changed (FlagEn has no C).
--   * Z = result is 0, N = result(31).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity alu is
  port (
    a      : in  word_t;
    b      : in  word_t;  -- after the AluSrc mux
    op     : in  aluop_t;  -- ALU_* constants
    result : out word_t;
    flags  : out flags_t  -- (FLAG_Z, FLAG_N, FLAG_C)
  );
end entity alu;

architecture rtl of alu is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
