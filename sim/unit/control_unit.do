# Unit test: control_unit
# Run from the REPO ROOT in ModelSim:   do sim/unit/control_unit.do
do sim/compile.do
vcom -93 -work work tb/unit/control_unit_tb.vhd
vsim -t ns work.control_unit_tb
add wave -radix hexadecimal /control_unit_tb/*
run -all
