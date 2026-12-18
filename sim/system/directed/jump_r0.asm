; JMP must take its target from word 2. The fall-through must never write R7.
; R0 is writable. The increment must read 5 and OUT must receive 6.
;
; EXPECTED after HLT
;   R0=0x00000006 R1=0x00000000 R2=0x00000000 R3=0x00000000
;   R4=0x00000000 R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000006  Z=0 N=0 C=0
;   cycles: 15 static, 15 with DYN_PRED
;
.org 0
.word main
.word isr
.word isr
.word isr
.org 0x10
main: LDM R0, 5
JMP target
INC R7
HLT
.org 0x30
target: INC R0
OUT R0
HLT
isr: RTI
