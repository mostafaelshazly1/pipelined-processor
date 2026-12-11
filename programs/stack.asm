; PUSH and POP
;
; PUSH writes at SP, then SP − 1. POP does SP + 1 and reads there. The stored
; value comes through forwarding mux B. Each memory access also costs a fetch
; slot.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000011 R2=0x00000022 R3=0x00000022
;   R4=0x00000011 R5=0x00000033 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 21 static, 21 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 0x11
LDM R2, 0x22
PUSH R1          ; M[4095] = 0x11, SP = 4094
PUSH R2          ; M[4094] = 0x22, SP = 4093
POP R3           ; R3 = 0x22
POP R4           ; R4 = 0x11
ADD R5, R3, R4   ; needs R4 from the POP
HLT
isr: RTI
int0: RTI
int1: RTI
