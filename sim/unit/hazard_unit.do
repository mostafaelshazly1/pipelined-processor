# Unit test: hazard_unit
# Run from the REPO ROOT in ModelSim:   do sim/unit/hazard_unit.do
do sim/compile.do
vcom -93 -work work tb/unit/hazard_unit_tb.vhd
vsim -t ns work.hazard_unit_tb
add wave -radix hexadecimal /hazard_unit_tb/*
run -all
