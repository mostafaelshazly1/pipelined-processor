-------------------------------------------------------------------------------
-- File        : branch_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Branch unit (EX2): resolves JZ/JN/JC, makes Mispredict, RedirTarget, ClrFlag and the BHT update.
-- TODO        :
--   * jcc_op: JCC_NONE (00) = not a branch, JCC_Z (01) = flags(FLAG_Z), JCC_N (10) = flags(FLAG_N), JCC_C (11) = flags(FLAG_C).
--   * is_jcc = (jcc_op /= JCC_NONE).
--   * mispredict = is_jcc and (actual xor pred).
--   * redir_target = pc_or_base when pred = '1' else imm12. (In static build pred = '0', so Quartus drops the mux.)
--   * clr_flag: one-hot of the tested flag when is_jcc and actual.
--   * bht_upd_*: en = is_jcc, idx = pc_or_base(3 downto 0), taken = actual.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity branch_unit is
  port (
    jcc_op        : in  sel2_t;     -- EX1/EX2.ex2_ctrl.jcc_op (JCC_NONE / Z / N / C)
    pred          : in  std_logic;  -- EX1/EX2 Pred ('0' in static build)
    flags         : in  flags_t;    -- from ccr_unit
    pc_or_base    : in  addr_t;     -- fall-through PC for Jcc (EX1/EX2.pc_or_base)
    imm12         : in  addr_t;     -- branch target (EX1/EX2.imm12)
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
