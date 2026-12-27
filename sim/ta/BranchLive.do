# Run live TA Branch test. Optional: hex IN values to override defaults.
set taMode live
set taValues default
if {$argc > 0} {
    set taValues {}
    for {set n 1} {$n <= $argc} {incr n} {lappend taValues [set $n]}
}
do sim/ta/compile.do
source sim/ta/common.tcl
ta_run BranchLive false $taMode $taValues
