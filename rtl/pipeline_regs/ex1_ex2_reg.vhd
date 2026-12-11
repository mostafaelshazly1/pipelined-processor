-------------------------------------------------------------------------------
-- File        : ex1_ex2_reg.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : EX1/EX2 register: 108 bits (109 with Pred).
-- TODO        :
--   * flush loads EX2_NOP / MEM_NOP / WB_NOP.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ex1_ex2_reg is
  port (
    clk         : in  std_logic;  -- system clock (rising edge)
    rst         : in  std_logic;  -- synchronous reset, active high
    flush       : in  std_logic;
    ex2_ctrl_in : in  ex2_ctrl_t;
    mem_ctrl_in : in  mem_ctrl_t;
    wb_ctrl_in  : in  wb_ctrl_t;
    pred_in     : in  std_logic;
    pc_field_in : in  addr_t;
    result_in   : in  word_t;
    data2_in    : in  word_t;  -- forwarded store data
    imm12_in    : in  addr_t;
    rdst_in     : in  reg_t;
    ex2_ctrl    : out ex2_ctrl_t;
    mem_ctrl    : out mem_ctrl_t;
    wb_ctrl     : out wb_ctrl_t;
    pred        : out std_logic;
    pc_field    : out addr_t;
    result      : out word_t;
    data2       : out word_t;
    imm12       : out addr_t;
    rdst        : out reg_t
  );
end entity ex1_ex2_reg;

architecture rtl of ex1_ex2_reg is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
