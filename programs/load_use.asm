; Load-use stall
;
; Load data only exists on q in the load's WB cycle. ADD right behind the
; first LDD stalls 2 cycles; ADD one instruction after the second LDD stalls 1
; cycle. IR Hold keeps the stalled instruction while q changes. Each LDD also
; takes the memory port in its MEM cycle, which costs one more fetch slot.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000015 R2=0x00000040 R3=0x0000002A
;   R4=0x00000064 R5=0x000000C8 R6=0xFFFFFFFF R7=0x00000000
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 22 static, 22 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R2, 0x40
LDD R1, 0(R2)    ; R1 = M[0x40] = 21
ADD R3, R1, R1   ; right behind the load
LDD R4, 1(R2)    ; R4 = M[0x41] = 100
NOT R6
ADD R5, R4, R4   ; one instruction later
HLT
isr: RTI
int0: RTI
int1: RTI
.org 0x40
.word 21
.word 100
