-------------------------------------------------------------------------------
-- File        : pc_unit.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : PC register, 3-to-1 PC mux (PC+1 / q[11:0] / RedirTarget) and the +1 adder.
-- TODO        :
--   * Name the register signal "pc_r" (wave.do shows /processor_tb/dut/u_pc/pc_r).
--   * On reset PC = 0; the first real PC comes from M[0] through LoadPC (pc_control handles it).
--   * Write only when pc_write = 1.
--   * 3-to-1 mux: PCSRC_PC1 -> pc_plus1, PCSRC_Q -> q_target (Jump or LoadPC), PCSRC_REDIR -> redir_target.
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
    pc_src       : in  sel2_t;     -- PCSRC_PC1 / PCSRC_Q / PCSRC_REDIR
    q_target     : in  addr_t;     -- q[11:0] (JMP/CALL, predicted-taken Jcc, or LoadPC)
    redir_target : in  addr_t;     -- from branch_unit (mispredict)
    pc           : out addr_t;     -- current PC = fetch address
    pc_plus1     : out addr_t      -- PC + 1
  );
end entity pc_unit;

architecture rtl of pc_unit is
  signal pc_r : addr_t;   -- name used by wave.do: keep it
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
