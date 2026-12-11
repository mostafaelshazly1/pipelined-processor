# Unit test: ex2_mem_reg
# Run from the REPO ROOT in ModelSim:   do sim/unit/ex2_mem_reg.do
do sim/compile.do
vcom -93 -work work tb/unit/ex2_mem_reg_tb.vhd
vsim -t ns work.ex2_mem_reg_tb
add wave -radix hexadecimal /ex2_mem_reg_tb/*
run -all
