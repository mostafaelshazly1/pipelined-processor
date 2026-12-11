# System test: run one program on the whole processor.
# Run from the REPO ROOT in ModelSim:
#   do sim/system/run_program.do programs/build/basic.mem
# Optional 2nd argument: cycles to run (default 200).
# Assemble first:  python assembler/assembler.py programs/basic.asm

if {$argc < 1} {
  echo "usage: do sim/system/run_program.do <program.mem> ?cycles?"
  abort
}
set prog $1
set cycles 200
if {$argc >= 2} { set cycles $2 }

do sim/compile.do
vcom -93 -work work tb/system/processor_tb.vhd
# Add -gDYN_PRED=true to test the predictor, -gINTR_CYCLE=20 to raise an interrupt.
vsim -t ns work.processor_tb

mem load -infile $prog -format hex /processor_tb/dut/u_memory/ram
do sim/system/wave.do
run [expr {$cycles * 10}] ns
