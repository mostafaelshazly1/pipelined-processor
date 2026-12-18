-------------------------------------------------------------------------------
-- File        : alu_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for alu (10 ops including ALU_INPORT). Self-checking.
--               Covers every op with normal and edge values (0, 0xFFFFFFFF,
--               0x80000000), carry/borrow for ADD, SUB, INC, SHL, and logical
--               shifts by 0, 1, 31 and with shamt taken from b(4 downto 0).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity alu_tb is
end entity alu_tb;

architecture sim of alu_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal clk : std_logic := '0';
  signal shift_key : std_logic_vector(5 downto 0) := (others => '0');
  signal a       : word_t := (others => '0');
  signal b       : word_t := (others => '0');
  signal in_port : word_t := (others => '0');
  signal op      : aluop_t := (others => '0');
  signal result  : word_t := (others => '0');
  signal flags   : flags_t := (others => '0');
begin

  dut : entity work.alu
    port map (
      clk => clk, shift_key => shift_key,
      a       => a,
      b       => b,
      in_port => in_port,
      op      => op,
      result  => result,
      flags   => flags
    );

  stim : process
    variable errors : natural := 0;
    variable checks : natural := 0;

    variable src : unsigned(31 downto 0);
    variable wide : unsigned(32 downto 0);
    variable zbit : std_logic;
    constant ZERO : word_t := x"00000000";
    constant ONES : word_t := x"FFFFFFFF";
    constant MSB  : word_t := x"80000000";

    procedure check(ok : boolean; msg : string) is
    begin
      checks := checks + 1;
      if ok then
        report "PASS: " & msg severity note;
      else
        errors := errors + 1;
        report "FAIL: " & msg severity error;
      end if;
    end procedure;

    -- Drive one operation, then check the result and the Z/N/C flags.
    procedure test(name : string; o : aluop_t; x, y : word_t;
                   exp : word_t; z, n, c : std_logic) is
      variable exp_flags : flags_t;
    begin
      if o = ALU_SHR then shift_key <= '1' & y(4 downto 0);
      else shift_key <= '0' & y(4 downto 0); end if;
      wait for 1 ns;
      clk <= '1';
      a <= x; b <= y; op <= o;
      wait for 1 ns;
      clk <= '0';
      wait for CLK_PERIOD;
      exp_flags := (others => '0');
      exp_flags(FLAG_Z) := z;
      exp_flags(FLAG_N) := n;
      exp_flags(FLAG_C) := c;
      check(result = exp,      name & ": result");
      check(flags  = exp_flags, name & ": flags Z/N/C");
    end procedure;
  begin
    ---------------------------------------------------------------------------
    -- PASSA / PASSB
    ---------------------------------------------------------------------------
    test("PASSA",        ALU_PASSA, x"12345678", x"DEADBEEF", x"12345678", '0','0','0');
    test("PASSA zero",   ALU_PASSA, ZERO,        ONES,        ZERO,        '1','0','0');
    test("PASSB",        ALU_PASSB, x"12345678", x"DEADBEEF", x"DEADBEEF", '0','1','0');
    test("PASSB zero",   ALU_PASSB, ONES,        ZERO,        ZERO,        '1','0','0');

    ---------------------------------------------------------------------------
    -- NOT
    ---------------------------------------------------------------------------
    test("NOT",          ALU_NOT, x"0F0F0F0F", ZERO, x"F0F0F0F0", '0','1','0');
    test("NOT ones",     ALU_NOT, ONES,        ZERO, ZERO,        '1','0','0');
    test("NOT zero",     ALU_NOT, ZERO,        ZERO, ONES,        '0','1','0');

    ---------------------------------------------------------------------------
    -- INC (carry on wrap)
    ---------------------------------------------------------------------------
    test("INC",          ALU_INC, x"00000005", ZERO, x"00000006", '0','0','0');
    test("INC wrap",     ALU_INC, ONES,        ZERO, ZERO,        '1','0','1');
    test("INC overflow", ALU_INC, x"7FFFFFFF", ZERO, MSB,         '0','1','0');

    ---------------------------------------------------------------------------
    -- ADD
    ---------------------------------------------------------------------------
    test("ADD",          ALU_ADD, x"00000003", x"00000004", x"00000007", '0','0','0');
    test("ADD carry",    ALU_ADD, ONES,        x"00000001", ZERO,        '1','0','1');
    test("ADD msb+msb",  ALU_ADD, MSB,         MSB,         ZERO,        '1','0','1');
    test("ADD to neg",   ALU_ADD, x"7FFFFFFF", x"00000001", MSB,         '0','1','0');
    test("ADD zeros",    ALU_ADD, ZERO,        ZERO,        ZERO,        '1','0','0');

    ---------------------------------------------------------------------------
    -- SUB (C = borrow: 1 when a < b unsigned)
    ---------------------------------------------------------------------------
    test("SUB",          ALU_SUB, x"00000009", x"00000004", x"00000005", '0','0','0');
    test("SUB equal",    ALU_SUB, x"00000007", x"00000007", ZERO,        '1','0','0');
    test("SUB borrow",   ALU_SUB, x"00000004", x"00000009", x"FFFFFFFB", '0','1','1');
    test("SUB 0-1",      ALU_SUB, ZERO,        x"00000001", ONES,        '0','1','1');
    test("SUB msb-1",    ALU_SUB, MSB,         x"00000001", x"7FFFFFFF", '0','0','0');
    test("SUB x-0",      ALU_SUB, x"12345678", ZERO,        x"12345678", '0','0','0');

    ---------------------------------------------------------------------------
    -- AND
    ---------------------------------------------------------------------------
    test("AND",          ALU_AND, x"F0F0F0F0", x"FF00FF00", x"F000F000", '0','1','0');
    test("AND zero",     ALU_AND, x"F0F0F0F0", x"0F0F0F0F", ZERO,        '1','0','0');
    test("AND ones",     ALU_AND, x"12345678", ONES,        x"12345678", '0','0','0');

    ---------------------------------------------------------------------------
    -- SHL (C = last bit shifted out, 0 when shamt = 0)
    ---------------------------------------------------------------------------
    test("SHL by 0",     ALU_SHL, x"80000001", x"00000000", x"80000001", '0','1','0');
    test("SHL by 1",     ALU_SHL, x"80000001", x"00000001", x"00000002", '0','0','1');
    test("SHL by 4",     ALU_SHL, x"12345678", x"00000004", x"23456780", '0','0','1');
    test("SHL by 31",    ALU_SHL, x"00000003", x"0000001F", MSB,         '0','1','1');
    test("SHL to zero",  ALU_SHL, MSB,         x"00000001", ZERO,        '1','0','1');
    test("SHL no carry", ALU_SHL, x"00000001", x"00000004", x"00000010", '0','0','0');
    -- only b(4 downto 0) is the shift amount: 0x25 -> 5
    test("SHL shamt=b[4:0]", ALU_SHL, x"00000001", x"00000025", x"00000020", '0','0','0');

    ---------------------------------------------------------------------------
    -- SHR (logical: zeros shifted in at the MSB)
    ---------------------------------------------------------------------------
    test("SHR by 0",     ALU_SHR, x"80000001", x"00000000", x"80000001", '0','1','0');
    test("SHR by 1",     ALU_SHR, MSB,         x"00000001", x"40000000", '0','0','0');
    test("SHR by 4",     ALU_SHR, x"F0000000", x"00000004", x"0F000000", '0','0','0');
    test("SHR by 31",    ALU_SHR, MSB,         x"0000001F", x"00000001", '0','0','0');
    test("SHR to zero",  ALU_SHR, x"00000001", x"00000001", ZERO,        '1','0','0');
    test("SHR ones",     ALU_SHR, ONES,        x"00000001", x"7FFFFFFF", '0','0','0');

    ---------------------------------------------------------------------------
    -- IN.PORT (flags are not written for IN, so only the result is checked)
    ---------------------------------------------------------------------------
    in_port <= x"CAFEBABE";
    a <= x"11111111"; b <= x"22222222"; op <= ALU_INPORT;
    wait for CLK_PERIOD;
    check(result = x"CAFEBABE", "INPORT: result = in_port");
    in_port <= ZERO;
    wait for CLK_PERIOD;
    check(result = ZERO, "INPORT: result follows in_port (zero)");

    -- Every shifted input bit, both directions, all 32 amounts,
    -- including zero and the largest legal shift. Check flags as well.
    for i in 0 to 33 loop
      if i = 32 then src := (others => '1');
      elsif i = 33 then src := (others => '0');
      else src := shift_left(to_unsigned(1,32),i); end if;
      for n in 0 to 31 loop
        wide := shift_left(resize(src,33),n);
        if wide(31 downto 0) = 0 then zbit := '1'; else zbit := '0'; end if;
        test("left" & integer'image(i) & "/" & integer'image(n),ALU_SHL,
             std_logic_vector(src),std_logic_vector(to_unsigned(n,32)),
             std_logic_vector(wide(31 downto 0)),zbit,wide(31),wide(32));
        wide := shift_right(resize(src,33),n);
        if wide(31 downto 0) = 0 then zbit := '1'; else zbit := '0'; end if;
        test("right" & integer'image(i) & "/" & integer'image(n),ALU_SHR,
             std_logic_vector(src),std_logic_vector(to_unsigned(n,32)),
             std_logic_vector(wide(31 downto 0)),zbit,wide(31),'0');
      end loop;
    end loop;
    report "alu_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    wait;
  end process;

end architecture sim;
