-------------------------------------------------------------------------------
-- File        : ex2_mem_reg.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : EX2/MEM register: 99 bits. Never flushed (EX2 is past the branch).
-- TODO        :
--   * Plain register, reset clears the control part.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ex2_mem_reg is
  port (
    clk         : in  std_logic;  -- system clock (rising edge)
    rst         : in  std_logic;  -- synchronous reset, active high
    mem_ctrl_in : in  mem_ctrl_t;
    wb_ctrl_in  : in  wb_ctrl_t;
    pc_field_in : in  addr_t;
    result_in   : in  word_t;
    data2_in    : in  word_t;
    mem_addr_in : in  addr_t;
    rdst_in     : in  reg_t;
    mem_ctrl    : out mem_ctrl_t;
    wb_ctrl     : out wb_ctrl_t;
    pc_field    : out addr_t;
    result      : out word_t;
    data2       : out word_t;
    mem_addr    : out addr_t;
    rdst        : out reg_t
  );
end entity ex2_mem_reg;

architecture rtl of ex2_mem_reg is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
