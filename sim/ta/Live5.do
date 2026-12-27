# Run live TA 5-case test (SWAP, load-use, EX2 address forwarding).
do sim/ta/compile.do
source sim/ta/common.tcl
ta_run Live5 false live default
