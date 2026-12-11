-------------------------------------------------------------------------------
-- File        : instr_sel.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : 14-bit IR Hold register + InstrSel mux: what Decode works on (q[31:18], NOP, HW-INT, IR Hold).
-- TODO        :
--   * IR Hold is a 14-bit register (instr_hdr_t, bits 31 downto 18) written only when hold_en = 1.
--   * Do NOT reset IR Hold (only UseHold/Valid FFs need reset) so Cyclone V packs FFs cleanly.
--   * NOP_HDR and HWINT_HDR come from cpu_pkg.
--   * Word 2 (immediate/offset/target) bypasses instr_sel and is read directly from memory q[31:0].
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity instr_sel is
  port (
    clk       : in  std_logic;    -- system clock (rising edge)
    q_hdr     : in  instr_hdr_t;  -- memory output q[31:18]
    hold_en   : in  std_logic;    -- copy q_hdr into IR Hold
    isel      : in  sel2_t;       -- ISEL_Q / ISEL_NOP / ISEL_HWINT / ISEL_HOLD (from hazard_unit)
    instr_hdr : out instr_hdr_t   -- 14-bit instruction header [31:18] for Decode
  );
end entity instr_sel;

architecture rtl of instr_sel is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
