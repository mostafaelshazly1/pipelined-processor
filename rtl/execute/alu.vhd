-------------------------------------------------------------------------------
-- File        : alu.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : SKELETON - write the architecture
-- Description : ALU: 10 operations (including IN.PORT) and Z, N, C flags.
--               Area rules (Cyclone V ALMs):
--                 1. ONE 32-bit adder handles PASSA (A+0), PASSB (0+B), NOT (~A+0), INC (A+0+1), ADD (A+B), SUB (A+~B+1).
--                 2. ONE 33-bit logical left shifter ('0' & a): bit 32 is SHL carry-out (0 if shamt = 0);
--                    logical SHR = reverse(SHL(reverse(a))) (TA rule: both shifts are logical).
--                 3. ONE 4-to-1 final result mux: Adder / AND / Shifter / in_port (eliminates separate InSel mux).
-- TODO        :
--   * Shift amount = b(4 downto 0). Both SHL and SHR are LOGICAL shifts (TA confirmed).
--   * SUB/CMP: carry is a borrow (C = 1 when a < b, unsigned).
--   * SHL: C = last bit shifted out (bit 32 of 33-bit left shift; 0 when shamt = 0).
--   * NOT/AND/SHR: C is not written by ccr_unit (FLAGOP_ZN keeps previous C per TA rule).
--   * Z = (alu_core_result = 0), N = alu_core_result(31). (IN does not write flags.)
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity alu is
  port (
    a       : in  word_t;
    b       : in  word_t;   -- FwdB output (register Rs2 or 32-bit Imm loaded in Decode)
    in_port : in  word_t;   -- IN.PORT (selected when op = ALU_INPORT)
    op      : in  aluop_t;  -- ALU_* constants
    result  : out word_t;
    flags   : out flags_t   -- (FLAG_Z, FLAG_N, FLAG_C)
  );
end entity alu;

architecture rtl of alu is

  function rev(v : std_logic_vector) return std_logic_vector is
    variable r : std_logic_vector(v'range);
  begin
    for i in v'range loop
      r(v'high - (i - v'low)) := v(i);
    end loop;
    return r;
  end function;

  -- adder
  signal add_x, add_y : word_t;
  signal add_cin      : std_logic;
  signal add_sum34    : unsigned(33 downto 0);
  signal add_res      : word_t;
  signal add_cout     : std_logic;

  -- shifter
  signal shl_in   : word_t;
  signal shl_out  : unsigned(32 downto 0);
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
  -- ONE 33-bit logical left shifter (SHR = reverse, shift left, reverse)
  ---------------------------------------------------------------------------
  shl_in  <= rev(a) when op = ALU_SHR else a;
  shl_out <= shift_left(unsigned('0' & shl_in), to_integer(unsigned(b(4 downto 0))));
  shifter <= rev(std_logic_vector(shl_out(31 downto 0))) when op = ALU_SHR
             else std_logic_vector(shl_out(31 downto 0));
  shl_c   <= shl_out(32);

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
