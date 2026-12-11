# Unit test: memory
# Run from the REPO ROOT in ModelSim:   do sim/unit/memory.do
do sim/compile.do
vcom -93 -work work tb/unit/memory_tb.vhd
vsim -t ns work.memory_tb
add wave -radix hexadecimal /memory_tb/*
run -all
