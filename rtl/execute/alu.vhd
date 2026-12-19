-------------------------------------------------------------------------------
-- File        : alu.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : ALU: 10 operations (including IN.PORT) and Z, N, C flags.
--               Pure combinational, zero-DSP, zero-M10K, Cyclone V area-optimized:
--                 1. ONE 32-bit adder handles PASSA, INC, ADD, SUB, and AND
--                    using 2 shared control bits (add_mode) that pack natively
--                    into Cyclone V's 4-input arithmetic-mode ALMs (17 ALMs).
--                 2. ONE 5-stage bidirectional barrel shifter handles SHL, SHR,
--                    PASSB (folded into st4: +-16), and NOT (folded into st3: +-8),
--                    each stage packing into 0.5 ALM/bit (5-LUTs).
--                 3. ONE final result mux: Adder/AND, Shifter/PASSB/NOT,
--                    IN.PORT, and optional EX1 StoreSel zext(pc_field).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity alu is
  port (
    a        : in  word_t;
    b        : in  word_t;   -- FwdB output (register Rs2 or 32-bit Imm)
    in_port  : in  word_t;   -- IN.PORT (selected when op = ALU_INPORT)
    op       : in  aluop_t;  -- ALU_* constants (name u_alu/op used by sim/ta/common.tcl)
    pc_field : in  addr_t    := (others => '0'); -- optional EX1 StoreSel PC field
    pass_pc  : in  std_logic := '0';             -- 1: result = zext(pc_field) (CALL/INT/HW-INT)
    result   : out word_t;
    flags    : out flags_t   -- (FLAG_Z, FLAG_N, FLAG_C)
  );
end entity alu;

architecture rtl of alu is

  -- Adder: 2-bit mode so each bit uses <= 4 inputs (a(i), b(i), add_mode(1:0))
  --   "00" : a + 0        (PASSA, INC)
  --   "01" : a + b        (ADD)
  --   "10" : a + ~b       (SUB)
  --   "11" : (a & b) + 0  (AND)
  signal add_mode  : sel2_t;
  signal add_x     : word_t;
  signal add_y     : word_t;
  signal add_cin   : std_logic;
  signal add_sum34 : unsigned(33 downto 0);
  signal add_res   : word_t;
  signal add_cout  : std_logic;

  -- 5-stage bidirectional shifter with PASSB in st4 and NOT in st3
  signal is_shl    : std_logic;
  signal is_shr    : std_logic;
  signal is_passb  : std_logic;
  signal is_not    : std_logic;
  signal sh_l      : std_logic_vector(4 downto 0);
  signal sh_r      : std_logic_vector(4 downto 0);
  signal st4       : std_logic_vector(32 downto 0);
  signal st3       : std_logic_vector(32 downto 0);
  signal st2       : std_logic_vector(32 downto 0);
  signal st1       : std_logic_vector(32 downto 0);
  signal st0       : std_logic_vector(32 downto 0);

  -- Final mux & flags
  signal res_sel   : sel2_t;
  signal c_sel     : sel2_t;
  signal res_i     : word_t;
  signal c_flag    : std_logic;

  -- Preserve 5-LUT boundaries for 0.5 ALM/bit packing on Cyclone V
  attribute keep : boolean;
  attribute keep of sh_l  : signal is true;
  attribute keep of sh_r  : signal is true;
  attribute keep of st4   : signal is true;
  attribute keep of st3   : signal is true;
  attribute keep of st2   : signal is true;
  attribute keep of st1   : signal is true;
  attribute keep of st0     : signal is true;
  attribute keep of res_sel : signal is true;
  attribute keep of res_i   : signal is true;

