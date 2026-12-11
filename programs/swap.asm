; SWAP as two MOVs (one write port)
;
; SWAP stays in Decode for two cycles. SWAP-A = MOV R1 ← R2. SWAP-B = MOV R2 ←
; old R1: it carries SwapB = 1, so the forwarding unit skips EX1/EX2 (where
; SWAP-A's new R1 sits) but still takes the old R1 from EX2/MEM, where INC R1
; is. SUB right behind gets both new values by normal forwarding, with no
; stall.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000009 R2=0x00000006 R3=0x00000003
;   R4=0x00000000 R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000003  Z=0 N=0 C=0
;   cycles: 17 static, 17 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 5
LDM R2, 9
INC R1           ; R1 = 6
SWAP R1, R2      ; SWAP-A: R1 = 9, SWAP-B: R2 = old R1 = 6
SUB R3, R1, R2   ; 9 − 6 = 3, both forwarded, no stall
OUT R3
HLT
isr: RTI
int0: RTI
int1: RTI
