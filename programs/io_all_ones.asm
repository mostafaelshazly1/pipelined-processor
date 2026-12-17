; IN.PORT with every bit set (bit 31 must reach the register file)
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000000 R2=0x00000000 R3=0x00000000
;   R4=0x00000000 R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0xFFFFFFFF  Z=1 N=0 C=1
;   cycles: 11 static, 11 with DYN_PRED
;   run with IN.PORT = 0xFFFFFFFF (processor_tb generic IN_VALUE)
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: IN R1          ; R1 = 0xFFFFFFFF (all 32 bits of IN.PORT)
OUT R1
INC R1           ; wraps to 0: Z = 1, C = 1
HLT
isr: RTI
int0: RTI
int1: RTI
