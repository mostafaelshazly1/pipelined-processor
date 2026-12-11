# Unit test: sp_unit
# Run from the REPO ROOT in ModelSim:   do sim/unit/sp_unit.do
do sim/compile.do
vcom -93 -work work tb/unit/sp_unit_tb.vhd
vsim -t ns work.sp_unit_tb
add wave -radix hexadecimal /sp_unit_tb/*
run -all
