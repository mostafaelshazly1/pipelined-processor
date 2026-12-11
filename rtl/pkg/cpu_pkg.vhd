-------------------------------------------------------------------------------
-- File        : cpu_pkg.vhd
-- Description : Shared types, constants and control-word records for the
--               6-stage pipelined Von Neumann processor (CMPS 301, Fall 2026).
--               EVERY module uses this package. Change it only through a PR
--               that the whole team reviews: a change here touches everyone.
-- Source      : updated Phase 1 report + schematic (docs/phase2/) + ALM/TA updates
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
  constant MEM_SIZE : integer := 4096;

  subtype word_t      is std_logic_vector(DATA_W-1 downto 0);
  subtype addr_t      is std_logic_vector(ADDR_W-1 downto 0);
  subtype reg_t       is std_logic_vector(REG_W-1 downto 0);
  subtype instr_hdr_t is std_logic_vector(31 downto 18);  -- word 1 used bits [31:18] (14 bits)
  subtype opcode_t    is std_logic_vector(4 downto 0);
  subtype aluop_t     is std_logic_vector(3 downto 0);
  subtype sel2_t      is std_logic_vector(1 downto 0);
  subtype flags_t     is std_logic_vector(2 downto 0);    -- (FLAG_Z, FLAG_N, FLAG_C)
  subtype bhtidx_t    is std_logic_vector(3 downto 0);

  type regs_t is array (0 to 7) of word_t;                -- register file storage (R0..R7, all writable)

  constant FLAG_Z : integer := 0;
  constant FLAG_N : integer := 1;
  constant FLAG_C : integer := 2;

  constant SP_RESET : addr_t := (others => '1');          -- 4095

  -----------------------------------------------------------------------------
  -- Instruction word fields (word 1: [31:18] kept in IR Hold / InstrSel)
  -----------------------------------------------------------------------------
  --  [31:27] opcode | [26:24] Rdst | [23:21] Rs1 | [20:18] Rs2 | [17:0] unused
  constant OPC_HI  : integer := 31;  constant OPC_LO  : integer := 27;
  constant RDST_HI : integer := 26;  constant RDST_LO : integer := 24;
  constant RS1_HI  : integer := 23;  constant RS1_LO  : integer := 21;
  constant RS2_HI  : integer := 20;  constant RS2_LO  : integer := 18;

  -----------------------------------------------------------------------------
  -- Opcodes (report section 1; 10110 and 10111 are unused)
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

  -- 14-bit headers [31:18] fed to Decode by the InstrSel mux
  constant NOP_HDR   : instr_hdr_t := (others => '0');
  constant HWINT_HDR : instr_hdr_t := OP_HWINT & "000000000";  -- 5 + 9 bits

  -----------------------------------------------------------------------------
  -- Encodings of multi-bit control fields
  -----------------------------------------------------------------------------
  constant ALU_PASSA  : aluop_t := "0000";
  constant ALU_PASSB  : aluop_t := "0001";
  constant ALU_NOT    : aluop_t := "0010";
  constant ALU_INC    : aluop_t := "0011";
  constant ALU_ADD    : aluop_t := "0100";
  constant ALU_SUB    : aluop_t := "0101";
  constant ALU_AND    : aluop_t := "0110";
  constant ALU_SHL    : aluop_t := "0111";
  constant ALU_SHR    : aluop_t := "1000";
  constant ALU_INPORT : aluop_t := "1001";  -- IN Rdst (replaces separate InSel mux)

  -- CCR flag update mode (replaces 3-bit flag_en + 1-bit setc)
  constant FLAGOP_NONE : sel2_t := "00";  -- no flag write
  constant FLAGOP_ZN   : sel2_t := "01";  -- update Z, N; keep previous C (NOT, AND, SHR)
  constant FLAGOP_ZNC  : sel2_t := "10";  -- update Z, N, C (INC, ADD, SUB, CMP, IADD, SHL)
  constant FLAGOP_SETC : sel2_t := "11";  -- C <= 1; keep Z, N (SETC)

  -- Conditional branch mode (replaces 1-bit is_jcc + 2-bit cond)
  constant JCC_NONE : sel2_t := "00";
  constant JCC_Z    : sel2_t := "01";     -- JZ
  constant JCC_N    : sel2_t := "10";     -- JN
  constant JCC_C    : sel2_t := "11";     -- JC

  -- Stack / memory address mode (shared by sp_unit AND addr_calc; replaces addr_src)
  constant SPOP_KEEP : sel2_t := "00";    -- keep SP; addr = base + offset (LDD, STD)
  constant SPOP_DEC  : sel2_t := "01";    -- SP - 1;  addr = SP              (PUSH, CALL, INT, HW-INT)
  constant SPOP_INC  : sel2_t := "10";    -- SP + 1;  addr = SP + 1          (POP, RET, RTI)

  -- PC mux (PCSrc): 3-to-1 since Jump and LoadPC both read q[11:0]
  constant PCSRC_PC1   : sel2_t := "00";  -- PC + 1
  constant PCSRC_Q     : sel2_t := "01";  -- q[11:0] (JMP/CALL, predicted-taken Jcc, or LoadPC)
  constant PCSRC_REDIR : sel2_t := "10";  -- RedirTarget (mispredict)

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
  constant FWD_EXEX  : sel2_t := "01";    -- EX1/EX2.Result
  constant FWD_EXMEM : sel2_t := "10";    -- EX2/MEM.Result
  constant FWD_WB    : sel2_t := "11";    -- WB data (after MtoR mux)

  -- Vector select
  constant VEC_RESET : sel2_t := "00";    -- M[0]
  constant VEC_HW    : sel2_t := "01";    -- M[1]
  constant VEC_INT   : sel2_t := "10";    -- M[2 + index]

  -----------------------------------------------------------------------------
  -- Control word: 20 bits = EX1 8 + EX2 6 + MEM 2 + WB 4
  -- Each stage register keeps only the fields that are still needed.
  -- Derived signals (no stored duplicate bits):
  --   * EX2 addr_calc uses ex2.sp_op directly (no addr_src)
  --   * EX2 ccr_unit.save_ccr uses wb.is_int_vec (no save_ccr)
  --   * MEM/WB.mtor is latched from EX2/MEM.mem.mem_read (no mtor before WB)
  -----------------------------------------------------------------------------
  type ex1_ctrl_t is record          -- 8 bits
    alu_op  : aluop_t;               -- 4 (includes ALU_INPORT)
    alu_src : std_logic;             -- 1: Decode loads q into ID/EX1.Data2; EX1 suppresses fwd_b
    flag_op : sel2_t;                -- 2: FLAGOP_NONE / ZN / ZNC / SETC
    swap_b  : std_logic;             -- 1: SWAP-B skips forwarding from EX1/EX2
  end record;

  type ex2_ctrl_t is record          -- 6 bits
    jcc_op      : sel2_t;            -- 2: JCC_NONE / Z / N / C
    sp_op       : sel2_t;            -- 2: SPOP_KEEP / DEC / INC (also drives addr_calc)
    store_sel   : std_logic;         -- 1: EX2 mux -> EX2/MEM.Result: 0 Result, 1 zext(pc_or_base)
    restore_ccr : std_logic;         -- 1: RTI
  end record;

  type mem_ctrl_t is record          -- 2 bits
    mem_read  : std_logic;           -- 1 (also feeds MEM/WB.mtor)
    mem_write : std_logic;           -- 1
  end record;

  type wb_ctrl_t is record           -- 4 bits
    reg_write   : std_logic;         -- 1: write Rdst (one write port)
    out_en      : std_logic;         -- 1: OUT.PORT <= Result
    is_ret_load : std_logic;         -- 1: RET, RTI: PC <= q
    is_int_vec  : std_logic;         -- 1: INT, HW-INT: SaveCCR in EX2, VecRead in WB
  end record;

  type ctrl_t is record              -- 20 bits, goes into ID/EX1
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

  constant EX1_NOP : ex1_ctrl_t := (alu_op => ALU_PASSA, alu_src => '0',
                                    flag_op => FLAGOP_NONE, swap_b => '0');
  constant EX2_NOP : ex2_ctrl_t := (jcc_op => JCC_NONE, sp_op => SPOP_KEEP,
                                    store_sel => '0', restore_ccr => '0');
  constant MEM_NOP : mem_ctrl_t := (mem_read => '0', mem_write => '0');
  constant WB_NOP  : wb_ctrl_t  := (reg_write => '0', out_en => '0',
                                    is_ret_load => '0', is_int_vec => '0');
  constant CTRL_NOP : ctrl_t    := (ex1 => EX1_NOP, ex2 => EX2_NOP, mem => MEM_NOP, wb => WB_NOP);
  constant ID_CTRL_NOP : id_ctrl_t := (others => '0');

end package cpu_pkg;
