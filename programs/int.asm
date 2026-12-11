; INT instruction and RTI
;
; INT 1 is 2 words and stops fetch in its ImmWait cycle. In EX2 it saves the
; flags; in MEM it pushes the address after its word 2. In WB it raises
; VecRead (the memory reads M[2 + 1] = M[3]) and LoadPC follows one cycle
; later because the read is synchronous. RTI restores the flags, so the JZ
; after INT still sees Z = 1.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000003 R2=0x00000000 R3=0x00000000
;   R4=0x00000000 R5=0x00000078 R6=0x00000001 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 35 static, 35 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 3
SUB R2, R1, R1   ; Z = 1
INT 1            ; pushes the address after its word 2, PC = M[3]
JZ ok            ; flags restored by RTI: taken
LDM R7, 0xBAD
HLT
ok: LDM R6, 1
HLT
isr: RTI
int0: RTI
int1: LDM R5, 0x77
INC R5           ; Z = 0 inside the handler
RTI
