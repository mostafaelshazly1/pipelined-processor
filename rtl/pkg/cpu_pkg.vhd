-------------------------------------------------------------------------------
-- File        : cpu_pkg.vhd
-- Description : Shared types, constants and control-word records for the
--               6-stage pipelined Von Neumann processor (CMPS 301, Fall 2026).
--               EVERY module uses this package. Change it only through a PR
--               that the whole team reviews: a change here touches everyone.
-- Source      : updated Phase 1 report + schematic (docs/phase2/)
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package cpu_pkg is

  -----------------------------------------------------------------------------
  -- Widths
  -----------------------------------------------------------------------------
  constant DATA_W   : integer := 32;   -- registers, ALU, memory word
  constant ADDR_W   : integer := 12;   -- PC, SP, memory address (4K words)
  constant REG_W    : integer := 3;    -- register index (R0..R7)
  constant IMM_W    : integer := 17;   -- Imm kept in ID/EX1 (q[16:0])
  constant MEM_SIZE : integer := 4096;

  subtype word_t   is std_logic_vector(DATA_W-1 downto 0);
  subtype addr_t   is std_logic_vector(ADDR_W-1 downto 0);
  subtype reg_t    is std_logic_vector(REG_W-1 downto 0);
  subtype imm_t    is std_logic_vector(IMM_W-1 downto 0);
  subtype opcode_t is std_logic_vector(4 downto 0);
  subtype aluop_t  is std_logic_vector(3 downto 0);
  subtype sel2_t   is std_logic_vector(1 downto 0);
  subtype flags_t  is std_logic_vector(2 downto 0);   -- (FLAG_Z, FLAG_N, FLAG_C)
  subtype bhtidx_t is std_logic_vector(3 downto 0);

  type regs_t is array (0 to 7) of word_t;             -- register file storage

  constant FLAG_Z : integer := 0;
  constant FLAG_N : integer := 1;
  constant FLAG_C : integer := 2;

  constant SP_RESET : addr_t := (others => '1');       -- 4095

  -----------------------------------------------------------------------------
  -- Instruction word fields (word 1)
  -----------------------------------------------------------------------------
  --  [31:27] opcode | [26:24] Rdst | [23:21] Rs1 | [20:18] Rs2 | [17:0] unused
  constant OPC_HI  : integer := 31;  constant OPC_LO  : integer := 27;
  constant RDST_HI : integer := 26;  constant RDST_LO : integer := 24;
  constant RS1_HI  : integer := 23;  constant RS1_LO  : integer := 21;
  constant RS2_HI  : integer := 20;  constant RS2_LO  : integer := 18;

  -----------------------------------------------------------------------------
  -- Opcodes (report section 1)
  -----------------------------------------------------------------------------
  constant OP_NOP    : opcode_t := "00000";
  constant OP_HLT    : opcode_t := "00001";
  constant OP_SETC   : opcode_t := "00010";
  constant OP_OUT    : opcode_t := "00011";
  constant OP_IN     : opcode_t := "00100";
  constant OP_PUSH   : opcode_t := "00101";
  constant OP_POP    : opcode_t := "00110";
  constant OP_HWINT  : opcode_t := "00111";  -- never in memory: injected
  constant OP_NOT    : opcode_t := "01000";
  constant OP_INC    : opcode_t := "01001";
  constant OP_MOV    : opcode_t := "01010";
  constant OP_SWAP   : opcode_t := "01011";
  constant OP_ADD    : opcode_t := "01100";
  constant OP_SUB    : opcode_t := "01101";
  constant OP_AND    : opcode_t := "01110";
  constant OP_CMP    : opcode_t := "01111";
  constant OP_IADD   : opcode_t := "10000";
  constant OP_SHL    : opcode_t := "10001";
  constant OP_SHR    : opcode_t := "10010";
  constant OP_LDM    : opcode_t := "10011";
  constant OP_LDD    : opcode_t := "10100";
  constant OP_STD    : opcode_t := "10101";
  constant OP_JZ     : opcode_t := "11000";
  constant OP_JN     : opcode_t := "11001";
  constant OP_JC     : opcode_t := "11010";
  constant OP_JMP    : opcode_t := "11011";
  constant OP_CALL   : opcode_t := "11100";
  constant OP_INT    : opcode_t := "11101";
  constant OP_RET    : opcode_t := "11110";
  constant OP_RTI    : opcode_t := "11111";

  -- Words fed to Decode by the InstrSel mux
  constant NOP_WORD   : word_t := (others => '0');
  constant HWINT_WORD : word_t := OP_HWINT & std_logic_vector(to_unsigned(0, 27));   -- 5 + 27 bits

  -----------------------------------------------------------------------------
  -- Encodings of multi-bit control fields
  -----------------------------------------------------------------------------
  constant ALU_PASSA : aluop_t := "0000";
  constant ALU_PASSB : aluop_t := "0001";
  constant ALU_NOT   : aluop_t := "0010";
  constant ALU_INC   : aluop_t := "0011";
  constant ALU_ADD   : aluop_t := "0100";
  constant ALU_SUB   : aluop_t := "0101";
  constant ALU_AND   : aluop_t := "0110";
  constant ALU_SHL   : aluop_t := "0111";
  constant ALU_SHR   : aluop_t := "1000";

  constant COND_Z : sel2_t := "00";
  constant COND_N : sel2_t := "01";
  constant COND_C : sel2_t := "10";

  constant SPOP_KEEP : sel2_t := "00";
  constant SPOP_INC  : sel2_t := "01";   -- POP, RET, RTI
  constant SPOP_DEC  : sel2_t := "10";   -- PUSH, CALL, INT, HW-INT

  constant ADDR_RS_OFF : sel2_t := "00"; -- LDD, STD
  constant ADDR_SP     : sel2_t := "01"; -- push
  constant ADDR_SP1    : sel2_t := "10"; -- pop

  -- PC mux (PCSrc)
  constant PCSRC_PC1   : sel2_t := "00";
  constant PCSRC_JUMP  : sel2_t := "01";  -- JTarget = q[11:0]
  constant PCSRC_REDIR : sel2_t := "10";  -- RedirTarget (mispredict)
  constant PCSRC_LOAD  : sel2_t := "11";  -- LoadPC: q[11:0]

  -- InstrSel mux (Decode input)
  constant ISEL_Q     : sel2_t := "00";
  constant ISEL_NOP   : sel2_t := "01";
  constant ISEL_HWINT : sel2_t := "10";
  constant ISEL_HOLD  : sel2_t := "11";

  -- Memory address mux (AddrSel)
  constant ASEL_PC  : sel2_t := "00";
  constant ASEL_VEC : sel2_t := "01";
  constant ASEL_MEM : sel2_t := "10";

  -- Forwarding mux select (FwdA / FwdB)
  constant FWD_RF    : sel2_t := "00";
  constant FWD_EXEX  : sel2_t := "01";   -- EX1/EX2.Result
  constant FWD_EXMEM : sel2_t := "10";   -- EX2/MEM.Result
  constant FWD_WB    : sel2_t := "11";   -- WB data (after MtoR mux)

  -- Vector select
  constant VEC_RESET : sel2_t := "00";   -- M[0]
  constant VEC_HW    : sel2_t := "01";   -- M[1]
  constant VEC_INT   : sel2_t := "10";   -- M[2 + index]

  -----------------------------------------------------------------------------
  -- Control word: 28 bits = EX1 11 + EX2 9 + MEM 3 + WB 5
  -- Each stage register keeps only the fields that are still needed.
  -----------------------------------------------------------------------------
  type ex1_ctrl_t is record          -- 11 bits
    alu_op  : aluop_t;               -- 4
    alu_src : std_logic;             -- 0 register, 1 Imm
    in_sel  : std_logic;             -- 0 ALU, 1 IN.PORT
    flag_en : flags_t;               -- write enable for Z, N, C
    setc    : std_logic;
    swap_b  : std_logic;             -- SWAP-B: no forwarding from EX1/EX2
  end record;

  type ex2_ctrl_t is record          -- 9 bits
    is_jcc      : std_logic;
    cond        : sel2_t;
    sp_op       : sel2_t;
    addr_src    : sel2_t;
    save_ccr    : std_logic;
    restore_ccr : std_logic;
  end record;

  type mem_ctrl_t is record          -- 3 bits
    mem_read  : std_logic;
    mem_write : std_logic;
    store_sel : std_logic;           -- 0 Data2, 1 PC field
  end record;

  type wb_ctrl_t is record           -- 5 bits
    reg_write   : std_logic;
    mtor        : std_logic;         -- 0 Result, 1 memory q
    out_en      : std_logic;
    is_ret_load : std_logic;         -- RET, RTI: PC <- q
    is_int_vec  : std_logic;         -- INT, HW-INT: vector read
  end record;

  type ctrl_t is record              -- 28 bits, goes into ID/EX1
    ex1 : ex1_ctrl_t;
    ex2 : ex2_ctrl_t;
    mem : mem_ctrl_t;
    wb  : wb_ctrl_t;
  end record;

  -- Decode-only signals (never stored in a pipeline register)
  type id_ctrl_t is record
    has_imm    : std_logic;          -- 2-word instruction
    jump_id    : std_logic;          -- JMP, CALL
    is_jcc     : std_logic;          -- JZ, JN, JC (for JumpAny with DYN_PRED)
    stop_fetch : std_logic;          -- RET, RTI, INT, HW-INT
    uses_rs1   : std_logic;
    uses_rs2   : std_logic;
    is_hlt     : std_logic;          -- sets the Halt FF
    is_swap    : std_logic;          -- SWAP: stays 2 cycles in Decode
  end record;

  constant EX1_NOP : ex1_ctrl_t := (alu_op => ALU_PASSA, alu_src => '0', in_sel => '0',
                                    flag_en => "000", setc => '0', swap_b => '0');
  constant EX2_NOP : ex2_ctrl_t := (is_jcc => '0', cond => "00", sp_op => SPOP_KEEP,
                                    addr_src => "00", save_ccr => '0', restore_ccr => '0');
  constant MEM_NOP : mem_ctrl_t := (mem_read => '0', mem_write => '0', store_sel => '0');
  constant WB_NOP  : wb_ctrl_t  := (reg_write => '0', mtor => '0', out_en => '0',
                                    is_ret_load => '0', is_int_vec => '0');
  constant CTRL_NOP : ctrl_t    := (ex1 => EX1_NOP, ex2 => EX2_NOP, mem => MEM_NOP, wb => WB_NOP);
  constant ID_CTRL_NOP : id_ctrl_t := (others => '0');

  -----------------------------------------------------------------------------
  -- Helpers
  -----------------------------------------------------------------------------
  -- Rebuild the 32-bit immediate from Imm[16:0]: bits 31:17 copy bit 16.
  function ext17(imm : imm_t) return word_t;

end package cpu_pkg;

package body cpu_pkg is

  function ext17(imm : imm_t) return word_t is
    variable r : word_t;
  begin
    r(IMM_W-1 downto 0)      := imm;
    r(DATA_W-1 downto IMM_W) := (others => imm(IMM_W-1));
    return r;
  end function;

end package body cpu_pkg;
