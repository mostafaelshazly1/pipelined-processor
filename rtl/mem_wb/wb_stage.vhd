-------------------------------------------------------------------------------
-- File        : wb_stage.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : WB stage: MtoR mux (Result or memory q), register write, OUT.PORT register, LoadPC / VecRead requests.
-- TODO        :
--   * OUT.PORT is a register written when out_en = 1. Reset to 0.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity wb_stage is
  port (
    clk         : in  std_logic;  -- system clock (rising edge)
    rst         : in  std_logic;  -- synchronous reset, active high
    wb_ctrl     : in  wb_ctrl_t;  -- MEM/WB
    result      : in  word_t;
    rdst        : in  reg_t;
    q           : in  word_t;  -- memory output: load data is valid in WB
    wb_data     : out word_t;  -- to register file AND forwarding tap 3
    reg_write   : out std_logic;
    wr_addr     : out reg_t;
    out_port    : out word_t;  -- OUT.PORT register
    is_ret_load : out std_logic;
    is_int_vec  : out std_logic;
    int_idx     : out std_logic  -- Result[0] (INT index)
  );
end entity wb_stage;

architecture rtl of wb_stage is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
