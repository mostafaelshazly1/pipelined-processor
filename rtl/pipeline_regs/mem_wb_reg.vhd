-------------------------------------------------------------------------------
-- File        : mem_wb_reg.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : DONE
-- Description : MEM/WB register: 41 bits. Load data is NOT stored here (it is on q in WB).
--               wb_ctrl 4 ? mtor 1 (from EX2/MEM.mem_read) ? result 32 ? rdst 3 ? int_idx 1.
--               Synchronous reset clears wb_ctrl, mtor and the forwarded result.
--               rdst and int_idx have no reset.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity mem_wb_reg is
  port (
    clk        : in  std_logic;  -- system clock (rising edge)
    rst        : in  std_logic;  -- synchronous reset, active high
    wb_ctrl_in : in  wb_ctrl_t;  -- 4 bits
    mtor_in    : in  std_logic;  -- EX2/MEM.mem_ctrl.mem_read
    result_in  : in  word_t;
    rdst_in    : in  reg_t;
    int_idx_in : in  std_logic;  -- EX2/MEM.int_idx
    wb_ctrl    : out wb_ctrl_t;
    mtor       : out std_logic;
    result     : out word_t;
    rdst       : out reg_t;
    int_idx    : out std_logic
  );
end entity mem_wb_reg;

architecture rtl of mem_wb_reg is
  signal wb_ctrl_r : wb_ctrl_t;
  signal mtor_r    : std_logic;
  signal result_r  : word_t;
  signal rdst_r    : reg_t;
  signal int_idx_r : std_logic;
begin

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        wb_ctrl_r <= WB_NOP;
        mtor_r    <= '0';
      else
        wb_ctrl_r <= wb_ctrl_in;
        mtor_r    <= mtor_in;
      end if;

      -- Index FFs omit reset and clock-enable so Cyclone V packs them cleanly into ALMs.
      -- Clear every forwarding tap so a stale unknown cannot poison a packed DSP input.
      if rst = '1' then
        result_r <= (others => '0');
      else
        result_r <= result_in;
      end if;
      rdst_r    <= rdst_in;
      int_idx_r <= int_idx_in;
    end if;
  end process;

  wb_ctrl <= wb_ctrl_r;
  mtor    <= mtor_r;
  result  <= result_r;
  rdst    <= rdst_r;
  int_idx <= int_idx_r;

end architecture rtl;

