# Run live TA BranchPrediction test (dynamic 2-bit BHT, DYN_PRED=true).
do sim/ta/compile.do
source sim/ta/common.tcl
ta_run BranchPredictionLive true live default
