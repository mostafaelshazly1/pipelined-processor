# Unit test: mem_stage
# Run from the REPO ROOT in ModelSim:   do sim/unit/mem_stage.do
do sim/compile.do
vcom -93 -work work tb/unit/mem_stage_tb.vhd
vsim -t ns work.mem_stage_tb
add wave -radix hexadecimal /mem_stage_tb/*
run -all
