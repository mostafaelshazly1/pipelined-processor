-------------------------------------------------------------------------------
-- File        : alu.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : ALU: 10 operations (including IN.PORT) and Z, N, C flags.
--               Area rules (Cyclone V ALMs):
--                 1. ONE 32-bit Cyclone V arithmetic-mode adder handles PASSA (A+0), INC (A+0+1),
--                    ADD (A+B), SUB (A+~B+1), and AND ((A&B)+0) via a 2-bit add_mode so both
--                    adder-input LUTs stay within 4 inputs (add_mode[1:0], a[i], b[i]) with 0 pre-LUTs.
--                 2. ONE 5-stage bidirectional logical barrel shifter (s16/s8/s4/s2/s1) packs
--                    2 bits per Cyclone V ALM (5-LUTs sharing 2 control inputs), eliminates
--                    separate input/output reversal muxes, fuses ALU_NOT into s16 at 0 extra ALMs,
--                    and tracks SHL carry-out via 5 scalar 2:1 muxes.
--                 3. ONE 4-to-1 final result mux: Adder / B (PASSB) / Shifter+NOT / IN.PORT
--                    (Z and N flags read result directly, eliminating the extra IN.PORT mux layer).
--                 4. Unused alu_op codes (1010..1111) map to don't-cares ('-') for decode minimization.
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

  -- Decoded ALU control (minimized via '-' on unused alu_op 1010..1111)
  signal add_mode : sel2_t;     -- 00: A+0 (PASSA/INC), 01: A+B (ADD), 10: A+~B (SUB), 11: (A&B)+0 (AND)
  signal add_cin  : std_logic;  -- 1 for INC, SUB
  signal res_sel  : sel2_t;     -- 00: adder, 01: B (PASSB), 10: shifter/NOT, 11: in_port
  signal c_sel    : sel2_t;     -- 00: 0, 01: add_cout, 10: ~add_cout, 11: shl_c
  signal is_shr   : std_logic;
  signal is_not   : std_logic;

  -- Adder (fits inside Cyclone V arithmetic-mode 4-LUTs with zero external pre-LUTs)
  signal add_x, add_y : word_t;
  signal add_sum34    : unsigned(33 downto 0);
  signal add_res      : word_t;
  signal add_cout     : std_logic;

  -- 5-stage bidirectional logical shifter + fused NOT (each stage = 16 ALMs on Cyclone V)
  signal sh3, sh2, sh1, sh0 : std_logic;
  signal s16, s8, s4, s2    : word_t;
  signal shifter            : word_t;
  signal c16, c8, c4, c2    : std_logic;
  signal shl_c              : std_logic;

  signal res_i  : word_t;
  signal c_flag : std_logic;

