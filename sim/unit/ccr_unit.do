# Unit test: ccr_unit
# Run from the REPO ROOT in ModelSim:   do sim/unit/ccr_unit.do
do sim/compile.do
vcom -93 -work work tb/unit/ccr_unit_tb.vhd
vsim -t ns work.ccr_unit_tb
add wave -radix hexadecimal /ccr_unit_tb/*
run -all
