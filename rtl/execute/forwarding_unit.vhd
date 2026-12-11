-------------------------------------------------------------------------------
-- File        : forwarding_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Forwarding unit: picks the newest value for operands A and B. SwapB = 1 skips EX1/EX2.
-- TODO        :
--   * Priority: EX1/EX2 > EX2/MEM > MEM/WB > register file (newest wins).
--   * When swap_b = 1, never pick FWD_EXEX (it holds SWAP-A, the NEW value).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity forwarding_unit is
  port (
    rs1             : in  reg_t;  -- ID/EX1.Rs1
    rs2             : in  reg_t;  -- ID/EX1.Rs2
    swap_b          : in  std_logic;  -- ID/EX1 SwapB
    exex_rdst       : in  reg_t;
    exex_reg_write  : in  std_logic;
    exmem_rdst      : in  reg_t;
    exmem_reg_write : in  std_logic;
    memwb_rdst      : in  reg_t;
    memwb_reg_write : in  std_logic;
    fwd_a           : out sel2_t;  -- FWD_RF / FWD_EXEX / FWD_EXMEM / FWD_WB
    fwd_b           : out sel2_t
  );
end entity forwarding_unit;

architecture rtl of forwarding_unit is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
