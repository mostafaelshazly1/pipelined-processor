-------------------------------------------------------------------------------
-- File        : memory.vhd
-- Owner       : Moaz Amr (A) - Fetch & memory system (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : Von Neumann memory: 4096 x 32, ONE port, synchronous read (q is valid one cycle after the address). Must map to M10K blocks.
-- TODO        :
--   * Keep the array signal named "ram": sim/system/run_program.do loads programs into /processor_tb/dut/u_memory/ram.
--   * Synchronous read: register the address (or q) on rising_edge(clk). Do NOT read asynchronously, or Quartus uses logic instead of M10K.
--   * Do NOT reset the array (no reset loop): that also stops M10K inference.
--   * For Quartus: add the ram_init_file attribute (programs/build/<prog>.mif) so the FPGA build starts with a program.
--   * Check the Flow Summary: "Total block memory bits" must be non-zero, or the design is not ranked.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity memory is
  port (
    clk  : in  std_logic;
    we   : in  std_logic;  -- write enable (MEM stage store/push)
    addr : in  addr_t;  -- from addr_sel
    din  : in  word_t;  -- write data (StoreSel mux)
    q    : out word_t  -- read data, one cycle after addr
  );
end entity memory;

architecture rtl of memory is
  type ram_t is array (0 to MEM_SIZE-1) of word_t;
  signal ram : ram_t;   -- name used by the do files: keep it
begin

  -- TODO: implement (see the TODO list at the top of this file).

end architecture rtl;
