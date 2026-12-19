# Team 12 | Ten-minute rehearsal

Begin in Astra_FF_Reset. Keep ModelSim, a text editor and the Quartus project ready. Use [the demo commands](../../TA_DEMO.md). Individual rehearsal cards are in output/pdf. Keep the original TA sources as a backup.

| Time | Speaker | Show and explain |
| --- | --- | --- |
| 0–2 min | Mahmoud | Run OneOperand. Explain the hex assembler, word 000, EX1 input sequence and two OUT updates. Repeat with live 1 2 and predict the changes. |
| 2–4 min | Mostafa | Run TwoOperand. Show SWAP phase, the two writes and the MOV result. Explain why R0–R7 stay in 256 flip-flops (zero RAM, zero DSPs) with falling-edge WB write and EX1 LUT read + factored 5-LUT forwarding muxes. |
| 4–6 min | Youssif | Use the same trace to explain CMP, carry on the final shift and forwarding. Run Memory to show when the load result becomes available. |
| 6–9 min | Moaz | Open ram in Memory List. Explain stack addresses and the two writes to 7F5. Show Branch and why RTI restores flags. Compare both prediction runs using the saved transcript if time is short. |
| 9–10 min | Mahmoud | Show the Flow Summary, device and register-file row (547 ALMs, 653 registers, 0 DSPs, 16 M10Ks = main memory only; u_regfile = 256 FFs / 0 RAM). Start a fresh compile earlier if a live rerun is requested. |

Everyone rehearses a change. Mahmoud changes IN values. Mostafa changes R2's input from 20 to 21. Youssif changes the first R2 shift to 0E. Moaz changes both 50(R0) offsets to 52(R0). Predict the new result before running. Restore the original, save and require TA PASS again.

If asked about limits, distinguish the ranked static result (547 ALMs, 85.13 MHz) from the bonus dynamic build (`DYN_PRED = true`). Both use 0 DSPs, 0 MLABs, and only the 16 M10Ks of the single main memory (`u_memory`), keeping the register file purely in 256 flip-flops. The TA programs passed in RTL simulation; they do not certify board timing. Keep the explanations of the 12-bit PC and SP and the immediate-cycle branch redirect ready.
