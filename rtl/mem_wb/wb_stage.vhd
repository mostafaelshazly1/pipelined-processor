-------------------------------------------------------------------------------
-- File        : wb_stage.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : WB stage: MtoR mux (Result or memory q), register write, OUT.PORT register, LoadPC / VecRead requests.
-- TODO        :
--   * wb_data <= q when mtor = '1' else result.
--   * reg_write <= wb_ctrl.reg_write; wr_addr <= rdst.
--   * is_ret_load <= wb_ctrl.is_ret_load; is_int_vec <= wb_ctrl.is_int_vec; int_idx <= int_idx_in.
--   * OUT.PORT is a register written when wb_ctrl.out_en = 1. Synchronous reset to 0.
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
    mtor        : in  std_logic;  -- MEM/WB.mtor (latched from EX2/MEM.mem_ctrl.mem_read)
    int_idx_in  : in  std_logic;  -- MEM/WB.int_idx (saved from EX1/EX2.result(0) for INT)
    result      : in  word_t;
    rdst        : in  reg_t;
    q           : in  word_t;     -- memory output: load data is valid in WB
    wb_data     : out word_t;     -- to register file AND forwarding tap 3
    reg_write   : out std_logic;
    wr_addr     : out reg_t;
    out_port    : out word_t;     -- OUT.PORT register
    is_ret_load : out std_logic;
    is_int_vec  : out std_logic;
    int_idx     : out std_logic   -- INT index (to vector_addr)
  );
end entity wb_stage;

architecture rtl of wb_stage is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
