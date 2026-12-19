# Executed once after loading the test image in the GUI.
view wave
delete wave *
foreach {label path} {CLK clk Reset rst INTR.IN intr_in Halt dut/if_halted} {
    add wave -noupdate -label $label /processor_tb/$path
}
foreach {label path} {PC u_pc/pc_r SP u_sp/sp_r} {
    add wave -noupdate -label $label -radix hexadecimal /processor_tb/dut/$path
}
foreach {label bit} {Z 0 N 1 C 2} {
    add wave -noupdate -label $label /processor_tb/dut/u_ccr/ccr_r($bit)
}
for {set i 0} {$i < 8} {incr i} {
    add wave -noupdate -label R$i -radix hexadecimal /processor_tb/dut/u_regfile/regs($i)
}
add wave -noupdate -label IN.PORT -radix hexadecimal /processor_tb/in_port
add wave -noupdate -label OUT.PORT -radix hexadecimal /processor_tb/out_port
foreach {group label path} {
    Memory Address mem_addr_bus Memory Write mem_we Memory DataIn mem_din Memory DataOut mem_q
    Pipeline Stall hz_stall Pipeline Bubble hz_bubble Pipeline Flush flush Pipeline ForwardA ex1_fwd_a
    Pipeline ForwardB ex1_fwd_b Pipeline SwapPhase hz_swap_phase Pipeline WriteEnable wb_reg_write
    Pipeline Destination wb_wr_addr Pipeline WriteData wb_data
    Prediction Valid ex2_bht_upd_en Prediction Predicted exex_pred Prediction Taken ex2_bht_taken
    Prediction Miss ex2_mispredict Prediction Index ex2_bht_upd_idx
} {
    add wave -noupdate -group $group -label $label -radix hexadecimal /processor_tb/dut/$path
}
configure wave -namecolwidth 145 -valuecolwidth 110 -timelineunits ns
view memory
update
echo "Memory List: double-click ram under /processor_tb/dut/u_memory. Select hexadecimal address and data."
