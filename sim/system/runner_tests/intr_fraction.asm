; NEGATIVE FIXTURE for run_all.do: the INTR cycle is 9.5 (not a whole number)
; run_all.do must report it as FAIL (MALFORMED) before simulating it.
;
; EXPECTED after HLT:
;   R0=0x00000000 R1=0x00000000 R2=0x00000000 R3=0x00000000
;   R4=0x00000000 R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 8 static, 8 with DYN_PRED
;   raise INTR.IN in cycle 9.5
;
.org 0
.word main
.word isr
.word int0
.word int1
.org 0x10
main: HLT
isr: RTI
int0: RTI
int1: RTI
