-------------------------------------------------------------------------------
-- File        : id_ex1_reg.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : ID/EX1 register: 117 bits (118 with Pred).
--               ctrl 20 · pc_field 12 · data1 32 · data2 32 (RF Rs2 or full 32-bit q) · imm12 12 · rdst/rs1/rs2 9 (+ pred 1).
--               rst/flush clear ONLY ctrl and pred; data/address/reg-index fields are un-reset for Cyclone V ALM FF packing.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity id_ex1_reg is
  generic (
    DYN_PRED : boolean := true
  );
  port (
    clk         : in  std_logic;  -- system clock (rising edge)
    rst         : in  std_logic;  -- synchronous reset, active high
    flush       : in  std_logic;  -- mispredict: load CTRL_NOP
    ctrl_in     : in  ctrl_t;     -- 20-bit control word after the bubble mux
    pred_in     : in  std_logic;  -- '0' in static build
    pc_field_in : in  addr_t;
    data1_in    : in  word_t;
    data2_in    : in  word_t;     -- RF Data2, or full 32-bit q when alu_src = 1
    imm12_in    : in  addr_t;     -- q[11:0] (for LDD/STD offset and Jcc target in EX2)
    rdst_in     : in  reg_t;      -- after the Rdst mux
    rs1_in      : in  reg_t;
    rs2_in      : in  reg_t;
    ctrl        : out ctrl_t;
    pred        : out std_logic;
    pc_field    : out addr_t;
    data1       : out word_t;
    data2       : out word_t;
    imm12       : out addr_t;
    rdst        : out reg_t;
    rs1         : out reg_t;
    rs2         : out reg_t
  );
end entity id_ex1_reg;

architecture rtl of id_ex1_reg is
  signal ctrl_r : ctrl_t;
  signal pred_r : std_logic;
begin

  -- Only control and branch-prediction FFs are cleared on rst/flush
  ctrl_proc : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' or flush = '1' then
        ctrl_r <= CTRL_NOP;
        pred_r <= '0';
      else
        ctrl_r <= ctrl_in;
        pred_r <= pred_in;
      end if;
    end if;
  end process ctrl_proc;

  -- Un-reset data/address/index FFs for clean Cyclone V ALM packing
  data_proc : process (clk)
  begin
    if rising_edge(clk) then
      pc_field <= pc_field_in;
      data1    <= data1_in;
      data2    <= data2_in;
      imm12    <= imm12_in;
      rdst     <= rdst_in;
      rs1      <= rs1_in;
      rs2      <= rs2_in;
    end if;
  end process data_proc;

  ctrl <= ctrl_r;
  pred <= pred_r when DYN_PRED else '0';

end architecture rtl;
