# Unit test: addr_calc
# Run from the REPO ROOT in ModelSim:   do sim/unit/addr_calc.do
do sim/compile.do
vcom -93 -work work tb/unit/addr_calc_tb.vhd
vsim -t ns work.addr_calc_tb
add wave -radix hexadecimal /addr_calc_tb/*
run -all
