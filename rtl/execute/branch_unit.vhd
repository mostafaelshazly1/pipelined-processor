-------------------------------------------------------------------------------
-- File        : branch_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Branch unit (EX2): resolves JZ/JN/JC, makes Mispredict, RedirTarget, ClrFlag and the BHT update.
-- TODO        :
--   * actual = flags(cond).
--   * mispredict = is_jcc and (actual xor pred).
--   * redir_target = pred ? pc_field : imm12.
--   * clr_flag: one-hot of cond when is_jcc and actual.
--   * bht_upd_*: en = is_jcc, idx = pc_field(3 downto 0), taken = actual.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity branch_unit is
  port (
    is_jcc        : in  std_logic;
    cond          : in  sel2_t;  -- COND_Z / N / C
    pred          : in  std_logic;  -- EX1/EX2 Pred (0 if static)
    flags         : in  flags_t;  -- from ccr_unit
    pc_field      : in  addr_t;  -- fall-through address
    imm12         : in  addr_t;  -- target
    mispredict    : out std_logic;  -- also the Flush signal
    redir_target  : out addr_t;
    clr_flag      : out flags_t;
    bht_upd_en    : out std_logic;
    bht_upd_idx   : out bhtidx_t;
    bht_upd_taken : out std_logic
  );
end entity branch_unit;

architecture rtl of branch_unit is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
