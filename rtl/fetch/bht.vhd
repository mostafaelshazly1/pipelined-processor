-------------------------------------------------------------------------------
-- File        : bht.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : BONUS: 16-entry table of 2-bit saturating counters (reset 01). Read with PC[3:0], updated from EX2.
-- TODO        :
--   * Wrap everything in "if DYN_PRED generate": when false, pred_t = 0 and no flip-flops are made.
--   * Counter: taken -> +1 (max 11), not taken -> -1 (min 00).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity bht is
  generic (
    DYN_PRED : boolean := false
  );
  port (
    clk       : in  std_logic;  -- system clock (rising edge)
    rst       : in  std_logic;  -- synchronous reset, active high
    rd_idx    : in  bhtidx_t;  -- PC[3:0]
    upd_en    : in  std_logic;  -- IsJcc in EX2
    upd_idx   : in  bhtidx_t;  -- EX1/EX2.PC field[3:0]
    upd_taken : in  std_logic;  -- Actual
    pred_t    : out std_logic  -- counter bit 1; always 0 when DYN_PRED = false
  );
end entity bht;

architecture rtl of bht is
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
