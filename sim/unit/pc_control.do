# Unit test: pc_control
# Run from the REPO ROOT in ModelSim:   do sim/unit/pc_control.do
do sim/compile.do
vcom -93 -work work tb/unit/pc_control_tb.vhd
vsim -t ns work.pc_control_tb
add wave -radix hexadecimal /pc_control_tb/*
run -all
