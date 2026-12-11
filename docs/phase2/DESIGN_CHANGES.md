# Design changes after Phase 1

The Phase 2 report must list every change from the Phase 1 report (`../phase1/Phase1_Report_T12.docx`). Add one row per new change, in the same PR that makes it.

| # | Change | Why | Where |
|---|---|---|---|
| 1 | SP described in detail: 12-bit, reset 4095, used only in EX2, SPOp / SPWrite / AddrSrc | TA comment 1 | report §1.2, schematic SP block |
| 2 | HLT handled in Decode: Halt FF set at once, cleared by reset or mispredict; IsHLT removed from the pipeline | TA comment 2 | `int_reset_halt`, `control_unit` |
| 3 | Register file has **one** write port; Rsrcidx, MEM/WB Data2 and RegWrite2 removed | TA comment 3 | `register_file`, pipeline registers |
| 4 | SWAP split in Decode into SWAP-A and SWAP-B (SwapPhase FF, Rdst mux) | TA comment 3 | `hazard_unit`, `control_unit`, top |
| 5 | New control bit SwapB (EX1): the forwarding unit skips EX1/EX2 for SWAP-B | TA comment 4 | `forwarding_unit` |
| 6 | Hazard unit also reads Rdst/MemRead of the instruction in EX2 (load-use at distance 1 needs 2 stalls) | missing wire found in review | `hazard_unit` |
| 7 | IntClr = EX1/EX2.IsIntVec · HWIntInFlight clears the INTR latch; HWIntInFlight cleared on flush; a new edge wins | missing wire found in review | `int_reset_halt` |
| 8 | WB tells HW-INT from INT by delaying IntClr 2 cycles (EX2 → MEM → WB never stall) | gap found while writing the skeleton | `int_reset_halt` |
| 9 | ID/EX1 keeps Imm[16:0] only; bits 31:17 rebuilt from bit 16 | area (ALMs) | `id_ex1_reg`, top |
| 10 | ALU uses one adder and one left shifter (SHR = reverse, SHL, reverse) | area (ALMs) | `alu` |
| 11 | New sizes: ctrl 28/17/8/5; ID/EX1 130, EX1/EX2 108, EX2/MEM 99, MEM/WB 40 (131/109 with DYN_PRED) | result of 2–9 | `cpu_pkg`, pipeline registers |
