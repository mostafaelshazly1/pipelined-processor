# Run live TA BranchPrediction test (static prediction, DYN_PRED=false).
do sim/ta/compile.do
source sim/ta/common.tcl
ta_run BranchPredictionLive false live default
