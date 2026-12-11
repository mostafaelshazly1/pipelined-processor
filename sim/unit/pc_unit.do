# Unit test: pc_unit
# Run from the REPO ROOT in ModelSim:   do sim/unit/pc_unit.do
do sim/compile.do
vcom -93 -work work tb/unit/pc_unit_tb.vhd
vsim -t ns work.pc_unit_tb
add wave -radix hexadecimal /pc_unit_tb/*
run -all
