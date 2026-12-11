-------------------------------------------------------------------------------
-- File        : processor_tb.vhd
-- Owner       : Mahmoud Aboelelaa (D) - MEM/WB, integration & tools (docs/TEAM.md)
-- Status      : READY (drives the pins; the program is loaded by the do file)
-- Description : System testbench. The memory is filled by
--               sim/system/run_program.do with "mem load", then reset is
--               released and the clock runs. Raise INTR_CYCLE to test the
--               hardware interrupt.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity processor_tb is
  generic (
    DYN_PRED   : boolean := false;
    IN_VALUE   : integer := 16#1234#;  -- value on IN.PORT
    INTR_CYCLE : integer := -1;        -- cycle to pulse INTR.IN (-1 = never)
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
  in_port <= std_logic_vector(to_unsigned(IN_VALUE, DATA_W));

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '0' then
        cycle <= cycle + 1;   -- cycle 1 = first clock edge after reset
      end if;
    end if;
  end process;

  stim : process
  begin
    rst <= '1';
    wait for RST_CYCLES * CLK_PERIOD;
    wait until falling_edge(clk);
    rst <= '0';
    if INTR_CYCLE >= 0 then
      wait until cycle = INTR_CYCLE;
      wait until falling_edge(clk);
      intr_in <= '1';
      wait until falling_edge(clk);
      intr_in <= '0';
    end if;
    wait;
  end process;

end architecture sim;
