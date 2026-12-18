# Team 12 | Ten-minute rehearsal

Begin in Astra_FF_Reset. Keep ModelSim, a text editor and the Quartus project ready. Use [the demo commands](../../TA_DEMO.md). Individual rehearsal cards are in output/pdf. Keep the original TA sources as a backup.

| Time | Speaker | Show and explain |
| --- | --- | --- |
| 0–2 min | Mahmoud | Run OneOperand. Explain the hex assembler, word 000, EX1 input sequence and two OUT updates. Repeat with live 1 2 and predict the changes. |
| 2–4 min | Mostafa | Run TwoOperand. Show SWAP phase, the two writes and the MOV result. Explain why 22 DSPs can select from 256 register bits without RAM. |
| 4–6 min | Youssif | Use the same trace to explain CMP, carry on the final shift and forwarding. Run Memory to show when the load result becomes available. |
| 6–9 min | Moaz | Open ram in Memory List. Explain stack addresses and the two writes to 7F5. Show Branch and why RTI restores flags. Compare both prediction runs using the saved transcript if time is short. |
| 9–10 min | Mahmoud | Show the 16.1 Flow Summary, device and register-file row. Explain the DSP and timing tradeoff. Start a fresh compile earlier if a live rerun is requested. |

Everyone rehearses a change. Mahmoud changes IN values. Mostafa changes R2's input from 20 to 21. Youssif changes the first R2 shift to 0E. Moaz changes both 50(R0) offsets to 52(R0). Predict the new result before running. Restore the original, save and require TA PASS again.

If asked about limits, distinguish the ranked static result from the bonus build. The TA programs passed in RTL simulation. They do not certify board timing or confirm that auxiliary ROMs and DSP selection are allowed. Keep the explanations of the 12-bit PC and SP and the immediate-cycle branch redirect ready.
