# Unit test: id_ex1_reg
# Run from the REPO ROOT in ModelSim:   do sim/unit/id_ex1_reg.do
do sim/compile.do
vcom -93 -work work tb/unit/id_ex1_reg_tb.vhd
vsim -t ns work.id_ex1_reg_tb
add wave -radix hexadecimal /id_ex1_reg_tb/*
run -all
