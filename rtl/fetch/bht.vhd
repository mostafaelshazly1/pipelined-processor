-------------------------------------------------------------------------------
-- File        : bht.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : BONUS: 16-entry table of 2-bit saturating counters (reset 01, weakly not
--               taken). Read with PC[3:0] (the PC in the ImmWait cycle = the address after
--               word 2, the same value as the Jcc's PC field), updated from EX2 with
--               EX1/EX2.pc_or_base[3:0]. Prediction = counter bit 1.
--               Taken -> +1 (max 11), not taken -> -1 (min 00).
--               DYN_PRED = false (the ranked static build): pred_t = '0' and no flip-flops
--               are generated at all.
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
    rd_idx    : in  bhtidx_t;   -- PC[3:0]
    upd_en    : in  std_logic;  -- IsJcc in EX2 (from branch_unit)
    upd_idx   : in  bhtidx_t;   -- EX1/EX2.pc_or_base[3:0] (from branch_unit)
    upd_taken : in  std_logic;  -- Actual (from branch_unit)
    pred_t    : out std_logic   -- counter bit 1; always 0 when DYN_PRED = false
  );
end entity bht;

architecture rtl of bht is
begin

  gen_dyn : if DYN_PRED generate
    type cnt_array_t is array (0 to 15) of unsigned(1 downto 0);
    signal cnt : cnt_array_t;
  begin
    process (clk)
      variable c : unsigned(1 downto 0);
    begin
      if rising_edge(clk) then
        if rst = '1' then
          cnt <= (others => "01");
        elsif upd_en = '1' then
          c := cnt(to_integer(unsigned(upd_idx)));
          if upd_taken = '1' then
            if c /= "11" then
              cnt(to_integer(unsigned(upd_idx))) <= c + 1;
            end if;
          else
            if c /= "00" then
              cnt(to_integer(unsigned(upd_idx))) <= c - 1;
            end if;
          end if;
        end if;
      end if;
    end process;

    pred_t <= cnt(to_integer(unsigned(rd_idx)))(1);
  end generate gen_dyn;

  gen_static : if not DYN_PRED generate
    pred_t <= '0';
  end generate gen_static;

end architecture rtl;
