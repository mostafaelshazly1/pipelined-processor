-------------------------------------------------------------------------------
-- File        : forwarding_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Forwarding unit: picks the newest value for operands A and B.
--               Priority: EX1/EX2 > EX2/MEM > MEM/WB > register file.
--               A stage is used only if its reg_write = '1' and its Rdst matches.
--               R0 is a normal writable register (not excluded).
--               SwapB = 1 skips EX1/EX2 (it holds SWAP-A, the NEW value; SWAP-B needs the old one).
--               AluSrc = 1 forces fwd_b = FWD_RF (ID/EX1.Data2 holds the 32-bit Imm from Decode).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity forwarding_unit is
  port (
    rs1             : in  reg_t;      -- ID/EX1.Rs1
    rs2             : in  reg_t;      -- ID/EX1.Rs2
    alu_src         : in  std_logic;  -- ID/EX1.ctrl.ex1.alu_src: 1 = Data2 holds Imm, force fwd_b = FWD_RF
    swap_b          : in  std_logic;  -- ID/EX1.ctrl.ex1.swap_b
    exex_rdst       : in  reg_t;
    exex_reg_write  : in  std_logic;
    exmem_rdst      : in  reg_t;
    exmem_reg_write : in  std_logic;
    memwb_rdst      : in  reg_t;
    memwb_reg_write : in  std_logic;
    fwd_a           : out sel2_t;     -- FWD_RF / FWD_EXEX / FWD_EXMEM / FWD_WB
    fwd_b           : out sel2_t
  );
end entity forwarding_unit;

architecture rtl of forwarding_unit is
  signal exex_ok  : std_logic;
  signal eq1_a    : std_logic;
  signal eq2_a    : std_logic;
  signal eq3_a    : std_logic;
  signal eq1_b    : std_logic;
  signal eq2_b    : std_logic;
  signal eq3_b    : std_logic;
  attribute keep : boolean;
  attribute keep of eq1_a : signal is true;
  attribute keep of eq2_a : signal is true;
  attribute keep of eq3_a : signal is true;
  attribute keep of eq1_b : signal is true;
  attribute keep of eq2_b : signal is true;
  attribute keep of eq3_b : signal is true;
begin

  exex_ok <= exex_reg_write and not swap_b;

  eq1_a <= '1' when exex_rdst  = rs1 else '0';
  eq2_a <= '1' when exmem_rdst = rs1 else '0';
  eq3_a <= '1' when memwb_rdst = rs1 else '0';

  eq1_b <= '1' when exex_rdst  = rs2 else '0';
  eq2_b <= '1' when exmem_rdst = rs2 else '0';
  eq3_b <= '1' when memwb_rdst = rs2 else '0';

  fwd_a <= FWD_EXEX  when exex_ok = '1'         and eq1_a = '1' else
           FWD_EXMEM when exmem_reg_write = '1' and eq2_a = '1' else
           FWD_WB    when memwb_reg_write = '1' and eq3_a = '1' else
           FWD_RF;

  fwd_b <= FWD_RF    when alu_src = '1'                       else
           FWD_EXEX  when exex_ok = '1'         and eq1_b = '1' else
           FWD_EXMEM when exmem_reg_write = '1' and eq2_b = '1' else
           FWD_WB    when memwb_reg_write = '1' and eq3_b = '1' else
           FWD_RF;

end architecture rtl;
