; Flags, shifts and JC
;
; CCR is written at the end of EX1. SHL sets C to the last bit shifted out;
; NOT and AND set only Z and N; INC can carry; SHR leaves C alone; SETC forces
; C = 1; JC then jumps and ClrFlag clears C.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000001 R2=0x00000000 R3=0x00000000
;   R4=0x00000000 R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 24 static, 24 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 0xC000
SHL R1, 16       ; R1 = 0xC0000000, N = 1, C = 0
SHL R1, 1        ; R1 = 0x80000000, C = 1 (bit shifted out)
NOT R2           ; R2 = 0xFFFFFFFF, N = 1
INC R2           ; R2 = 0, Z = 1, C = 1
SHR R1, 31       ; R1 = 1
SETC             ; C = 1
JC done          ; taken, C cleared
LDM R7, 0xBAD
done: HLT
isr: RTI
int0: RTI
int1: RTI
