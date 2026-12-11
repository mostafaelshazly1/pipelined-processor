-------------------------------------------------------------------------------
-- File        : id_ex1_reg.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : ID/EX1 register: 130 bits (131 with Pred).
-- TODO        :
--   * Only the control part must be cleared on flush/reset; data fields may keep garbage.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity id_ex1_reg is
  port (
    clk         : in  std_logic;  -- system clock (rising edge)
    rst         : in  std_logic;  -- synchronous reset, active high
    flush       : in  std_logic;  -- mispredict: load CTRL_NOP
    ctrl_in     : in  ctrl_t;  -- after the bubble mux
    pred_in     : in  std_logic;
    pc_field_in : in  addr_t;
    data1_in    : in  word_t;
    data2_in    : in  word_t;
    imm_in      : in  imm_t;  -- q[16:0]
    rdst_in     : in  reg_t;  -- after the Rdst mux
    rs1_in      : in  reg_t;
    rs2_in      : in  reg_t;
    ctrl        : out ctrl_t;
    pred        : out std_logic;
    pc_field    : out addr_t;
    data1       : out word_t;
    data2       : out word_t;
    imm         : out imm_t;
    rdst        : out reg_t;
    rs1         : out reg_t;
    rs2         : out reg_t
  );
end entity id_ex1_reg;

architecture rtl of id_ex1_reg is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
