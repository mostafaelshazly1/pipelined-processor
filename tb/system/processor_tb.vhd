-------------------------------------------------------------------------------
-- File        : processor_tb.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : DONE (drives the pins; the program is loaded by the do file)
-- Description : System testbench. The memory is filled by
--               sim/system/run_program.do (one program, demo wave) or
--               sim/system/run_all.do (every program, self-checking) with
--               "mem load", then reset is released and the clock runs.
--               Set INTR_CYCLE to test the hardware interrupt.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity processor_tb is
  generic (
    DYN_PRED   : boolean := false;
    IN_VALUE   : integer := 16#1234#;  -- IN.PORT bit pattern (two's complement: -1 = 0xFFFFFFFF)
    INTR_CYCLE : integer := -1;        -- cycle whose rising edge samples INTR.IN = 1 (-1 = never)
    RST_CYCLES : integer := 1          -- reset pulse length (TA rule: must work for 1 cycle)
  );
end entity processor_tb;

architecture sim of processor_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk      : std_logic := '0';
  signal rst      : std_logic := '1';
  signal intr_in  : std_logic := '0';
  signal in_port  : word_t := (others => '0');
  signal out_port : word_t;
  signal cycle    : integer := 0;
begin

  dut : entity work.processor
    generic map (DYN_PRED => DYN_PRED)
    port map (clk => clk, rst => rst, intr_in => intr_in, in_port => in_port, out_port => out_port);

  clk <= not clk after CLK_PERIOD / 2;
  -- to_signed: IN_VALUE is a 32-bit pattern; run_all.do passes values >= 0x80000000 as negatives
  in_port <= std_logic_vector(to_signed(IN_VALUE, DATA_W));

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '0' then
        cycle <= cycle + 1;   -- cycle 1 = first clock edge after reset
      end if;
    end if;
  end process;

  -- OUT.PORT monitor: one transcript line per new value (OUT R<n> in WB), with its cycle.
  out_mon : process (out_port)
    constant HEX : string(1 to 16) := "0123456789ABCDEF";
    variable s   : string(1 to 8);
  begin
    if rst = '0' and not Is_X(out_port) then
      for i in 0 to 7 loop
        s(8 - i) := HEX(to_integer(unsigned(out_port(4*i + 3 downto 4*i))) + 1);
      end loop;
      report "OUT.PORT = 0x" & s & " (after cycle " & integer'image(cycle) & ")" severity note;
    end if;
  end process;

  -- Reset is high for exactly RST_CYCLES rising edges (RST_CYCLES = 1 tests the
  -- 1-cycle reset). INTR.IN is high for one cycle and sampled at the rising edge
  -- of cycle INTR_CYCLE (cycle 1 = first edge after reset), as in the simulator
  -- and the programs/*.asm headers.
  stim : process
  begin
    rst <= '1';
    for i in 1 to RST_CYCLES loop
      wait until falling_edge(clk);
    end loop;
    rst <= '0';
    if INTR_CYCLE >= 1 then
      for i in 1 to INTR_CYCLE - 1 loop
        wait until falling_edge(clk);
      end loop;
      intr_in <= '1';
      wait until falling_edge(clk);
      intr_in <= '0';
    end if;
    wait;
  end process;

end architecture sim;
