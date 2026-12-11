# Unit test: branch_unit
# Run from the REPO ROOT in ModelSim:   do sim/unit/branch_unit.do
do sim/compile.do
vcom -93 -work work tb/unit/branch_unit_tb.vhd
vsim -t ns work.branch_unit_tb
add wave -radix hexadecimal /branch_unit_tb/*
run -all
