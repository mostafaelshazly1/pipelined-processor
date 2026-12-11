# Unit test: forwarding_unit
# Run from the REPO ROOT in ModelSim:   do sim/unit/forwarding_unit.do
do sim/compile.do
vcom -93 -work work tb/unit/forwarding_unit_tb.vhd
vsim -t ns work.forwarding_unit_tb
add wave -radix hexadecimal /forwarding_unit_tb/*
run -all
