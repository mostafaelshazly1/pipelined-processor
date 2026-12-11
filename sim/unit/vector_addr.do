# Unit test: vector_addr
# Run from the REPO ROOT in ModelSim:   do sim/unit/vector_addr.do
do sim/compile.do
vcom -93 -work work tb/unit/vector_addr_tb.vhd
vsim -t ns work.vector_addr_tb
add wave -radix hexadecimal /vector_addr_tb/*
run -all
