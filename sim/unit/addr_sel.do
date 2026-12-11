# Unit test: addr_sel
# Run from the REPO ROOT in ModelSim:   do sim/unit/addr_sel.do
do sim/compile.do
vcom -93 -work work tb/unit/addr_sel_tb.vhd
vsim -t ns work.addr_sel_tb
add wave -radix hexadecimal /addr_sel_tb/*
run -all
