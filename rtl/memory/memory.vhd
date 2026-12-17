-------------------------------------------------------------------------------
-- File        : memory.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : DONE
-- Description : Von Neumann memory: 4096 x 32, ONE port, synchronous read (q is valid one
--               cycle after the address). Written as the Quartus single-port RAM template
--               (registered address) so it maps to M10K blocks:
--                 * the address is registered on rising_edge(clk); q = ram(addr_r)
--                 * write on rising_edge(clk) when we = '1'
--                 * the array is never reset and is touched only here (a reset loop,
--                   an asynchronous read or a second access would stop M10K inference
--                   and move 131,072 bits into ALMs: the design would not be ranked)
--               Read-during-write (same edge, same address) returns the NEW data. The
--               pipeline never uses q in a write cycle (fetch waits while MEM owns the port).
--               1-cycle reset: addr_sel drives addr = 0 while rst = '1', so addr_r = 0 is
--               captured on the reset edge and q = M[0] in the first cycle after reset.
--               Check the Flow Summary: "Total block memory bits" must be 131,072.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity memory is
  port (
    clk  : in  std_logic;
    we   : in  std_logic;  -- write enable (MEM stage store/push; 0 during rst)
    addr : in  addr_t;     -- from addr_sel
    din  : in  word_t;     -- write data (EX2/MEM.Result, after StoreSel in EX2)
    q    : out word_t      -- read data, one cycle after addr (instruction in ID, load data in WB)
  );
end entity memory;

architecture rtl of memory is
  type ram_t is array (0 to MEM_SIZE-1) of word_t;
  signal ram    : ram_t;   -- name used by the do files: keep it
  signal addr_r : addr_t;  -- registered read address (no reset: M10K address register)

  -- Quartus: initial contents for the FPGA build (path is relative to quartus/).
  -- Build it first: python assembler/assembler.py programs/basic.asm
  -- If the file is missing Quartus gives a warning and starts from zeros. ModelSim
  -- ignores this attribute; the do files load the program with "mem load".
  attribute ram_init_file : string;
  attribute ram_init_file of ram : signal is "../programs/build/basic.mif";
begin

  ram_proc : process (clk)
  begin
    if rising_edge(clk) then
      if we = '1' then
        ram(to_integer(unsigned(addr))) <= din;
      end if;
      addr_r <= addr;
    end if;
  end process ram_proc;

  q <= ram(to_integer(unsigned(addr_r)));

end architecture rtl;
