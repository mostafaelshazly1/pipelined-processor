-------------------------------------------------------------------------------
-- File        : forwarding_unit_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for forwarding_unit. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--   Covers each source alone, all three matching (EX1/EX2 wins), R0 forwarding, swap_b skipping
--   EX1/EX2, alu_src forcing fwd_b = FWD_RF, and reg_write = 0 never forwarding.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity forwarding_unit_tb is
end entity forwarding_unit_tb;

architecture sim of forwarding_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal rs1             : reg_t := (others => '0');
  signal rs2             : reg_t := (others => '0');
  signal alu_src         : std_logic := '0';
  signal swap_b          : std_logic := '0';
  signal exex_rdst       : reg_t := (others => '0');
  signal exex_reg_write  : std_logic := '0';
  signal exmem_rdst      : reg_t := (others => '0');
  signal exmem_reg_write : std_logic := '0';
  signal memwb_rdst      : reg_t := (others => '0');
  signal memwb_reg_write : std_logic := '0';
  signal fwd_a           : sel2_t := (others => '0');
  signal fwd_b           : sel2_t := (others => '0');
  signal sim_done : boolean := false;
begin

  dut : entity work.forwarding_unit
    port map (
      rs1             => rs1,
      rs2             => rs2,
      alu_src         => alu_src,
      swap_b          => swap_b,
      exex_rdst       => exex_rdst,
      exex_reg_write  => exex_reg_write,
      exmem_rdst      => exmem_rdst,
      exmem_reg_write => exmem_reg_write,
      memwb_rdst      => memwb_rdst,
      memwb_reg_write => memwb_reg_write,
      fwd_a           => fwd_a,
      fwd_b           => fwd_b
    );

  stim : process
    variable errors : natural := 0;
    variable checks : natural := 0;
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

    procedure expect(name : string; ea, eb : sel2_t) is
    begin
      wait for CLK_PERIOD;
      check(fwd_a = ea, name & ": fwd_a");
      check(fwd_b = eb, name & ": fwd_b");
    end procedure;

    -- all stages write a register that matches nobody, no special controls
    procedure base_case is
    begin
      rs1 <= "001"; rs2 <= "010"; alu_src <= '0'; swap_b <= '0';
      exex_rdst  <= "111"; exex_reg_write  <= '1';
      exmem_rdst <= "111"; exmem_reg_write <= '1';
      memwb_rdst <= "111"; memwb_reg_write <= '1';
    end procedure;
  begin
    ---------------------------------------------------------------------------
    -- No match
    ---------------------------------------------------------------------------
    base_case;
    expect("no match", FWD_RF, FWD_RF);

    ---------------------------------------------------------------------------
    -- Each source alone, operand A (rs1 = 1)
    ---------------------------------------------------------------------------
    base_case; exex_rdst <= "001";
    expect("A from EX1/EX2", FWD_EXEX, FWD_RF);
    base_case; exmem_rdst <= "001";
    expect("A from EX2/MEM", FWD_EXMEM, FWD_RF);
    base_case; memwb_rdst <= "001";
    expect("A from MEM/WB", FWD_WB, FWD_RF);

    ---------------------------------------------------------------------------
    -- Each source alone, operand B (rs2 = 2)
    ---------------------------------------------------------------------------
    base_case; exex_rdst <= "010";
    expect("B from EX1/EX2", FWD_RF, FWD_EXEX);
    base_case; exmem_rdst <= "010";
    expect("B from EX2/MEM", FWD_RF, FWD_EXMEM);
    base_case; memwb_rdst <= "010";
    expect("B from MEM/WB", FWD_RF, FWD_WB);

    ---------------------------------------------------------------------------
    -- Newest wins when several stages match
    ---------------------------------------------------------------------------
    base_case; exex_rdst <= "001"; exmem_rdst <= "001"; memwb_rdst <= "001";
    expect("A: all three match, EX1/EX2 wins", FWD_EXEX, FWD_RF);
    exex_reg_write <= '0';
    expect("A: EX1/EX2 not writing, EX2/MEM wins", FWD_EXMEM, FWD_RF);
    exmem_reg_write <= '0';
    expect("A: only MEM/WB left", FWD_WB, FWD_RF);
    memwb_reg_write <= '0';
    expect("A: nobody writes, register file", FWD_RF, FWD_RF);

    base_case; exmem_rdst <= "010"; memwb_rdst <= "010";
    expect("B: EX2/MEM and MEM/WB match, EX2/MEM wins", FWD_RF, FWD_EXMEM);

    ---------------------------------------------------------------------------
    -- reg_write = 0 never forwards, even with a matching Rdst
    ---------------------------------------------------------------------------
    base_case; exex_rdst <= "001"; exex_reg_write <= '0';
    exmem_rdst <= "010"; exmem_reg_write <= '0'; memwb_rdst <= "001"; memwb_reg_write <= '0';
    expect("reg_write=0 everywhere", FWD_RF, FWD_RF);
    -- a non-writing newer stage must not hide an older writing one
    base_case; exex_rdst <= "001"; exex_reg_write <= '0'; memwb_rdst <= "001";
    expect("newer stage not writing does not mask older", FWD_WB, FWD_RF);

    ---------------------------------------------------------------------------
    -- R0 is a normal writable register
    ---------------------------------------------------------------------------
    base_case; rs1 <= "000"; rs2 <= "000"; exex_rdst <= "000";
    expect("R0 from EX1/EX2", FWD_EXEX, FWD_EXEX);
    base_case; rs1 <= "000"; rs2 <= "000"; exmem_rdst <= "000";
    expect("R0 from EX2/MEM", FWD_EXMEM, FWD_EXMEM);
    base_case; rs1 <= "000"; rs2 <= "000"; memwb_rdst <= "000";
    expect("R0 from MEM/WB", FWD_WB, FWD_WB);

    ---------------------------------------------------------------------------
    -- A and B take different sources at the same time; rs1 = rs2
    ---------------------------------------------------------------------------
    base_case; exex_rdst <= "001"; memwb_rdst <= "010";
    expect("A from EX1/EX2, B from MEM/WB", FWD_EXEX, FWD_WB);
    base_case; rs1 <= "101"; rs2 <= "101"; exmem_rdst <= "101";
    expect("rs1 = rs2 forward the same source", FWD_EXMEM, FWD_EXMEM);

    ---------------------------------------------------------------------------
    -- swap_b = 1: EX1/EX2 is never used
    ---------------------------------------------------------------------------
    base_case; swap_b <= '1'; exex_rdst <= "010";
    expect("swap_b: only EX1/EX2 matches, register file", FWD_RF, FWD_RF);
    base_case; swap_b <= '1'; exex_rdst <= "010"; exmem_rdst <= "010";
    expect("swap_b: EX1/EX2 and EX2/MEM match, EX2/MEM", FWD_RF, FWD_EXMEM);
    base_case; swap_b <= '1'; exex_rdst <= "010"; memwb_rdst <= "010";
    expect("swap_b: EX1/EX2 and MEM/WB match, MEM/WB", FWD_RF, FWD_WB);
    base_case; swap_b <= '1'; exex_rdst <= "001"; exmem_rdst <= "001";
    expect("swap_b: same rule for operand A", FWD_EXMEM, FWD_RF);
    base_case; swap_b <= '0'; exex_rdst <= "010";
    expect("swap_b = 0: EX1/EX2 used again", FWD_RF, FWD_EXEX);

    ---------------------------------------------------------------------------
    -- alu_src = 1: fwd_b = FWD_RF (Data2 holds the immediate), fwd_a unaffected
    ---------------------------------------------------------------------------
    base_case; alu_src <= '1'; exex_rdst <= "010";
    expect("alu_src: rs2 matches EX1/EX2, B forced to RF", FWD_RF, FWD_RF);
    base_case; alu_src <= '1'; exmem_rdst <= "010"; memwb_rdst <= "010";
    expect("alu_src: rs2 matches EX2/MEM and MEM/WB, B forced to RF", FWD_RF, FWD_RF);
    base_case; alu_src <= '1'; exex_rdst <= "001"; memwb_rdst <= "010";
    expect("alu_src: A still forwards", FWD_EXEX, FWD_RF);
    base_case; alu_src <= '0'; exex_rdst <= "010";
    expect("alu_src = 0: B forwards again", FWD_RF, FWD_EXEX);


    report "forwarding_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
