# Testbenches

- `unit/<name>_tb.vhd`: one per RTL entity. Each one instantiates the DUT, makes the clock and reset, and has a `check(cond, "msg")` procedure. Write the test cases listed in its header.
- `system/processor_tb.vhd`: the whole CPU. Generics: `DYN_PRED`, `IN_VALUE` (IN.PORT), `INTR_CYCLE` (cycle to pulse INTR.IN, −1 = never).

Pass = the last line says `0 errors`. Testbench code may use `wait`, `after`, `report`, and file I/O. RTL may not.
