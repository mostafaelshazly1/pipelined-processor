# Unit test: bht
# Run from the REPO ROOT in ModelSim:   do sim/unit/bht.do
do sim/compile.do
vcom -93 -work work tb/unit/bht_tb.vhd
vsim -t ns work.bht_tb
add wave -radix hexadecimal /bht_tb/*
run -all
