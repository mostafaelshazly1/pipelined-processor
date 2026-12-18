-------------------------------------------------------------------------------
-- File        : ex1_ex2_reg.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : EX1/EX2 pipeline register: 71 bits (72 with Pred).
--               ctrl 12 (ex2 6 + mem 2 + wb 4) | pc_or_base 12 | result 32 | imm12 12 | rdst 3 (+ pred).
--               rst or flush clears the control fields and pred (a bubble).
--               rst also clears the result used by the forwarding multipliers.
--               EX1/EX2 never stalls: it loads on every clock edge.
--               DYN_PRED = false: pred is constant '0' (the FF is removed).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity ex1_ex2_reg is
  generic (
    DYN_PRED : boolean := true
  );
  port (
    clk           : in  std_logic;  -- system clock (rising edge)
    rst           : in  std_logic;  -- synchronous reset, active high
    flush         : in  std_logic;  -- mispredict: turn the EX1 instruction into a bubble
    ex2_ctrl_in   : in  ex2_ctrl_t; -- from ID/EX1
    mem_ctrl_in   : in  mem_ctrl_t;
    wb_ctrl_in    : in  wb_ctrl_t;
    pred_in       : in  std_logic;
    pc_or_base_in : in  addr_t;     -- EX1 pc_or_base mux (FwdA[11:0] for LDD/STD, else PC field)
    result_in     : in  word_t;     -- ALU result (store data for PUSH/STD via ALU_PASSB)
    imm12_in      : in  addr_t;
    rdst_in       : in  reg_t;
    ex2_ctrl      : out ex2_ctrl_t;
    mem_ctrl      : out mem_ctrl_t;
    wb_ctrl       : out wb_ctrl_t;
    pred          : out std_logic;
    pc_or_base    : out addr_t;
    result        : out word_t;
    imm12         : out addr_t;
    rdst          : out reg_t
  );
end entity ex1_ex2_reg;

architecture rtl of ex1_ex2_reg is
  signal ex2_ctrl_r : ex2_ctrl_t;
  signal mem_ctrl_r : mem_ctrl_t;
  signal wb_ctrl_r  : wb_ctrl_t;
  signal pred_r     : std_logic;
begin

  -- control / valid / pred: reset or flush gives a bubble
  ctrl_proc : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' or flush = '1' then
        ex2_ctrl_r <= EX2_NOP;
        mem_ctrl_r <= MEM_NOP;
        wb_ctrl_r  <= WB_NOP;
        pred_r     <= '0';
      else
        ex2_ctrl_r <= ex2_ctrl_in;
        mem_ctrl_r <= mem_ctrl_in;
        wb_ctrl_r  <= wb_ctrl_in;
        pred_r     <= pred_in;
      end if;
    end if;
  end process ctrl_proc;

  -- Only the forwarded result is reset.
  data_proc : process (clk)
  begin
    if rising_edge(clk) then
      pc_or_base <= pc_or_base_in;
      -- Clear every forwarding tap so a stale unknown cannot poison a packed DSP input.
      if rst = '1' then
        result <= (others => '0');
      else
        result <= result_in;
      end if;
      imm12      <= imm12_in;
      rdst       <= rdst_in;
    end if;
  end process data_proc;

  ex2_ctrl <= ex2_ctrl_r;
  mem_ctrl <= mem_ctrl_r;
  wb_ctrl  <= wb_ctrl_r;
  pred     <= pred_r when DYN_PRED else '0';

end architecture rtl;

