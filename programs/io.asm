; IN and OUT
;
; IN takes IN.PORT in EX1 through the InSel mux, so it forwards like any ALU
; result. OUT only writes OUT.PORT in WB, so a flushed OUT can never reach the
; pins.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00001235 R2=0x00000000 R3=0x00000000
;   R4=0x00000000 R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x00001235  Z=0 N=0 C=0
;   cycles: 11 static, 11 with DYN_PRED
;   run with IN.PORT = 0x00001234 (processor_tb generic IN_VALUE)
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: IN R1          ; IN.PORT = 0x1234
INC R1           ; forwarded from EX1/EX2
OUT R1           ; OUT.PORT = 0x1235 in WB
HLT
isr: RTI
int0: RTI
int1: RTI
