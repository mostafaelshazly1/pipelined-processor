-------------------------------------------------------------------------------
-- File        : addr_calc.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : EX2 memory address: Rs + Offset adder (12-bit, wraps at 4096) and a 3-to-1 mux
--               controlled directly by sp_op:
--                 SPOP_KEEP -> base + offset (LDD, STD)
--                 SPOP_DEC  -> sp            (PUSH, CALL, INT, HW-INT)
--                 SPOP_INC  -> sp_next       (POP, RET, RTI: sp_next = sp + 1)
--               The offset is the low 12 bits of the sign-extended word 2, so a negative
--               offset works through the wrap-around.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity addr_calc is
  port (
    base     : in  addr_t;  -- EX1/EX2.pc_or_base (FwdA[11:0] for LDD/STD)
    offset   : in  addr_t;  -- EX1/EX2.imm12
    sp       : in  addr_t;  -- from sp_unit
    sp_next  : in  addr_t;  -- from sp_unit (SP + 1 during SPOP_INC)
    sp_op    : in  sel2_t;  -- EX1/EX2.ex2_ctrl.sp_op (SPOP_KEEP / SPOP_DEC / SPOP_INC)
    mem_addr : out addr_t   -- to EX2/MEM
  );
end entity addr_calc;

architecture rtl of addr_calc is
  signal sum : addr_t;
begin

  sum <= std_logic_vector(unsigned(base) + unsigned(offset));

  mem_addr <= sp      when sp_op = SPOP_DEC else
              sp_next when sp_op = SPOP_INC else
              sum;

end architecture rtl;
