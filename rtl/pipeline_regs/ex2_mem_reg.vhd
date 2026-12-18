-------------------------------------------------------------------------------
-- File        : ex2_mem_reg.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : EX2/MEM pipeline register: 54 bits.
--               ctrl 6 (mem 2 + wb 4) | result 32 | mem_addr 12 | rdst 3 | int_idx 1.
--               rst clears ONLY the control fields; the data fields (result, mem_addr,
--               rdst, int_idx) are never reset. EX2 is never flushed or stalled, so there
--               is no flush input and the register loads on every clock edge.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ex2_mem_reg is
  port (
    clk         : in  std_logic;  -- system clock (rising edge)
    rst         : in  std_logic;  -- synchronous reset, active high
    zero_hi     : in  std_logic := '0'; -- synchronous clear for result[31:12] (StoreSel zero-ext via FF sclr)
    mem_ctrl_in : in  mem_ctrl_t; -- from EX1/EX2
    wb_ctrl_in  : in  wb_ctrl_t;
    result_in   : in  word_t;     -- ALU result, store data, or zero-ext pc_or_base (after EX2 StoreSel)
    mem_addr_in : in  addr_t;     -- from addr_calc
    rdst_in     : in  reg_t;
    int_idx_in  : in  std_logic;  -- EX1/EX2.Result(0): INT index
    mem_ctrl    : out mem_ctrl_t;
    wb_ctrl     : out wb_ctrl_t;
    result      : out word_t;
    mem_addr    : out addr_t;
    rdst        : out reg_t;
    int_idx     : out std_logic
  );
end entity ex2_mem_reg;

architecture rtl of ex2_mem_reg is
  signal mem_ctrl_r : mem_ctrl_t;
  signal wb_ctrl_r  : wb_ctrl_t;
begin

  ctrl_proc : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        mem_ctrl_r <= MEM_NOP;
        wb_ctrl_r  <= WB_NOP;
      else
        mem_ctrl_r <= mem_ctrl_in;
        wb_ctrl_r  <= wb_ctrl_in;
      end if;
    end if;
  end process ctrl_proc;

  data_proc : process (clk)
  begin
    if rising_edge(clk) then
      if zero_hi = '1' then
        result(DATA_W-1 downto ADDR_W) <= (others => '0');
      else
        result(DATA_W-1 downto ADDR_W) <= result_in(DATA_W-1 downto ADDR_W);
      end if;
      result(ADDR_W-1 downto 0) <= result_in(ADDR_W-1 downto 0);
      mem_addr <= mem_addr_in;
      rdst     <= rdst_in;
      int_idx  <= int_idx_in;
    end if;
  end process data_proc;

  mem_ctrl <= mem_ctrl_r;
  wb_ctrl  <= wb_ctrl_r;

end architecture rtl;
