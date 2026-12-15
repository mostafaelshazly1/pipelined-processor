-------------------------------------------------------------------------------
-- File        : branch_unit_tb.vhd
-- Owner       : Youssif Ahmed (C) - Execute 1 & 2 (docs/TEAM.md)
-- Status      : DONE
-- Description : Unit testbench for branch_unit. Self-checking: every check prints PASS/FAIL, the summary is at the end.
--   Hand-written cases for JZ/JN/JC (taken, not taken, wrong flag, both predictions, JCC_NONE),
--   then every combination of jcc_op x flags (8 values) x pred (2) against a reference model.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity branch_unit_tb is
end entity branch_unit_tb;

architecture sim of branch_unit_tb is
  constant CLK_PERIOD : time := 10 ns;
  signal jcc_op        : sel2_t := JCC_NONE;
  signal pred          : std_logic := '0';
  signal flags         : flags_t := (others => '0');
  signal pc_or_base    : addr_t := (others => '0');
  signal imm12         : addr_t := (others => '0');
  signal mispredict    : std_logic := '0';
  signal redir_target  : addr_t := (others => '0');
  signal clr_flag      : flags_t := (others => '0');
  signal bht_upd_en    : std_logic := '0';
  signal bht_upd_idx   : bhtidx_t := (others => '0');
  signal bht_upd_taken : std_logic := '0';
  signal sim_done : boolean := false;
