; A loop: static vs dynamic prediction
;
; This scenario switches DYN_PRED on; switch it off to compare. Static: each
; of the 7 taken JN is a mispredict (3 bubbles): 74 cycles. Dynamic: the
; counter at PC[3:0] starts at 01, so the first JN is mispredicted; after that
; it says taken and JN jumps in its ImmWait cycle like a JMP (1 bubble). The
; last JN falls through, a mispredict from the taken side, so PC ← its PC
; field: 65 cycles.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000000 R2=0x00000000 R3=0x00000008
;   R4=0x00000000 R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000008  Z=1 N=0 C=1
;   cycles: 74 static, 65 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 0
IADD R1, R1, -8  ; R1 = -8
loop: INC R3
IADD R1, R1, 1   ; N = 1 while R1 < 0
JN loop          ; taken 7 times, then falls through
OUT R3
HLT
isr: RTI
int0: RTI
int1: RTI
