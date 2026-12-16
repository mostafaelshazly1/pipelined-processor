-------------------------------------------------------------------------------
-- File        : sp_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Stack pointer: 12-bit register, reset 4095, ONE 12-bit adder (+1 / -1), read and written only in EX2.
--               The adder always computes sp_r + delta, where delta = +1 (SPOP_INC) or -1 = 0xFFF (otherwise),
--               so sp_next is SP + 1 on SPOP_INC (the pop address) and SP - 1 on SPOP_DEC.
--               SPWrite = (sp_op /= SPOP_KEEP): sp_r <= sp_next on the rising edge.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity sp_unit is
  port (
    clk     : in  std_logic;  -- system clock (rising edge)
    rst     : in  std_logic;  -- synchronous reset, active high
    sp_op   : in  sel2_t;     -- SPOP_KEEP / SPOP_DEC / SPOP_INC
    sp      : out addr_t;     -- current SP (push address)
    sp_next : out addr_t      -- SP + 1 on SPOP_INC (pop address), SP - 1 on SPOP_DEC
  );
end entity sp_unit;

architecture rtl of sp_unit is
  signal sp_r      : addr_t;   -- name used by wave.do: keep it
  signal delta     : addr_t;
  signal sp_next_i : addr_t;
begin

  -- +1 for a pop, -1 (all ones, wraps at 4096) otherwise: one adder, no second subtractor.
  delta     <= std_logic_vector(to_unsigned(1, ADDR_W)) when sp_op = SPOP_INC
               else (others => '1');
  sp_next_i <= std_logic_vector(unsigned(sp_r) + unsigned(delta));

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        sp_r <= SP_RESET;
      elsif sp_op /= SPOP_KEEP then
        sp_r <= sp_next_i;
      end if;
    end if;
  end process;

  sp      <= sp_r;
  sp_next <= sp_next_i;

end architecture rtl;
