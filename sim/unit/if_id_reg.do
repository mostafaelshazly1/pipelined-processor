# Unit test: if_id_reg
# Run from the REPO ROOT in ModelSim:   do sim/unit/if_id_reg.do
do sim/compile.do
vcom -93 -work work tb/unit/if_id_reg_tb.vhd
vsim -t ns work.if_id_reg_tb
add wave -radix hexadecimal /if_id_reg_tb/*
run -all
