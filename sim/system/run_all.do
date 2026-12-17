# Self-checking system regression, static (DYN_PRED = false) and bonus (DYN_PRED = true) builds.
# Run from the REPO ROOT in ModelSim:
#   do sim/system/run_all.do              every programs/*.asm and programs/ta/*.asm
#   do sim/system/run_all.do <dir> ...    only the .asm files in the given folders
# Batch (exit code 1 on any FAIL or ASM ERROR):
#   vsim -c -do "do sim/system/run_all.do; quit -f"
#
# For each source file:
#   1. Assemble it into its own folder (programs/build/, programs/build/ta/, or <dir>/build/).
#      The old image is deleted first: if assembly fails the program is an ASM ERROR and is
#      never simulated, so a stale image can not pass for it.
#   2. Read the leading comment block. With an "EXPECTED" line, these fields are REQUIRED, each
#      EXACTLY ONCE, and each value must be a whole token (spaces around '=' and 0x/0X are fine):
#        R0..R7 = 0x<1-8 hex>   SP = <0-4095 or 0x hex>   OUT.PORT = 0x<1-8 hex>   Z/N/C = 0|1
#        cycles: <static> static, <dynamic> with DYN_PRED
#      Missing, repeated or partly valid (e.g. 0X0G) fields make the program a FAIL (MALFORMED).
#      Optional inputs: "raise INTR.IN in cycle <n>" and "IN.PORT = 0x<1-8 hex>" (default 0x1234,
#      only when absent). If given, they must be valid too.
#   3. Simulate after a 1-cycle reset, one cycle at a time. A program is COMPLETE at the cycle
#      where Halt (u_irh/halt_r) has been 1 for 6 cycles in a row: the HLT set it 5 cycles
#      earlier and every older instruction has left WB. This is the same cycle count the
#      reference simulator prints, so the check is EXACT: finishing earlier or later fails.
#      Then R0-R7, SP, Z N C, OUT.PORT are compared.
#   A program without an EXPECTED block is UNCHECKED: it runs until complete (or MAX_CYCLES,
#   reported as TIMEOUT) and its final state is printed. UNCHECKED never counts as a pass.

set MAX_CYCLES 2000
set DRAIN 6

if {$argc > 0} {
  set dirs {}
  for {set i 1} {$i <= $argc} {incr i} { lappend dirs [set $i] }
} else {
  set dirs {programs programs/ta}
}

do sim/compile.do
vcom -93 -work work tb/system/processor_tb.vhd

proc ex {sig radix} { return [string trim [examine -radix $radix $sig]] }

# Leading block of comment and blank lines (stops at the first code line).
proc header_lines {path} {
  set f [open $path r]; set hdr {}
  while {[gets $f line] >= 0} {
    if {[regexp {^\s*$} $line] || [regexp {^\s*;} $line]} { lappend hdr $line } else { break }
  }
  close $f
  return [join $hdr "\n"]
}

proc out_dir {asm} {
  set d [file dirname $asm]
  if {$d eq "programs"} { return programs/build }
  if {$d eq "programs/ta"} { return programs/build/ta }
  return $d/build
}

# One "<key> = <value>" in $text. The key must appear exactly once, and the value must be a
# whole token matching $vre (followed by blank, ',', ';', ')' or the end). Errors are messages.
proc field {text key vre} {
  set kre "(?:^|\[^A-Za-z0-9_.\])${key}\\s*="
  set name [string map {\\ {}} $key]
  set n [regexp -all -nocase -- $kre $text]
  if {$n == 0} { return -code error "no $name = ..." }
  if {$n > 1}  { return -code error "$name is given $n times" }
  if {![regexp -nocase -- "${kre}\\s*(${vre})(?=\[\\s,;)\]|$)" $text -> v]} {
    return -code error "$name has a malformed value"
  }
  return $v
}
proc hexval {v} { return [expr {[string range $v 2 end] eq "" ? 0 : "0x[string range $v 2 end]" + 0}] }

