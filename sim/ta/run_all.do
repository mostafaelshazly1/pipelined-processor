do sim/ta/compile.do
source sim/ta/common.tcl
set failures {}
foreach name {OneOperand TwoOperand Memory Branch BranchPrediction} {
    foreach dyn {false true} {
        if {[catch {ta_run $name $dyn check} reason]} {
            echo "TA FAIL $name $dyn $reason"
            lappend failures "$name/$dyn"
        }
    }
}
foreach name {BranchLive BranchPredictionLive Live5 Live} {
    foreach dyn {false true} {
        if {[catch {ta_run $name $dyn live} reason]} {
            echo "TA FAIL $name $dyn $reason"
            lappend failures "$name/$dyn"
        }
    }
}
if {[llength $failures]} {
    if {[batch_mode]} {quit -f -code 1}
    error "TA failures $failures"
}
echo "TA ALL PASS 18/18 (10 checked + 8 live)"
