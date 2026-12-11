# Unit test: instr_sel
# Run from the REPO ROOT in ModelSim:   do sim/unit/instr_sel.do
do sim/compile.do
vcom -93 -work work tb/unit/instr_sel_tb.vhd
vsim -t ns work.instr_sel_tb
add wave -radix hexadecimal /instr_sel_tb/*
run -all
