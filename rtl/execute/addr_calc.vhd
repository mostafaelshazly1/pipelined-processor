-------------------------------------------------------------------------------
-- File        : addr_calc.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : The ONE 12-bit adder of EX2 (wraps at 4096), shared by the memory address
--               and the SP update (DESIGN_CHANGES #23). Each EX2 instruction needs only one
--               of the two sums, so sp_op selects the operands:
--                 sp_op      sum               mem_addr        SP after the edge (sp_unit)
--                 SPOP_KEEP  base + offset     sum             unchanged   (LDD, STD)
--                 SPOP_DEC   sp + 0xFFF (-1)   sp              sum         (PUSH, CALL, INT, HW-INT)
--                 SPOP_INC   sp + 1            sum             sum         (POP, RET, RTI)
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
    sp       : in  addr_t;  -- from sp_unit (current SP)
    sp_op    : in  sel2_t;  -- EX1/EX2.ex2_ctrl.sp_op (SPOP_KEEP / SPOP_DEC / SPOP_INC)
    mem_addr : out addr_t;  -- to EX2/MEM
    sp_sum   : out addr_t   -- to sp_unit: SP + 1 on SPOP_INC, SP - 1 on SPOP_DEC
  );
end entity addr_calc;

architecture rtl of addr_calc is
  signal opa, opb, sum : addr_t;
begin

  opa <= base   when sp_op = SPOP_KEEP else sp;
  opb <= offset when sp_op = SPOP_KEEP else
         std_logic_vector(to_unsigned(1, ADDR_W)) when sp_op = SPOP_INC else
         (others => '1');                                  -- -1 for SPOP_DEC

  sum <= std_logic_vector(unsigned(opa) + unsigned(opb));

  mem_addr <= sp when sp_op = SPOP_DEC else sum;
  sp_sum   <= sum;

end architecture rtl;
