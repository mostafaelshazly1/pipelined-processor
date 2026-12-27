# Run live TA 9-case test (includes 3 INTR.IN pulses at +20, +51, +83 cycles after case 7 prints 70).
do sim/ta/compile.do
source sim/ta/common.tcl
ta_run Live false live default
