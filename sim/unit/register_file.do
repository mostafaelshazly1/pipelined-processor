# Unit test: register_file
# Run from the REPO ROOT in ModelSim:   do sim/unit/register_file.do
do sim/compile.do
vcom -93 -work work tb/unit/register_file_tb.vhd
vsim -t ns work.register_file_tb
add wave -radix hexadecimal /register_file_tb/*
run -all
