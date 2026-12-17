-------------------------------------------------------------------------------
-- File        : sp_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Stack pointer: 12-bit register, reset 4095, read and written only in EX2.
--               It has NO adder of its own (DESIGN_CHANGES #23): the next value sp_sum comes
--               from the one 12-bit adder in addr_calc, which computes SP + 1 on SPOP_INC
--               and SP - 1 on SPOP_DEC. The register breaks the loop sp_r -> adder -> sp_r.
--               SPWrite = (sp_op /= SPOP_KEEP): sp_r <= sp_sum on the rising edge; reset wins.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity sp_unit is
  port (
    clk    : in  std_logic;  -- system clock (rising edge)
    rst    : in  std_logic;  -- synchronous reset, active high
    sp_op  : in  sel2_t;     -- SPOP_KEEP / SPOP_DEC / SPOP_INC
    sp_sum : in  addr_t;     -- from addr_calc: SP + 1 on SPOP_INC, SP - 1 on SPOP_DEC
    sp     : out addr_t      -- current SP (push address, adder input)
  );
end entity sp_unit;

architecture rtl of sp_unit is
  signal sp_r : addr_t;   -- name used by wave.do: keep it
begin

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        sp_r <= SP_RESET;
      elsif sp_op /= SPOP_KEEP then
        sp_r <= sp_sum;
      end if;
      -- Simulation only (ignored by synthesis): "11" (or a metavalue) is not a valid SP
      -- operation. No decoded opcode produces it (unused opcodes are a NOP, #24), so this
      -- guards against a future control-word bug.
      assert rst = '1' or sp_op = SPOP_KEEP or sp_op = SPOP_DEC or sp_op = SPOP_INC
        report "sp_unit: invalid sp_op in EX2" severity warning;
    end if;
  end process;

  sp <= sp_r;

end architecture rtl;
