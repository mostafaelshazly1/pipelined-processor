# The waveform for the demo. The spec asks for MAIN SIGNALS ONLY:
# CLK, Reset, Interrupt, PC, SP, Flags, R0-R7, IN.PORT, OUT.PORT.
# Keep it clean. Paths depend on the required instance names in rtl/top/processor.vhd.
onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -label CLK      /processor_tb/clk
add wave -noupdate -label Reset    /processor_tb/rst
add wave -noupdate -label INTR.IN  /processor_tb/intr_in
add wave -noupdate -label PC       -radix hexadecimal /processor_tb/dut/u_pc/pc_r
add wave -noupdate -label SP       -radix unsigned    /processor_tb/dut/u_sp/sp_r
add wave -noupdate -label "Flags (C N Z)" /processor_tb/dut/u_ccr/ccr_r
add wave -noupdate -label R0 -radix hexadecimal /processor_tb/dut/u_regfile/regs(0)
add wave -noupdate -label R1 -radix hexadecimal /processor_tb/dut/u_regfile/regs(1)
add wave -noupdate -label R2 -radix hexadecimal /processor_tb/dut/u_regfile/regs(2)
add wave -noupdate -label R3 -radix hexadecimal /processor_tb/dut/u_regfile/regs(3)
add wave -noupdate -label R4 -radix hexadecimal /processor_tb/dut/u_regfile/regs(4)
add wave -noupdate -label R5 -radix hexadecimal /processor_tb/dut/u_regfile/regs(5)
add wave -noupdate -label R6 -radix hexadecimal /processor_tb/dut/u_regfile/regs(6)
add wave -noupdate -label R7 -radix hexadecimal /processor_tb/dut/u_regfile/regs(7)
add wave -noupdate -label IN.PORT  -radix hexadecimal /processor_tb/in_port
add wave -noupdate -label OUT.PORT -radix hexadecimal /processor_tb/out_port
TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 140 -valuecolwidth 110 -timelineunits ns
update
