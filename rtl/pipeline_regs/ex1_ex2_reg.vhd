-------------------------------------------------------------------------------
-- File        : ex1_ex2_reg.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : EX1/EX2 register: 71 bits (72 with Pred).
--               ctrl 12 (ex2 6, mem 2, wb 4) · pc_or_base 12 · result 32 · imm12 12 · rdst 3 (+ pred 1).
--               No Data2 register: PUSH/STD pass FwdB through result (ALU_PASSB); LDD/STD pass FwdA[11:0] through pc_or_base.
-- TODO        :
--   * flush/rst loads EX2_NOP / MEM_NOP / WB_NOP (and pred <= '0').
--   * Area rule (Cyclone V ALMs): do NOT reset or flush data/address/rdst fields.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ex1_ex2_reg is
  port (
    clk           : in  std_logic;   -- system clock (rising edge)
    rst           : in  std_logic;   -- synchronous reset, active high
    flush         : in  std_logic;
    ex2_ctrl_in   : in  ex2_ctrl_t;  -- 6 bits
    mem_ctrl_in   : in  mem_ctrl_t;  -- 2 bits
    wb_ctrl_in    : in  wb_ctrl_t;   -- 4 bits
    pred_in       : in  std_logic;   -- '0' in static build
    pc_or_base_in : in  addr_t;      -- FwdA[11:0] for LDD/STD, else ID/EX1.pc_field
    result_in     : in  word_t;      -- ALU result (holds store data for PUSH/STD via ALU_PASSB)
    imm12_in      : in  addr_t;      -- LDD/STD offset or Jcc target
    rdst_in       : in  reg_t;
    ex2_ctrl      : out ex2_ctrl_t;
    mem_ctrl      : out mem_ctrl_t;
    wb_ctrl       : out wb_ctrl_t;
    pred          : out std_logic;
    pc_or_base    : out addr_t;
    result        : out word_t;
    imm12         : out addr_t;
    rdst          : out reg_t
  );
end entity ex1_ex2_reg;

architecture rtl of ex1_ex2_reg is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
