# Sequence of IN values, then expected registers R0..R7, C N Z, and OUT writes.
# All data words and addresses are hex. Cycle numbers are decimal.
set inputs(OneOperand) {E 10}
set inputs(TwoOperand) {6 20}
set inputs(Memory) {10FE19 21FFFF E5F320 600}
set inputs(Branch) {30 50 100 300 FFFF FFFF 400}
set inputs(BranchPrediction) {}
set inputs(BranchLive) {20 70 150 2A0 AAAA BBBB 600}
set inputs(BranchPredictionLive) {}
set inputs(Live5) {}
set inputs(Live) {}
set expected(OneOperand) {{0 F FFFFFFEA 5 0 0 0 0} 010 {F FFFFFFEA}}
set expected(TwoOperand) {{0 0 1E0000 0 F328 FFFE 3 0} 100 {1E0000}}
set expected(Memory) {{600 10FE19 7F5 10FE19 7F5 7F5 0 0} 000 {}}
set expected(Branch) {{0 80 50 100 300 0 401 FFFF} 000 {FFFF 80}}
set expected(BranchPrediction) {{8 50 8 60 301 8 0 0} 000 {4 8 10 20 40 80 100 200 400 800 6 C 18 30 60 C0 180 300 301}}
# Timings are regression baselines measured on this six-stage RTL.
set timing(OneOperand) {21 0 0}
set timing(TwoOperand) {34 0 0}
set timing(Memory) {43 0 0}
set timing(Branch) {84 3 2}
set timing(BranchPrediction) {199 19 8}
set timing(BranchPredictionDynamic) {190 19 3}
set writes(Memory) {FFF=000007F5 FFE=0010FE19 650=000007F5 651=0010FE19 7F5=0010FE19 7F5=000007F5}
set writes(Branch) {FFF=00000300 FFE=00000033 FFF=00000403 FFF=00000405}