begin

  dut : entity work.branch_unit
    port map (
      jcc_op        => jcc_op,
      pred          => pred,
      flags         => flags,
      pc_or_base    => pc_or_base,
      imm12         => imm12,
      mispredict    => mispredict,
      redir_target  => redir_target,
      clr_flag      => clr_flag,
      bht_upd_en    => bht_upd_en,
      bht_upd_idx   => bht_upd_idx,
      bht_upd_taken => bht_upd_taken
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

    function a(n : natural) return addr_t is
    begin
      return std_logic_vector(to_unsigned(n, ADDR_W));
    end function;

    function fl(z, n, c : std_logic) return flags_t is
      variable f : flags_t;
    begin
      f(FLAG_Z) := z; f(FLAG_N) := n; f(FLAG_C) := c;
      return f;
    end function;

    constant PCB : addr_t := x"0A5";   -- fall-through PC, low nibble 5
    constant TGT : addr_t := x"1F0";   -- branch target

    -- drive one case and check every output
    procedure expect(name : string; o : sel2_t; p : std_logic; f : flags_t;
                     e_mis : std_logic; e_redir : addr_t; e_clr : flags_t;
                     e_en : std_logic; e_taken : std_logic) is
    begin
      jcc_op <= o; pred <= p; flags <= f; pc_or_base <= PCB; imm12 <= TGT;
      wait for CLK_PERIOD;
      check(mispredict = e_mis,     name & ": mispredict");
      check(redir_target = e_redir, name & ": redir_target");
      check(clr_flag = e_clr,       name & ": clr_flag");
      check(bht_upd_en = e_en,      name & ": bht_upd_en");
      check(bht_upd_idx = "0101",   name & ": bht_upd_idx = pc_or_base[3:0]");
      check(bht_upd_taken = e_taken, name & ": bht_upd_taken");
    end procedure;

    type op_arr is array (0 to 3) of sel2_t;
    constant OPS : op_arr := (JCC_NONE, JCC_Z, JCC_N, JCC_C);
    variable f_v   : flags_t;
    variable act   : std_logic;
    variable e_mis : std_logic;
    variable e_clr : flags_t;
    variable e_red : addr_t;
    variable ok    : boolean;
  begin
    ---------------------------------------------------------------------------
    -- Static prediction (pred = 0): a taken branch is a mispredict
    ---------------------------------------------------------------------------
    expect("JZ taken, pred 0",     JCC_Z, '0', fl('1','0','0'), '1', TGT, fl('1','0','0'), '1', '1');
    expect("JZ not taken, pred 0", JCC_Z, '0', fl('0','1','1'), '0', TGT, fl('0','0','0'), '1', '0');
    expect("JN taken, pred 0",     JCC_N, '0', fl('0','1','0'), '1', TGT, fl('0','1','0'), '1', '1');
    expect("JN not taken, pred 0", JCC_N, '0', fl('1','0','1'), '0', TGT, fl('0','0','0'), '1', '0');
    expect("JC taken, pred 0",     JCC_C, '0', fl('0','0','1'), '1', TGT, fl('0','0','1'), '1', '1');
    expect("JC not taken, pred 0", JCC_C, '0', fl('1','1','0'), '0', TGT, fl('0','0','0'), '1', '0');

    ---------------------------------------------------------------------------
    -- Only the tested flag matters
    ---------------------------------------------------------------------------
    expect("JZ ignores N and C", JCC_Z, '0', fl('0','1','1'), '0', TGT, fl('0','0','0'), '1', '0');
    expect("JN ignores Z and C", JCC_N, '0', fl('1','0','1'), '0', TGT, fl('0','0','0'), '1', '0');
    expect("JC ignores Z and N", JCC_C, '0', fl('1','1','0'), '0', TGT, fl('0','0','0'), '1', '0');
    expect("JZ taken, all flags set: clears only Z", JCC_Z, '0', fl('1','1','1'), '1', TGT, fl('1','0','0'), '1', '1');
    expect("JC taken, all flags set: clears only C", JCC_C, '0', fl('1','1','1'), '1', TGT, fl('0','0','1'), '1', '1');

    ---------------------------------------------------------------------------
    -- Dynamic prediction (pred = 1)
    ---------------------------------------------------------------------------
    expect("JZ taken, pred 1 (correct)",     JCC_Z, '1', fl('1','0','0'), '0', PCB, fl('1','0','0'), '1', '1');
    expect("JZ not taken, pred 1 (mispred)", JCC_Z, '1', fl('0','0','0'), '1', PCB, fl('0','0','0'), '1', '0');
    expect("JN taken, pred 1 (correct)",     JCC_N, '1', fl('0','1','0'), '0', PCB, fl('0','1','0'), '1', '1');
    expect("JC not taken, pred 1 (mispred)", JCC_C, '1', fl('1','1','0'), '1', PCB, fl('0','0','0'), '1', '0');

    ---------------------------------------------------------------------------
    -- JCC_NONE: not a branch
    ---------------------------------------------------------------------------
    expect("NONE, all flags set, pred 0", JCC_NONE, '0', fl('1','1','1'), '0', TGT, fl('0','0','0'), '0', '0');
    expect("NONE, all flags set, pred 1", JCC_NONE, '1', fl('1','1','1'), '0', PCB, fl('0','0','0'), '0', '0');

    ---------------------------------------------------------------------------
    -- Exhaustive: 4 jcc_op x 8 flag values x 2 pred values
    ---------------------------------------------------------------------------
    for i in 0 to 3 loop
      for fv in 0 to 7 loop
        for pv in 0 to 1 loop
          f_v := std_logic_vector(to_unsigned(fv, 3));
          -- reference model
          act := '0';
          e_clr := (others => '0');
          case i is
            when 1 => act := f_v(FLAG_Z); e_clr(FLAG_Z) := act;
            when 2 => act := f_v(FLAG_N); e_clr(FLAG_N) := act;
            when 3 => act := f_v(FLAG_C); e_clr(FLAG_C) := act;
            when others => null;
          end case;
          if i = 0 then e_mis := '0'; else
            if pv = 1 then e_mis := not act; else e_mis := act; end if;
          end if;
          if pv = 1 then e_red := PCB; else e_red := TGT; end if;

          jcc_op <= OPS(i); flags <= f_v; pred <= '0'; pc_or_base <= PCB; imm12 <= TGT;
          if pv = 1 then pred <= '1'; end if;
          wait for CLK_PERIOD;

          ok := (mispredict = e_mis) and (redir_target = e_red) and (clr_flag = e_clr)
                and (bht_upd_taken = act) and (bht_upd_idx = "0101");
          if i = 0 then ok := ok and (bht_upd_en = '0'); else ok := ok and (bht_upd_en = '1'); end if;
          check(ok, "exhaustive op=" & integer'image(i) & " flags=" & integer'image(fv)
                    & " pred=" & integer'image(pv));
        end loop;
      end loop;
    end loop;


    report "branch_unit_tb finished: " & integer'image(checks) & " checks, " & integer'image(errors) & " errors" severity note;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
