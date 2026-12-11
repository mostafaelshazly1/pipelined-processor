; JZ: taken, then not taken
;
; CMP sets Z = 1 at the end of EX1. JZ is resolved in EX2. It was predicted
; not taken (static, or a fresh BHT counter), so this is a mispredict: IF/ID,
; ID/EX1 and EX1/EX2 are flushed (3 bubbles), PC ← target and ClrFlag clears
; Z. The second JZ sees Z = 0: the prediction is right and nothing is lost.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000005 R2=0x00000005 R3=0x00000000
;   R4=0x00000000 R5=0x00000000 R6=0x00000001 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 22 static, 22 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 5
LDM R2, 5
CMP R1, R2       ; Z = 1
JZ equal         ; taken, Z cleared
INC R3           ; wrong path
INC R4           ; wrong path
LDM R7, 0xBAD    ; wrong path
equal: JZ never  ; Z is 0 now: not taken
LDM R6, 1
HLT
never: LDM R7, 0xBAD
HLT
isr: RTI
int0: RTI
int1: RTI
