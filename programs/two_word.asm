; Two-word instructions and IR Hold
;
; Every instruction with an immediate takes two memory words. Watch IR Hold
; and the ImmWait pill: on word 1 HoldEn copies q, ImmWait is set and PC keeps
; running; in the ImmWait cycle Decode reads IR Hold and takes Imm straight
; from q, which now holds word 2. Each 2-word instruction costs one bubble.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000001 R2=0x00000194 R3=0x00000001
;   R4=0x0000BEEF R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 16 static, 16 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: INC R1
IADD R2, R1, 100   ; word 1 waits in IR Hold while word 2 is fetched
INC R3
SHL R2, 2
LDM R4, 0xBEEF
HLT
isr: RTI
int0: RTI
int1: RTI
