; Forwarding: all three taps
;
; ADD produces R1. SUB, AND and MOV read it from EX1/EX2 (FwdA = 1), EX2/MEM
; (= 2) and the WB value (= 3). OUT, four instructions later, reads it from
; the register file, which writes in the first half of the cycle and reads in
; the second.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000007 R2=0x00000003 R3=0x00000004
;   R4=0x00000004 R5=0x00000004 R6=0x00000007 R7=0xFFFFFFFF
;   SP=4095  OUT.PORT=0x00000007  Z=0 N=1 C=0
;   cycles: 20 static, 20 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R2, 3
LDM R3, 4
NOP
NOP
ADD R1, R2, R3   ; R1 = 7
SUB R4, R1, R2   ; R1 from EX1/EX2  (FwdA = 1)
AND R5, R1, R3   ; R1 from EX2/MEM  (FwdA = 2)
MOV R6, R1       ; R1 from the WB value (FwdA = 3)
NOT R7           ; (no dependency)
OUT R1           ; R1 from the register file
HLT
isr: RTI
int0: RTI
int1: RTI
