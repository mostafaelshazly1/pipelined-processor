; HLT on the wrong path
;
; JZ is predicted not taken, so the HLT after it is fetched and decoded, and
; the Halt flip-flop is set. One cycle later JZ resolves in EX2 as taken: the
; mispredict flushes the HLT and also clears Halt, so the program goes on at
; the target.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000000 R2=0x00000002 R3=0x00000000
;   R4=0x00000000 R5=0x00000000 R6=0x00000000 R7=0x00000000
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 18 static, 18 with DYN_PRED
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 1
SUB R1, R1, R1   ; Z = 1
JZ go            ; predicted not taken, actually taken
HLT              ; wrong path: sets Halt, then the mispredict clears it
go: LDM R2, 2
HLT
isr: RTI
int0: RTI
int1: RTI
