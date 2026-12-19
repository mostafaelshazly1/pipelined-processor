# Run from Astra_FF_Reset. Optional: live followed by the IN values in hex.
set taMode check
set taValues default
if {$argc > 0} {set taMode $1}
if {$argc > 1} {
    if {$taMode ne "live"} {error "Input overrides require live mode"}
    set taValues {}
    for {set n 2} {$n <= $argc} {incr n} {lappend taValues [set $n]}
}
do sim/ta/compile.do
source sim/ta/common.tcl
ta_run BranchPrediction false $taMode $taValues

