-------------------------------------------------------------------------------
-- File        : addr_calc.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : EX2 memory address: Rs + Offset adder (12-bit) and the AddrSrc mux (Rs+Offset, SP, SP+1).
-- TODO        :
--   * 12-bit add, wraps at 4096.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity addr_calc is
  port (
    base     : in  addr_t;  -- EX1/EX2.Result[11:0]
    offset   : in  addr_t;  -- EX1/EX2.Imm[11:0]
    sp       : in  addr_t;
    sp_plus1 : in  addr_t;
    addr_src : in  sel2_t;  -- ADDR_RS_OFF / ADDR_SP / ADDR_SP1
    mem_addr : out addr_t  -- to EX2/MEM
  );
end entity addr_calc;

architecture rtl of addr_calc is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
