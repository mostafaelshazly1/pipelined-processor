; HLT (handled in Decode)
;
; HLT sets the Halt flip-flop as soon as it is in Decode: PC freezes and only
; NOPs follow, while the two LDMs ahead of it still finish. HLT itself goes
; down the pipe as an all-zero control word.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000001 R2=0x00000002 R3=0x00000000
;   R4=0x00000000 R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 12 static, 12 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 1
LDM R2, 2
HLT
LDM R3, 3        ; never executed
isr: RTI
int0: RTI
int1: RTI
