# Unit test: alu
# Run from the REPO ROOT in ModelSim:   do sim/unit/alu.do
do sim/compile.do
vcom -93 -work work tb/unit/alu_tb.vhd
vsim -t ns work.alu_tb
add wave -radix hexadecimal /alu_tb/*
run -all