# Parse the EXPECTED block (from "EXPECTED" to the end of the header). Returns a dict, or an
# error message starting with "MALFORMED". Every field is required, given once, and validated.
proc parse_expected {hdr} {
  set exp [string range $hdr [string first EXPECTED $hdr] end]
  set e [dict create]
  if {[catch {
    for {set r 0} {$r < 8} {incr r} { dict set e R$r [hexval [field $exp "R$r" {0x[0-9a-f]{1,8}}]] }
    set v [field $exp SP {0x[0-9a-f]{1,3}|[0-9]{1,4}}]
    dict set e SP [expr {[string match -nocase 0x* $v] ? [hexval $v] : [scan $v %d]}]
    if {[dict get $e SP] > 4095} { error "SP = $v does not fit 12 bits" }
    dict set e OUT [hexval [field $exp {OUT\.PORT} {0x[0-9a-f]{1,8}}]]
    foreach fl {Z N C} { dict set e $fl [field $exp $fl {[01]}] }
    set cre {(?:^|[^A-Za-z0-9_.])cycles\s*:\s*([0-9]+)\s*static\s*,\s*([0-9]+)\s*with\s+DYN_PRED(?=[\s,;)]|$)}
    set n [regexp -all -nocase -- {[A-Za-z0-9_]*cycles\s*:} $exp]
    if {$n != 1 || ![regexp -nocase -- $cre $exp -> cs cd]} { error "need exactly one 'cycles: <n> static, <n> with DYN_PRED'" }
    dict set e cyc_false [scan $cs %d]; dict set e cyc_true [scan $cd %d]
  } msg]} { return "MALFORMED: $msg" }
  return $e
}

# Optional inputs anywhere in the header. Present means it must be valid: no silent default.
# Returns {intr inval} or an error message starting with "MALFORMED".
proc parse_inputs {hdr} {
  set intr -1; set inval [expr {0x1234}]
  if {[catch {
    set n [regexp -all -nocase -- {[A-Za-z0-9_]*raise\s+INTR} $hdr]
    if {$n > 1} { error "'raise INTR.IN in cycle <n>' is given $n times" }
    if {$n == 1} {
      if {![regexp -nocase -- {(?:^|[^A-Za-z0-9_.])raise\s+INTR\.IN\s+in\s+cycle\s+([0-9]+)(?=[\s,;)]|$)} $hdr -> c] || [scan $c %d] < 1} {
        error "malformed 'raise INTR.IN in cycle <n>' (n: a whole number >= 1)"
      }
      set intr [scan $c %d]
    }
    if {[regexp -nocase -- {(?:^|[^A-Za-z0-9_.])IN\.PORT\s*=} $hdr]} {
      set inval [hexval [field $hdr {IN\.PORT} {0x[0-9a-f]{1,8}}]]
    }
  } msg]} { return "MALFORMED: $msg" }
  # processor_tb takes IN_VALUE as a 32-bit integer pattern: values >= 2^31 become negative.
  if {$inval > 0x7FFFFFFF} { set inval [expr {$inval - 0x100000000}] }
  return [list $intr $inval]
}

set asms {}
foreach d $dirs { set asms [concat $asms [lsort [glob -nocomplain -directory $d *.asm]]] }

set n_pass 0; set n_fail 0; set n_unchk 0; set n_asm 0; set failed {}

