# Unit test: ex1_ex2_reg
# Run from the REPO ROOT in ModelSim:   do sim/unit/ex1_ex2_reg.do
do sim/compile.do
vcom -93 -work work tb/unit/ex1_ex2_reg_tb.vhd
vsim -t ns work.ex1_ex2_reg_tb
add wave -radix hexadecimal /ex1_ex2_reg_tb/*
run -all
