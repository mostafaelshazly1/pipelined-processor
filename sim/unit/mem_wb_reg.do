# Unit test: mem_wb_reg
# Run from the REPO ROOT in ModelSim:   do sim/unit/mem_wb_reg.do
do sim/compile.do
vcom -93 -work work tb/unit/mem_wb_reg_tb.vhd
vsim -t ns work.mem_wb_reg_tb
add wave -radix hexadecimal /mem_wb_reg_tb/*
run -all
