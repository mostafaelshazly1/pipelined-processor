"""Generate the four rehearsal cards. Run from Astra_FF_Reset with PyMuPDF."""
from pathlib import Path
import pymupdf as pdf
people=[
("Moaz Amr","Fetch, memory and interrupts","Memory",[
("Show the first fetch","Reset selects word 000. Its value 200 becomes PC. The assembler treats every TA address as hexadecimal. A load or store has priority over fetch on our single synchronous port."),
("Show the stack and RAM","In Memory List, double-click ram under u_memory. PUSH writes 7F5 at FFF and 10FE19 at FFE. POP moves SP back to FFF. The old words remain until another write replaces them."),
("Explain both branch paths","In Branch, INT 0 uses vector 002 and RTI restores flags. The first taken JZ clears Z, so the following JZ falls through. The hardware interrupt vector at 001 is unused here."),
("Compare the predictors","Run BranchPrediction and BranchPredictionDynamic. Both retire 19 conditional branches. Misses fall from 8 to 3 and completion falls from 199 to 190 cycles. Both end at OUT = 301.")],
"Change both 50(R0) offsets to 52(R0). The first data store moves from 650 to 652 and R4 still loads 7F5. Verify it in Memory List."),
("Mostafa Elshazly","Decode and register file","TwoOperand",[
("Trace the two SWAP issues","AND clears R6. R1 still holds 6. Watch SwapPhase, Destination, WriteEnable and WriteData. Decode issues two moves. The final pair is R6 = 6 and R1 = 0 before the shifts."),
("Explain the hazard","The second move needs the original operand. Explain why forwarding the first SWAP result from EX1/EX2 into SWAP-B would destroy that value. MOV R3,R1 must then leave R3 at zero."),
("Defend the read ports","R0 through R7 occupy 256 resettable flip-flops with zero RAM and zero DSPs. Falling-edge WB writes make new values visible in EX1 without a FWD_WB mux, while EX1 reads R0 through R7 with factored 5-LUT muxes."),
("Explain instruction length","LDM and IADD read a second word. Decode holds the header while memory supplies the immediate. Reset, flush or bubble select the NOP control ROM address on issue.")],
"Run do sim/ta/TwoOperand.do live 6 21. Predict R2 = 1001F before SHL. After both left shifts the output is 001F0000."),
("Youssif Ahmed","Execution, flags and forwarding","TwoOperand",[
("Follow the arithmetic","R3 = FFFC and R4 = F322. IADD produces FFFE. Adding 6 gives F328 in R4. SUB writes CD6 to R6, then AND with zero clears it. Watch the forwarding controls."),
("Separate CMP from SUB","CMP R4,R5 is negative. CMP R4,R4 sets Z. Neither writes a register. In OneOperand, INC of FFFFFFFF wraps to zero with carry. SETC changes only C."),
("Walk through the shifter","R6 goes from 6 to 60 to 3. R2 goes from 1001E to 800F0000 to 001E0000. The last SHL shifts a one out of bit 31, so C = 1. Explain the 5-stage pure-LUT bidirectional barrel shifter with PASSB in st4 and NOT in st3."),
("Explain the load dependency","In Memory, LDD R4,50(R0) produces 7F5. The next store needs R4 as its address base. Follow Stall, Bubble and ForwardA until the loaded value is available.")],
"Change SHL R2,0F to SHL R2,0E. Before the final shift R2 is 40078000. Predict final OUT = 800F0000, N = 1 and C = 0."),
("Mahmoud Aboelelaa","Integration, assembly and Quartus","OneOperand",[
("Start with a fresh image","Each DO file invokes Python with --ta-hex. Bare 200 means hex 200, including the reset vector. ModelSim loads the generated .mem. Quartus uses programs/build/basic.mif separately."),
("Show the IN and OUT events","An unflushed EX1 IN consumes the next value. Inputs E and 10 give OUT writes 0000000F and FFFFFFEA. The script checks WB events, including repeated equal values."),
("Explain the stop condition","The clock period is 10 ns. Reset covers one rising edge. Six consecutive halted samples let older instructions finish. A live run skips golden comparisons. The checked run validates final state and ordered writes."),
("Show the fitter","Open quartus/processor.qpf in Quartus Prime Lite. Show 547 ALMs, 653 registers, 16 M10Ks (main memory only) and 0 DSPs. The register file uses 256 FFs and zero RAM. Pin and timing warnings remain. This is an area result.")],
"Run do sim/ta/OneOperand.do live 1 2. The outputs become 00000002 and FFFFFFF8. Rerun without arguments to restore the original inputs.")]
out=Path('output/pdf')
out.mkdir(parents=True,exist_ok=True)
navy=(.06,.14,.24)
teal=(.0,.40,.39)
grey=(.24,.31,.38)
def label(x,y,s,size=11,c=navy,font='helv'):
    assert pdf.get_text_length(s,fontname=font,fontsize=size)+x < 580, s
    p.insert_text((x,y),s,fontname=font,fontsize=size,color=c)
def body(y,s,h=62):
    assert p.insert_textbox((43,y,552,y+h),s,fontsize=11.4,fontname='helv',color=grey,lineheight=1.23)>=0,s
for index,(person,role,case,topics,edit) in enumerate(people):
    d=pdf.open()
    p=d.new_page(width=595,height=842)
    p.draw_rect((0,0,595,146),color=None,fill=navy)
    label(42,33,'CMPS 301    /    TEAM 12                                      TA DISCUSSION     /     '+chr(65+index),11,(.57,.89,.82),'hebo')
    label(42,80,person,28,(1,1,1),'hebo')
    label(43,111,role,14,(.84,.90,.96))
    label(43,177,'START IN ASTRA_FF_RESET    /    MODELSIM TRANSCRIPT',10,teal,'hebo')
    label(43,201,'do sim/ta/'+case+'.do',14,navy,'cobo')
    for i,(title,s) in enumerate(topics):
        y=241+93*i
        label(43,y,'0'+str(i+1)+'    '+title,14,teal,'hebo')
        body(y+9,s,64)
    p.draw_rect((30,602,565,728),color=None,fill=(.92,.97,.96))
    label(43,627,'LIVE EDIT    /    PREDICT BEFORE RUNNING',10,teal,'hebo')
    body(639,edit,58)
    label(43,710,'do sim/ta/'+case+'.do live'+['',' 6 21','',' 1 2'][index],11,navy,'cobo')
    body(747,'Edit the local TestCases copy, save and rerun. Undo the edit and run the checked DO file again. All data and addresses are hexadecimal. Cycle counts are decimal.')
    label(43,813,'ASTRA_FF_RESET     /     STATIC 547 ALMs (0 DSP, 16 M10K)                      QUARTUS LITE',10,teal,'hebo')
    d.save(out/(person.replace(' ','-')+'.pdf'),deflate=True)
    d.close()
