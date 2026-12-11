-------------------------------------------------------------------------------
-- File        : pc_unit.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : PC register, PC mux and the +1 adder.
-- TODO        :
--   * Name the register signal "pc_r" (wave.do shows /processor_tb/dut/u_pc/pc_r).
--   * On reset PC = 0; the first real PC comes from M[0] through LoadPC (pc_control handles it).
--   * Write only when pc_write = 1.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity pc_unit is
  port (
    clk          : in  std_logic;  -- system clock (rising edge)
    rst          : in  std_logic;  -- synchronous reset, active high
    pc_write     : in  std_logic;  -- 0 = hold PC
    pc_src       : in  sel2_t;  -- PCSRC_PC1 / JUMP / REDIR / LOAD
    jtarget      : in  addr_t;  -- q[11:0] (word 2 of JMP/CALL, or predicted-taken Jcc)
    redir_target : in  addr_t;  -- from branch_unit (mispredict)
    load_value   : in  addr_t;  -- q[11:0] for LoadPC (RET/RTI/vector)
    pc           : out addr_t;  -- current PC = fetch address
    pc_plus1     : out addr_t  -- PC + 1
  );
end entity pc_unit;

architecture rtl of pc_unit is
  signal pc_r : addr_t;   -- name used by wave.do: keep it
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
