# Phase 1: as submitted

These are the files we submitted and discussed with the TA in Phase 1. **Do not edit them.** The current design is in [`../phase2/`](../phase2/).

| File | What |
|---|---|
| `Phase1_Report_T12.docx` | Phase 1 report |
| `T12_Schematic.drawio.xml` | Phase 1 schematic (open it in [draw.io](https://app.diagrams.net): *File → Open from → Device*) |
| `phase_1_Schematic_Diagram.drawio.svg` | the same schematic as an image (opens in any browser) |
| `Pipeline_simulator_phase1.html` | cycle-accurate simulator of the Phase 1 design (open it in a browser) |

## TA comments (Phase 1 discussion)

1. **Details of SP.** The report and schematic need more detail on the stack pointer.
2. **Optimization of HLT.**
3. **No two write ports in the register file: only one.** SWAP has to be solved with a single write port.
4. **Add a signal to the Forwarding Unit that tells it the operation is a SWAP, so it does not forward from EX1/EX2.** SWAP now takes two instructions.

How each comment was handled is in [`../phase2/README.md`](../phase2/README.md).
