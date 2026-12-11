# Unit test: int_reset_halt
# Run from the REPO ROOT in ModelSim:   do sim/unit/int_reset_halt.do
do sim/compile.do
vcom -93 -work work tb/unit/int_reset_halt_tb.vhd
vsim -t ns work.int_reset_halt_tb
add wave -radix hexadecimal /int_reset_halt_tb/*
run -all