begin

  ---------------------------------------------------------------------------
  -- Local operation decode
  ---------------------------------------------------------------------------
  process (op)
  begin
    add_mode <= "00";
    add_cin  <= '0';
    c_sel    <= "00";
    case op is
      when ALU_INC => add_mode <= "00"; add_cin <= '1'; c_sel <= "01";
      when ALU_ADD => add_mode <= "01"; c_sel <= "01";
      when ALU_SUB => add_mode <= "10"; add_cin <= '1'; c_sel <= "10";
      when ALU_AND => add_mode <= "11";
      when ALU_SHL => c_sel <= "11";
      when others  => null;
    end case;
  end process;

  is_shl   <= '1' when op = ALU_SHL   else '0';
  is_shr   <= '1' when op = ALU_SHR   else '0';
  is_passb <= '1' when op = ALU_PASSB else '0';
  is_not   <= '1' when op = ALU_NOT   else '0';

  res_sel  <= "11" when pass_pc = '1' else
              "10" when op = ALU_INPORT else
              "01" when (is_shl = '1' or is_shr = '1' or is_passb = '1' or is_not = '1') else
              "00";

  ---------------------------------------------------------------------------
  -- Adder: PASSA, INC, ADD, SUB, AND
  ---------------------------------------------------------------------------
  gen_add_ops : for i in 0 to DATA_W-1 generate
    add_x(i) <= (a(i) and b(i)) when add_mode = "11" else a(i);
    with add_mode select
      add_y(i) <= b(i)     when "01",
                  not b(i) when "10",
                  '0'      when others;
  end generate gen_add_ops;

  -- ONE 32-bit adder; carry-in rides on an extra LSB: {x,1} + {y,cin}
  add_sum34 <= unsigned('0' & add_x & '1') + unsigned('0' & add_y & add_cin);
  add_res   <= std_logic_vector(add_sum34(32 downto 1));
  add_cout  <= add_sum34(33);

  ---------------------------------------------------------------------------
  -- 5-stage bidirectional shifter (+-16/PASSB, +-8/NOT, +-4, +-2, +-1)
  ---------------------------------------------------------------------------
  sh_l(4) <= (b(4) and is_shl) or is_passb;
  sh_r(4) <= (b(4) and is_shr) or is_passb;
  sh_l(3) <= (b(3) and is_shl) or is_not;
  sh_r(3) <= (b(3) and is_shr) or is_not;
  gen_sh_lo : for k in 0 to 2 generate
    sh_l(k) <= b(k) and is_shl;
    sh_r(k) <= b(k) and is_shr;
  end generate gen_sh_lo;

  p_st4 : process (a, b, sh_l(4), sh_r(4))
  begin
    for i in 0 to 31 loop
      if sh_l(4) = '1' and sh_r(4) = '1' then
        st4(i) <= b(i);
      elsif sh_l(4) = '1' then
        if i >= 16 then st4(i) <= a(i - 16); else st4(i) <= '0'; end if;
      elsif sh_r(4) = '1' then
        if i < 16 then st4(i) <= a(i + 16); else st4(i) <= '0'; end if;
      else
        st4(i) <= a(i);
      end if;
    end loop;
    if sh_l(4) = '1' then st4(32) <= a(16); else st4(32) <= '0'; end if;
  end process p_st4;

  p_st3 : process (st4, sh_l(3), sh_r(3))
  begin
    for i in 0 to 31 loop
      if sh_l(3) = '1' and sh_r(3) = '1' then
        st3(i) <= not st4(i);
      elsif sh_l(3) = '1' then
        if i >= 8 then st3(i) <= st4(i - 8); else st3(i) <= '0'; end if;
      elsif sh_r(3) = '1' then
        if i < 24 then st3(i) <= st4(i + 8); else st3(i) <= '0'; end if;
      else
        st3(i) <= st4(i);
      end if;
    end loop;
    if sh_l(3) = '1' then st3(32) <= st4(24); else st3(32) <= st4(32); end if;
  end process p_st3;

  p_st2 : process (st3, sh_l(2), sh_r(2))
  begin
    for i in 0 to 31 loop
      if sh_l(2) = '1' then
        if i >= 4 then st2(i) <= st3(i - 4); else st2(i) <= '0'; end if;
      elsif sh_r(2) = '1' then
        if i < 28 then st2(i) <= st3(i + 4); else st2(i) <= '0'; end if;
      else
        st2(i) <= st3(i);
      end if;
    end loop;
    if sh_l(2) = '1' then st2(32) <= st3(28); else st2(32) <= st3(32); end if;
  end process p_st2;

  p_st1 : process (st2, sh_l(1), sh_r(1))
  begin
    for i in 0 to 31 loop
      if sh_l(1) = '1' then
        if i >= 2 then st1(i) <= st2(i - 2); else st1(i) <= '0'; end if;
      elsif sh_r(1) = '1' then
        if i < 30 then st1(i) <= st2(i + 2); else st1(i) <= '0'; end if;
      else
        st1(i) <= st2(i);
      end if;
    end loop;
    if sh_l(1) = '1' then st1(32) <= st2(30); else st1(32) <= st2(32); end if;
  end process p_st1;

  p_st0 : process (st1, sh_l(0), sh_r(0))
  begin
    for i in 0 to 31 loop
      if sh_l(0) = '1' then
        if i >= 1 then st0(i) <= st1(i - 1); else st0(i) <= '0'; end if;
      elsif sh_r(0) = '1' then
        if i < 31 then st0(i) <= st1(i + 1); else st0(i) <= '0'; end if;
      else
        st0(i) <= st1(i);
      end if;
    end loop;
    if sh_l(0) = '1' then st0(32) <= st1(31); else st0(32) <= st1(32); end if;
  end process p_st0;

  ---------------------------------------------------------------------------
  -- Final result mux: "00" Adder/AND, "01" Shifter/PASSB/NOT, "10" IN.PORT,
  --                   "11" StoreSel zext(pc_field) (upper 20 bits stay 5-LUT)
  ---------------------------------------------------------------------------
  gen_res_lo : for i in 0 to ADDR_W-1 generate
    with res_sel select
      res_i(i) <= pc_field(i) when "11",
                  in_port(i)  when "10",
                  st0(i)      when "01",
                  add_res(i)  when others;
  end generate gen_res_lo;

  gen_res_hi : for i in ADDR_W to DATA_W-1 generate
    with res_sel select
      res_i(i) <= '0'        when "11",
                  in_port(i) when "10",
                  st0(i)     when "01",
                  add_res(i) when others;
  end generate gen_res_hi;

  result <= res_i;

  ---------------------------------------------------------------------------
  -- Flags (IN and StoreSel never write CCR; Z and N come directly from res_i)
  ---------------------------------------------------------------------------
  with c_sel select
    c_flag <= add_cout     when "01",
              not add_cout when "10",
              st0(32)      when "11",
              '0'          when others;

  flags(FLAG_Z) <= '1' when res_i = x"00000000" else '0';
  flags(FLAG_N) <= res_i(31);
  flags(FLAG_C) <= c_flag;

end architecture rtl;
