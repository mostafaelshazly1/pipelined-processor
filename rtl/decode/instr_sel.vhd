-------------------------------------------------------------------------------
-- File        : instr_sel.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : 14-bit IR Hold register + InstrSel mux: what Decode works on (q[31:18], NOP, HW-INT, IR Hold).
--               IR Hold is un-reset for Cyclone V ALM FF packing; word 2 bypasses instr_sel via q[31:0].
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
  signal ir_hold_r : instr_hdr_t;
begin

  -- Un-reset 14-bit IR Hold register (only UseHold/Valid FFs need reset)
  ir_hold_proc : process (clk)
  begin
    if rising_edge(clk) then
      if hold_en = '1' then
        ir_hold_r <= q_hdr;
      end if;
    end if;
  end process ir_hold_proc;

  with isel select
    instr_hdr <= q_hdr     when ISEL_Q,
                 NOP_HDR   when ISEL_NOP,
                 HWINT_HDR when ISEL_HWINT,
                 ir_hold_r when ISEL_HOLD,
                 NOP_HDR   when others;

end architecture rtl;
