-------------------------------------------------------------------------------
-- File        : pc_unit.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : PC register, 3-to-1 PC mux (PC+1 / q[11:0] / RedirTarget) and the +1 adder.
--               PC resets to 0; the first real PC comes from M[0] through LoadPC (pc_control).
--               The register is written only when pc_write = 1 (pc_control holds it on a stall,
--               a busy memory port, StopFetch, a vector read or halt).
--               PCSRC_Q is shared by JumpAny (JMP/CALL, predicted-taken Jcc) and LoadPC
--               (RET/RTI, reset/interrupt vector): both take q[11:0] (DESIGN_CHANGES #16).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity pc_unit is
  port (
    clk          : in  std_logic;  -- system clock (rising edge)
    rst          : in  std_logic;  -- synchronous reset, active high
    pc_write     : in  std_logic;  -- 0 = hold PC (from pc_control)
    pc_src       : in  sel2_t;     -- PCSRC_PC1 / PCSRC_Q / PCSRC_REDIR (from pc_control)
    q_target     : in  addr_t;     -- q[11:0] (JMP/CALL, predicted-taken Jcc, or LoadPC)
    redir_target : in  addr_t;     -- from branch_unit (mispredict)
    pc           : out addr_t;     -- current PC = fetch address (to addr_sel, IF/ID PC-field mux)
    pc_plus1     : out addr_t      -- PC + 1 (to IF/ID PC-field mux)
  );
end entity pc_unit;

architecture rtl of pc_unit is
  signal pc_r     : addr_t;   -- name used by wave.do: keep it
  signal pc_inc   : addr_t;
  signal load_en  : std_logic;
  signal load_val : addr_t;
begin

  -- Cyclone V loadable-counter structure: pc_r + 1 uses the arithmetic chain while
  -- non-sequential targets (PCSRC_Q = 01, PCSRC_REDIR = 10) ride hardware sload;
  -- PCSRC_PC1 (00) and unused (11) both select pc_inc.
  pc_inc   <= std_logic_vector(unsigned(pc_r) + 1);   -- wraps 4095 -> 0
  load_en  <= pc_src(1) xor pc_src(0);
  load_val <= redir_target when pc_src(1) = '1' else q_target;

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        pc_r <= (others => '0');
      elsif pc_write = '1' then
        if load_en = '1' then
          pc_r <= load_val;
        else
          pc_r <= pc_inc;
        end if;
      end if;
    end if;
  end process;

  pc       <= pc_r;
  pc_plus1 <= pc_inc;

end architecture rtl;