begin

  ---------------------------------------------------------------------------
  -- Compact control decode (unused op encodings 1010..1111 are don't-cares)
  ---------------------------------------------------------------------------
  decode_proc : process (op)
  begin
    add_mode <= "00";
    add_cin  <= '0';
    res_sel  <= "00";
    c_sel    <= "00";
    is_shr   <= '0';
    is_not   <= '0';

    case op is
      when ALU_PASSA =>
        null;                                           -- add_mode=00, cin=0, res=adder, c=0
      when ALU_PASSB =>
        res_sel  <= "01";                               -- direct B into 4:1 final mux
      when ALU_NOT =>
        is_not   <= '1';
        res_sel  <= "10";                               -- fused into shifter s16 stage
      when ALU_INC =>
        add_cin  <= '1';
        c_sel    <= "01";
      when ALU_ADD =>
        add_mode <= "01";
        c_sel    <= "01";
      when ALU_SUB =>
        add_mode <= "10";
        add_cin  <= '1';
        c_sel    <= "10";                               -- borrow = not add_cout
      when ALU_AND =>
        add_mode <= "11";                               -- (A and B) + 0 inside adder LUT
      when ALU_SHL =>
        res_sel  <= "10";
        c_sel    <= "11";
      when ALU_SHR =>
        is_shr   <= '1';
        res_sel  <= "10";
      when ALU_INPORT =>
        res_sel  <= "11";
      when others =>
        add_mode <= "--";
        add_cin  <= '0';                                -- keep clean for time-0 NUMERIC_STD
        res_sel  <= "--";
        c_sel    <= "--";
        is_shr   <= '-';
        is_not   <= '-';
    end case;
  end process decode_proc;

  ---------------------------------------------------------------------------
  -- ONE 32-bit adder (PASSA, INC, ADD, SUB, AND)
  -- Per bit i, add_x(i) and add_y(i) use only (add_mode[1:0], a(i), b(i)) = 4 inputs,
  -- folding directly into Cyclone V ALM arithmetic-mode LUTs.
  ---------------------------------------------------------------------------
  gen_add_in : for i in 0 to DATA_W-1 generate
    add_x(i) <= (a(i) and b(i)) when add_mode = "11" else a(i);
    add_y(i) <= b(i)            when add_mode = "01" else
                not b(i)        when add_mode = "10" else
                '0';
  end generate gen_add_in;

  -- Carry-in rides on an extra LSB: {x,1} + {y,cin}
  add_sum34 <= unsigned('0' & add_x & '1') + unsigned('0' & add_y & add_cin);
  add_res   <= std_logic_vector(add_sum34(32 downto 1));
  add_cout  <= add_sum34(33);

  ---------------------------------------------------------------------------
  -- ONE 5-stage bidirectional logical shifter + fused ALU_NOT
  -- Every stage fits 2 bits per Cyclone V ALM (4/5-LUTs with 2-3 shared control inputs).
  ---------------------------------------------------------------------------
  sh3 <= b(3) and not is_not;
  sh2 <= b(2) and not is_not;
  sh1 <= b(1) and not is_not;
  sh0 <= b(0) and not is_not;

  gen_s16 : for i in 0 to DATA_W-1 generate
    gen_lo : if i < 16 generate
      s16(i) <= not a(i)  when is_not = '1' else
                a(i)      when b(4) = '0'   else
                a(i + 16) when is_shr = '1' else
                '0';
    end generate gen_lo;
    gen_hi : if i >= 16 generate
      s16(i) <= not a(i)  when is_not = '1' else
                a(i)      when b(4) = '0'   else
                '0'       when is_shr = '1' else
                a(i - 16);
    end generate gen_hi;
  end generate gen_s16;

  gen_s8 : for i in 0 to DATA_W-1 generate
    gen_lo : if i < 8 generate
      s8(i) <= s16(i)     when sh3 = '0'    else
               s16(i + 8) when is_shr = '1' else
               '0';
    end generate gen_lo;
    gen_mid : if i >= 8 and i < 24 generate
      s8(i) <= s16(i)     when sh3 = '0'    else
               s16(i + 8) when is_shr = '1' else
               s16(i - 8);
    end generate gen_mid;
    gen_hi : if i >= 24 generate
      s8(i) <= s16(i)     when sh3 = '0'    else
               '0'        when is_shr = '1' else
               s16(i - 8);
    end generate gen_hi;
  end generate gen_s8;

  gen_s4 : for i in 0 to DATA_W-1 generate
    gen_lo : if i < 4 generate
      s4(i) <= s8(i)     when sh2 = '0'    else
               s8(i + 4) when is_shr = '1' else
               '0';
    end generate gen_lo;
    gen_mid : if i >= 4 and i < 28 generate
      s4(i) <= s8(i)     when sh2 = '0'    else
               s8(i + 4) when is_shr = '1' else
               s8(i - 4);
    end generate gen_mid;
    gen_hi : if i >= 28 generate
      s4(i) <= s8(i)     when sh2 = '0'    else
               '0'       when is_shr = '1' else
               s8(i - 4);
    end generate gen_hi;
  end generate gen_s4;

  gen_s2 : for i in 0 to DATA_W-1 generate
    gen_lo : if i < 2 generate
      s2(i) <= s4(i)     when sh1 = '0'    else
               s4(i + 2) when is_shr = '1' else
               '0';
    end generate gen_lo;
    gen_mid : if i >= 2 and i < 30 generate
      s2(i) <= s4(i)     when sh1 = '0'    else
               s4(i + 2) when is_shr = '1' else
               s4(i - 2);
    end generate gen_mid;
    gen_hi : if i >= 30 generate
      s2(i) <= s4(i)     when sh1 = '0'    else
               '0'       when is_shr = '1' else
               s4(i - 2);
    end generate gen_hi;
  end generate gen_s2;

  gen_s1 : for i in 0 to DATA_W-1 generate
    gen_lo : if i = 0 generate
      shifter(i) <= s2(i)     when sh0 = '0'    else
                    s2(i + 1) when is_shr = '1' else
                    '0';
    end generate gen_lo;
    gen_mid : if i >= 1 and i < 31 generate
      shifter(i) <= s2(i)     when sh0 = '0'    else
                    s2(i + 1) when is_shr = '1' else
                    s2(i - 1);
    end generate gen_mid;
    gen_hi : if i = 31 generate
      shifter(i) <= s2(i)     when sh0 = '0'    else
                    '0'       when is_shr = '1' else
                    s2(i - 1);
    end generate gen_hi;
  end generate gen_s1;

  -- SHL carry-out: bit 32 of 33-bit left shift (0 when shamt = 0)
  c16   <= a(16)   when b(4) = '1' else '0';
  c8    <= s16(24) when b(3) = '1' else c16;
  c4    <= s8(28)  when b(2) = '1' else c8;
  c2    <= s4(30)  when b(1) = '1' else c4;
  shl_c <= s2(31)  when b(0) = '1' else c2;

  ---------------------------------------------------------------------------
  -- ONE 4:1 final result mux (Adder / B / Shifter+NOT / IN.PORT)
  ---------------------------------------------------------------------------
  with res_sel select
    res_i <= add_res when "00",
             b       when "01",
             shifter when "10",
             in_port when others;

  result <= res_i;

  ---------------------------------------------------------------------------
  -- Flags (IN never writes CCR, so Z/N read res_i directly without an extra mux)
  ---------------------------------------------------------------------------
  with c_sel select
    c_flag <= add_cout     when "01",
              not add_cout when "10",
              shl_c        when "11",
              '0'          when others;

  flags(FLAG_Z) <= '1' when res_i = x"00000000" else '0';
  flags(FLAG_N) <= res_i(31);
  flags(FLAG_C) <= c_flag;

end architecture rtl;
