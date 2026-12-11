; Interrupt meets a mispredicted branch
;
; The corner case the design guards against. INTR.IN goes high in cycle 8,
; right after JZ issued, and the HW-INT is injected behind it. JZ was
; predicted not taken but is taken, so the mispredict flushes the HW-INT. The
; INTR flag only clears when the HW-INT passes EX2, so it is injected again at
; the branch target, and the target address is what gets pushed.
;
; EXPECTED after HLT (from docs/phase2/Pipeline_simulator.html):
;   R0=0x00000000 R1=0x00000000 R2=0x00000000 R3=0x00000000
;   R4=0x00000004 R5=0x00000005 R6=0x00000000 R7=0x000000EE
;   SP=4095  OUT.PORT=0x00000000  Z=0 N=0 C=0
;   cycles: 36 static, 36 with DYN_PRED
;   raise INTR.IN in cycle 8 (processor_tb generic INTR_CYCLE; cycle 1 = first cycle after reset)
;
.org 0
.word main      ; M[0]: reset vector
.word isr       ; M[1]: hardware interrupt
.word int0      ; M[2]: INT 0
.word int1      ; M[3]: INT 1
.org 0x10
main: LDM R1, 1
SUB R1, R1, R1   ; Z = 1
NOP
JZ target        ; predicted not taken, actually taken
INC R2           ; wrong path
INC R3           ; wrong path
HLT
target: LDM R4, 4
LDM R5, 5
HLT
isr: LDM R7, 0xEE
RTI
int0: RTI
int1: RTI
