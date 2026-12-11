-------------------------------------------------------------------------------
-- File        : addr_calc.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : EX2 memory address: Rs + Offset adder (12-bit) and 3-to-1 mux controlled directly by sp_op.
-- TODO        :
--   * 12-bit add (base + offset), wraps at 4096.
--   * Mux selected by sp_op (replaces separate addr_src signal):
--       SPOP_KEEP -> base + offset (LDD, STD)
--       SPOP_DEC  -> sp            (PUSH, CALL, INT, HW-INT)
--       SPOP_INC  -> sp_next       (POP, RET, RTI: sp_next = sp + 1)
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
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
