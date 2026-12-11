; CALL and RET
;
; CALL is 2 words and jumps in its ImmWait cycle (JumpID), so one fetched word
; is thrown away; in MEM it pushes its PC field, the address after word 2. RET
; pops it (SP + 1, then read) and LoadPC copies q into PC in its WB cycle.
; Fetch is stopped while RET is in flight: 5 lost slots.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x0000000C R2=0x00000000 R3=0x00000000
;   R4=0x00000000 R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x0000000C  Z=0 N=0 C=0
;   cycles: 24 static, 24 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 1
CALL sub         ; pushes the address after its word 2
INC R1           ; runs after the return
OUT R1
HLT
sub: IADD R1, R1, 10
RET
isr: RTI
int0: RTI
int1: RTI
