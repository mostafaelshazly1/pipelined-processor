-------------------------------------------------------------------------------
-- File        : branch_unit.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Branch unit (EX2): resolves JZ/JN/JC, makes Mispredict, RedirTarget, ClrFlag and the BHT update.
--               actual     = the flag selected by jcc_op (JCC_NONE: '0').
--               mispredict = is_jcc and (actual xor pred); it is also the Flush signal.
--               redir_target = pc_or_base (fall-through) when pred = '1', else imm12 (target).
--                 In the static build pred = '0', so Quartus drops the mux.
--               clr_flag   = one-hot of the tested flag when the branch is taken.
--               BHT update : en = is_jcc, idx = pc_or_base(3 downto 0), taken = actual.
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
  signal is_jcc : std_logic;
  signal actual : std_logic;
begin

  is_jcc <= '0' when jcc_op = JCC_NONE else '1';

  -- the tested flag; defaults to '0' so a non-branch is "not taken"
  actual <= flags(FLAG_Z) when jcc_op = JCC_Z else
            flags(FLAG_N) when jcc_op = JCC_N else
            flags(FLAG_C) when jcc_op = JCC_C else
            '0';

  mispredict   <= is_jcc and (actual xor pred);
  redir_target <= pc_or_base when pred = '1' else imm12;

  clr_flag(FLAG_Z) <= actual when jcc_op = JCC_Z else '0';
  clr_flag(FLAG_N) <= actual when jcc_op = JCC_N else '0';
  clr_flag(FLAG_C) <= actual when jcc_op = JCC_C else '0';

  bht_upd_en    <= is_jcc;
  bht_upd_idx   <= pc_or_base(3 downto 0);
  bht_upd_taken <= actual;

end architecture rtl;
