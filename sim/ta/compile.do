if {[runStatus] ne "invalid"} {catch {quit -sim}}
do sim/compile.do
vcom -93 -work work tb/system/processor_tb.vhd
