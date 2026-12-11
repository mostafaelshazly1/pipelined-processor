-------------------------------------------------------------------------------
-- File        : instr_sel.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : IR Hold register + InstrSel mux: what Decode works on (q, NOP, HW-INT, IR Hold).
-- TODO        :
--   * IR Hold is a 32-bit register written only when hold_en = 1.
--   * NOP_WORD and HWINT_WORD come from cpu_pkg.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity instr_sel is
  port (
    clk     : in  std_logic;  -- system clock (rising edge)
    rst     : in  std_logic;  -- synchronous reset, active high
    q       : in  word_t;  -- memory output = the instruction register
    hold_en : in  std_logic;  -- copy q into IR Hold
    isel    : in  sel2_t;  -- ISEL_Q / ISEL_NOP / ISEL_HWINT / ISEL_HOLD (from hazard_unit)
    instr   : out word_t  -- instruction for Decode
  );
end entity instr_sel;

architecture rtl of instr_sel is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
