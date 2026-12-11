# Unit test: wb_stage
# Run from the REPO ROOT in ModelSim:   do sim/unit/wb_stage.do
do sim/compile.do
vcom -93 -work work tb/unit/wb_stage_tb.vhd
vsim -t ns work.wb_stage_tb
add wave -radix hexadecimal /wb_stage_tb/*
run -all
