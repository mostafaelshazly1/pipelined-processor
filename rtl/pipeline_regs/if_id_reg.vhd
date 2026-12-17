-------------------------------------------------------------------------------
-- File        : if_id_reg.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : IF/ID register: 14 bits (PC field 12, Valid, IntInj). The instruction itself
--               is the memory output q (synchronous read), so it is not stored here.
--               flush has priority over en: it clears Valid and IntInj (a bubble).
--               Area rule (Cyclone V ALMs): only Valid and IntInj are reset/flushed; pc_field
--               has no reset (a bubble's PC field is never used).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity if_id_reg is
  port (
    clk         : in  std_logic;  -- system clock (rising edge)
    rst         : in  std_logic;  -- synchronous reset, active high
    en          : in  std_logic;  -- 0 = hold (stall: load-use or SWAP-A)
    flush       : in  std_logic;  -- mispredict: Valid <= 0, IntInj <= 0
    pc_field_in : in  addr_t;     -- PC+1, or PC when injecting
    valid_in    : in  std_logic;  -- fetch_valid from pc_control
    int_inj_in  : in  std_logic;  -- from int_reset_halt
    pc_field    : out addr_t;
    valid       : out std_logic;
    int_inj     : out std_logic
  );
end entity if_id_reg;

architecture rtl of if_id_reg is
  signal valid_r   : std_logic;
  signal int_inj_r : std_logic;
  signal pc_field_r : addr_t;
begin

  -- control FFs: reset and flush give a bubble
  ctrl_proc : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' or flush = '1' then
        valid_r   <= '0';
        int_inj_r <= '0';
      elsif en = '1' then
        valid_r   <= valid_in;
        int_inj_r <= int_inj_in;
      end if;
    end if;
  end process ctrl_proc;

  -- data FFs: no reset, no flush
  data_proc : process (clk)
  begin
    if rising_edge(clk) then
      if en = '1' then
        pc_field_r <= pc_field_in;
      end if;
    end if;
  end process data_proc;

  pc_field <= pc_field_r;
  valid    <= valid_r;
  int_inj  <= int_inj_r;

end architecture rtl;