foreach asm $asms {
  set name [file rootname [file tail $asm]]
  set odir [out_dir $asm]
  set mem  $odir/$name.mem
  file mkdir $odir
  file delete -force $mem
  if {[catch {exec python assembler/assembler.py $asm -o $odir} msg] || ![file exists $mem]} {
    echo "ASM ERROR  $asm: [string trim $msg]"
    incr n_asm; lappend failed "$asm (asm)"; continue
  }

  set hdr [header_lines $asm]
  set checked [regexp {EXPECTED} $hdr]
  set exp {}
  if {$checked} { set exp [parse_expected $hdr] }
  set inp [parse_inputs $hdr]
  if {[string match MALFORMED* $exp] || [string match MALFORMED* $inp]} {
    echo "FAIL       $asm: [expr {[string match MALFORMED* $exp] ? $exp : $inp}]"
    incr n_fail 2; lappend failed "$asm (header)"; continue
  }
  lassign $inp intr inval

  foreach dyn {false true} {
    set limit [expr {$checked ? [dict get $exp cyc_$dyn] + 20 : $MAX_CYCLES}]
    vsim -quiet -t ns -gDYN_PRED=$dyn -gINTR_CYCLE=$intr -gIN_VALUE=$inval work.processor_tb
    mem load -infile $mem -format hex /processor_tb/dut/u_memory/ram
    # No NUMERIC_STD metavalue warnings from time 0 (before the reset edge)
    set NumericStdNoWarnings 1; run 0 ns; set NumericStdNoWarnings 0
    # Reset edge at 5 ns, edge of cycle c at 5 + 10c ns: sample 1 ns after each edge.
    run 16 ns
    set cyc 1; set streak 0; set done 0
    while {1} {
      if {[ex /processor_tb/dut/u_irh/halt_r binary] eq "1"} { incr streak } else { set streak 0 }
      if {$streak >= $DRAIN} { set done 1; break }
      if {$cyc >= $limit} { break }   ;# the state below is the state after cycle $limit
      run 10 ns; incr cyc
    }

    for {set r 0} {$r < 8} {incr r} { set g(R$r) [ex /processor_tb/dut/u_regfile/regs($r) hex] }
    set g(SP)  [ex /processor_tb/dut/u_sp/sp_r unsigned]
    set g(OUT) [ex /processor_tb/out_port hex]
    set ccr [ex /processor_tb/dut/u_ccr/ccr_r binary]
    set g(C) [string index $ccr 0]; set g(N) [string index $ccr 1]; set g(Z) [string index $ccr 2]
    set state "R0..R7 = $g(R0) $g(R1) $g(R2) $g(R3) $g(R4) $g(R5) $g(R6) $g(R7)  SP=$g(SP)  OUT=$g(OUT)  Z=$g(Z) N=$g(N) C=$g(C)"
    set tag "$asm DYN_PRED=$dyn"

    if {!$checked} {
      incr n_unchk
      if {$done} { echo "UNCHECKED  $tag: halted, complete at cycle $cyc: $state"
      } else     { echo "UNCHECKED  $tag: TIMEOUT, not halted after $MAX_CYCLES cycles: $state" }
    } else {
      set errs {}
      set want [dict get $exp cyc_$dyn]
      if {!$done} { lappend errs "not complete by cycle $limit (expected $want)"
      } elseif {$cyc != $want} { lappend errs "complete at cycle $cyc (expected $want)" }
      foreach k {R0 R1 R2 R3 R4 R5 R6 R7 OUT} {
        if {[expr {"0x$g($k)" + 0}] != [dict get $exp $k]} {
          lappend errs [format "%s=%s (expected %08X)" $k $g($k) [dict get $exp $k]]
        }
      }
      if {$g(SP) != [dict get $exp SP]} { lappend errs "SP=$g(SP) (expected [dict get $exp SP])" }
      foreach k {Z N C} { if {$g($k) != [dict get $exp $k]} { lappend errs "$k=$g($k) (expected [dict get $exp $k])" } }
      if {[llength $errs] == 0} {
        incr n_pass
        echo "PASS       $tag: complete at cycle $cyc; checked R0-R7, SP, OUT.PORT, Z N C, cycle count"
      } else {
        incr n_fail; lappend failed "$asm/$dyn"
        echo "FAIL       $tag: [join $errs {, }]"
        echo "           got $state"
      }
    }
    quit -sim
  }
}

echo "=============================================================="
echo "run_all: $n_pass PASS, $n_fail FAIL, $n_unchk UNCHECKED, $n_asm ASM ERROR ([llength $asms] source files)"
if {$n_fail + $n_asm == 0 && $n_pass > 0} {
  echo "run_all: OK (every checked run passed)"
} else {
  echo "run_all: FAILED: $failed"
}
echo "=============================================================="
if {($n_fail + $n_asm > 0 || $n_pass == 0) && [batch_mode]} { quit -f -code 1 }
