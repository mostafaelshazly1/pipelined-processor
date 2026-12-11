; Reset and a hazard-free run
;
; Out of reset the memory has already read M[0]; in cycle 1 LoadPC copies it
; into PC and the first word is fetched in cycle 2. LDM is a 2-word
; instruction: in its first Decode cycle (D1) word 1 waits in IR Hold, a
; bubble goes to EX1 and word 2 is fetched; next cycle it issues with Imm = q.
; INC, NOT and ADD are one word and issue in their first Decode cycle.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000005 R2=0x00000007 R3=0x0000000C
;   R4=0x00000000 R5=0x00000001 R6=0xFFFFFFFF R7=0x00000000
;   SP=4095  OUT.PORT=0x0000000C  Z=0 N=0 C=0
;   cycles: 16 static, 16 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 5    ; 2 words: word 2 holds the 5
LDM R2, 7
INC R5
NOT R6
ADD R3, R1, R2
OUT R3
HLT
isr: RTI
int0: RTI
int1: RTI
