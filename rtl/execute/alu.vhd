-------------------------------------------------------------------------------
-- File        : alu.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : ALU: 10 operations (including IN.PORT) and Z, N, C flags.
--               Shift factors are registered alongside the instruction
--               in ID/EX1. The product below is combinational in EX1.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity alu is
  port (
    clk       : in std_logic;
    shift_key : in std_logic_vector(5 downto 0);
    a       : in  word_t;
    b       : in  word_t;   -- FwdB output (register Rs2 or 32-bit Imm loaded in Decode)
    in_port : in  word_t;   -- IN.PORT (selected when op = ALU_INPORT)
    op      : in  aluop_t;  -- ALU_* constants
    result  : out word_t;
    flags   : out flags_t   -- (FLAG_Z, FLAG_N, FLAG_C)
  );
end entity alu;

architecture rtl of alu is

  -- Decode reads the one-hot factor alongside ID/EX1, using the immediate
  -- straight from q. SHL uses 2**n and SHR uses 2**(32-n).
  type factors_t is array (0 to 63) of unsigned(32 downto 0);
  function init_factors return factors_t is
    variable r : factors_t := (others => (others => '0'));
  begin
    for i in 0 to 31 loop
      r(i)(i) := '1';
      r(32+i)(32-i) := '1';
    end loop;
    return r;
  end;
  signal factors : factors_t := init_factors;
  attribute romstyle : string;
  attribute romstyle of factors : signal is "M10K";
  -- adder
  signal add_x, add_y : word_t;
  signal add_cin      : std_logic;
  signal add_sum34    : unsigned(33 downto 0);
  signal add_res      : word_t;
  signal add_cout     : std_logic;

  -- shifter
  signal factor : unsigned(32 downto 0);
  signal product : unsigned(64 downto 0);
  attribute multstyle : string;
  attribute multstyle of product : signal is "dsp";

  signal shifter  : word_t;
  signal shl_c    : std_logic;

  signal and_res  : word_t;
  signal core     : word_t;
  signal c_flag   : std_logic;

begin

  ---------------------------------------------------------------------------
  -- Adder operand select
  ---------------------------------------------------------------------------
  process (a, b, op)
  begin
    add_x   <= a;
    add_y   <= (others => '0');
    add_cin <= '0';
    case op is
      when ALU_PASSB => add_x <= (others => '0'); add_y <= b;
      when ALU_NOT   => add_x <= not a;
      when ALU_INC   => add_cin <= '1';
      when ALU_ADD   => add_y <= b;
      when ALU_SUB   => add_y <= not b; add_cin <= '1';
      when others    => null;   -- PASSA and ops that do not use the adder
    end case;
  end process;

  -- ONE adder; the carry-in rides on an extra LSB: {x,1} + {y,cin}
  add_sum34 <= unsigned('0' & add_x & '1') + unsigned('0' & add_y & add_cin);
  add_res   <= std_logic_vector(add_sum34(32 downto 1));
  add_cout  <= add_sum34(33);

  ---------------------------------------------------------------------------
  -- Lower half for SHL, upper half for logical SHR. Product bit 32 is SHL carry.
  ---------------------------------------------------------------------------
  process (clk)
  begin
    if rising_edge(clk) then
      factor <= factors(to_integer(unsigned(shift_key)));
    end if;
  end process;
  product <= unsigned(a) * factor;
  shifter <= std_logic_vector(product(63 downto 32)) when op=ALU_SHR else std_logic_vector(product(31 downto 0));
  shl_c <= product(32);
  and_res <= a and b;

  ---------------------------------------------------------------------------
  -- Final 4:1 result mux (Adder / AND / Shifter / IN.PORT)
  ---------------------------------------------------------------------------
  process (op, add_res, and_res, shifter)
  begin
    case op is
      when ALU_AND         => core <= and_res;
      when ALU_SHL | ALU_SHR => core <= shifter;
      when others          => core <= add_res;
    end case;
  end process;

  result <= in_port when op = ALU_INPORT else core;

  ---------------------------------------------------------------------------
  -- Flags
  ---------------------------------------------------------------------------
  process (op, add_cout, shl_c)
  begin
    case op is
      when ALU_ADD | ALU_INC => c_flag <= add_cout;
      when ALU_SUB           => c_flag <= not add_cout;  -- borrow
      when ALU_SHL           => c_flag <= shl_c;
      when others            => c_flag <= '0';
    end case;
  end process;

  flags(FLAG_Z) <= '1' when core = x"00000000" else '0';
  flags(FLAG_N) <= core(31);
  flags(FLAG_C) <= c_flag;

end architecture rtl;



