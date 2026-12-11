; Hardware interrupt (INTR.IN)
;
; INTR.IN goes high in cycle 6. In the next cycle that nothing blocks, the
; interrupt is injected: IF/ID gets IntInj = 1 and PC field = PC, InstrSel
; feeds the HW-INT pseudo-instruction (opcode 00111), and the address of the
; replaced instruction is pushed. The handler runs from M[1]; RTI resumes the
; replaced instruction.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000002 R2=0x00000002 R3=0x00000001
;   R4=0x00000001 R5=0x00000001 R6=0x00000001 R7=0x000000EE
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 31 static, 31 with DYN_PRED
;   raise INTR.IN in cycle 6 (processor_tb generic INTR_CYCLE; cycle 1 = first cycle after reset)
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: INC R1
INC R2
INC R3
INC R4
INC R5
INC R6
INC R1
INC R2
HLT
isr: LDM R7, 0xEE
RTI
int0: RTI
int1: RTI
