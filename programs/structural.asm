; Structural hazard: one memory port
;
; STD and LDD use the single memory port in their MEM cycle. MemOp holds PC
; and clears IF/ID Valid, so Decode sees one bubble, and the same PC is
; fetched again next cycle.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000055 R2=0x00000040 R3=0x00000001
;   R4=0x00000001 R5=0x00000001 R6=0x00000001 R7=0x00000055
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 21 static, 21 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 0x55
LDM R2, 0x40
STD R1, 2(R2)    ; M[0x42] = 0x55
INC R3
INC R4
INC R5
LDD R7, 2(R2)    ; reads it back
INC R6
HLT
isr: RTI
int0: RTI
int1: RTI
