-------------------------------------------------------------------------------
-- File        : register_file.vhd
-- Owner       : Mostafa Elshazly (B) - Decode (docs/TEAM.md)
-- Status      : DONE
-- Description : Register file R0-R7 (all writable): 256 resettable flip-flops
--               (zero RAM/M10K, zero DSP), ONE synchronous write port on
--               rising_edge(clk), synchronous active-high reset.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity register_file is
  generic (
    BYPASS      : boolean := true;  -- true: same-cycle WB write-through bypass (ID read); false: pure read (EX1 read)
    NEG_EDGE_WR : boolean := false  -- true: write on falling_edge(clk) so WB data is in regs before EX1 settles
  );
  port (
    clk     : in  std_logic;  -- system clock (rising edge)
    rst     : in  std_logic;  -- synchronous reset, active high
    rs1     : in  reg_t;
    rs2     : in  reg_t;
    we      : in  std_logic;  -- RegWrite from WB
    wr_addr : in  reg_t;  -- MEM/WB.Rdst
    wr_data : in  word_t;  -- WB data
    data1   : out word_t;
    data2   : out word_t
  );
end entity register_file;

architecture rtl of register_file is
  signal regs : regs_t;   -- name used by wave.do: keep it
begin

  -- Synchronous write (rising or falling edge); synchronous reset clears R0..R7 (256 FFs, 0 RAM, 0 DSP)
  gen_pos_wr : if not NEG_EDGE_WR generate
    write_proc : process (clk)
    begin
      if rising_edge(clk) then
        if rst = '1' then
          regs <= (others => (others => '0'));
        elsif we = '1' then
          regs(to_integer(unsigned(wr_addr))) <= wr_data;
        end if;
      end if;
    end process write_proc;
  end generate gen_pos_wr;

  gen_neg_wr : if NEG_EDGE_WR generate
    write_proc : process (clk)
    begin
      if falling_edge(clk) then
        if rst = '1' then
          regs <= (others => (others => '0'));
        elsif we = '1' then
          regs(to_integer(unsigned(wr_addr))) <= wr_data;
        end if;
      end if;
    end process write_proc;
  end generate gen_neg_wr;

  gen_bypass : if BYPASS generate
    data1 <= wr_data when (we = '1' and wr_addr = rs1) else
             regs(to_integer(unsigned(rs1)));
    data2 <= wr_data when (we = '1' and wr_addr = rs2) else
             regs(to_integer(unsigned(rs2)));
  end generate gen_bypass;

  gen_no_bypass : if not BYPASS generate
    data1 <= regs(to_integer(unsigned(rs1)));
    data2 <= regs(to_integer(unsigned(rs2)));
  end generate gen_no_bypass;

end architecture rtl;
