source sim/ta/cases.tcl
proc ta_read {sig {radix hex}} {
    return [string toupper [string trim [examine -radix $radix /processor_tb/dut/$sig]]]
}
proc ta_hex {value} {
    if {![regexp {^[0-9A-Fa-f]{1,8}$} $value]} {error "Invalid input word $value"}
    return [format %08X [scan $value %x]]
}
proc ta_run {name dyn mode {override default}} {
    global inputs expected timing writes
    if {$mode ni {check live}} {error "Use check or live"}
    set values $inputs($name)
    if {$override ne "default"} {set values $override}
    set ram /processor_tb/dut/u_memory/ram
    set image TestCases/build/$name.mem
    catch {quit -sim}
    echo "TA running $name DYN_PRED=$dyn mode=$mode"
    echo [exec python assembler/assembler.py --ta-hex TestCases/$name.asm -o TestCases/build]
    vsim -quiet -t ns -gDYN_PRED=$dyn -gIN_VALUE=0 work.processor_tb
    mem load -infile $image -format hex $ram
    if {![batch_mode]} {do sim/ta/wave.do}
    # Suppress IEEE initialization messages only during the time-zero delta cycles.
    global NumericStdNoWarnings
    set savedWarnings $NumericStdNoWarnings
    set NumericStdNoWarnings 1
    run 0 ns
    set NumericStdNoWarnings $savedWarnings
    run 6 ns
    set streak 0
    set used 0
    set outputs {}
    set stores {}
    set misses 0
    set branches 0
    set intrTargets {}
    set intrArmed 0
    for {set cycle 1} {$cycle <= 4096} {incr cycle} {
        # Sample the instruction just before its EX1 result is clocked.
        if {[ta_read u_alu/op binary] eq "1001" && [ta_read flush binary] eq "0"} {
            if {$used >= [llength $values]} {error "Missing IN value at cycle $cycle. Edit sim/ta/cases.tcl or pass live values."}
            set word [ta_hex [lindex $values $used]]
            force -freeze /processor_tb/in_port 16#$word
            incr used
            echo "IN $used = $word at cycle $cycle"
        }
        if {$cycle in $intrTargets} {
            force -freeze /processor_tb/intr_in 1
            echo "INTR.IN = 1 at cycle $cycle"
        } elseif {[llength $intrTargets] > 0} {
            force -freeze /processor_tb/intr_in 0
        }
        if {[ta_read ex2_bht_upd_en binary] eq "1"} {incr branches}
        if {[ta_read flush binary] eq "1"} {incr misses}
        if {[ta_read mem_we binary] eq "1"} {
            lappend stores "[ta_read mem_addr_bus]=[ta_read mem_din]"
        }
        set outen [ta_read memwb_wb_ctrl.out_en binary]
        run 10 ns
        if {$outen eq "1"} {
            set outVal [string toupper [examine -radix hex /processor_tb/out_port]]
            lappend outputs $outVal
            if {$name eq "Live" && !$intrArmed && $outVal eq "00000070"} {
                set intrArmed 1
                set intrTargets [list [expr {$cycle + 20}] [expr {$cycle + 51}] [expr {$cycle + 83}]]
                echo "Live case 7 printed 70 at cycle $cycle; scheduling INTR.IN at cycles $intrTargets"
            }
        }
        if {[ta_read u_irh/halt_r binary] eq "1"} {incr streak} else {set streak 0}
        if {$streak == 6} {break}
    }
    set regs {}
    for {set i 0} {$i < 8} {incr i} {lappend regs [ta_read u_regfile/regs($i)]}
    set flags [ta_read u_ccr/ccr_r binary]
    set sp [ta_read u_sp/sp_r]
    set out [string toupper [examine -radix hex /processor_tb/out_port]]
    set outputs [string toupper $outputs]
    echo "TA STATE $name dyn=$dyn cycles=$cycle branches=$branches misses=$misses R0..7=$regs SP=$sp CNZ=$flags OUT=$out"
    echo "TA OUTS $outputs"
    echo "TA WRITES $stores"
    if {![batch_mode]} {wave zoom full}
    if {$streak != 6} {error "$name timeout waiting for HLT and drain"}
    if {$mode eq "live"} {echo "LIVE $name completed without golden comparisons"; return}
    lassign $expected($name) words cnz sequence
    set errors {}
    set key $name
    if {$dyn && $name eq "BranchPrediction"} {append key Dynamic}
    if {[list $cycle $branches $misses] ne $timing($key)} {lappend errors "cycles/branches/misses expected $timing($key)"}
    set wantStores {}
    if {[info exists writes($name)]} {set wantStores $writes($name)}
    if {$stores ne $wantStores} {lappend errors "expected store sequence $wantStores"}
    if {$used != [llength $values]} {lappend errors "consumed $used inputs"}
    if {$sp ne "FFF"} {lappend errors "SP expected FFF"}
    if {$flags ne $cnz} {lappend errors "CNZ expected $cnz"}
    set i 0
    foreach value $words {
        if {[lindex $regs $i] ne [ta_hex $value]} {lappend errors "R$i expected $value"}
        incr i
    }
    set want {}
    foreach value $sequence {lappend want [ta_hex $value]}
    if {$outputs ne $want} {lappend errors "OUT sequence expected $want"}
    if {$out ne [lindex [linsert $want 0 00000000] end]} {lappend errors "final OUT"}
    if {$name eq "Memory"} {
        foreach {a word} {650 7F5 651 10FE19 7F5 7F5 FFE 10FE19 FFF 7F5} {
            set addr [scan $a %x]
            set got [ta_read u_memory/ram($addr)]
            echo "RAM $a = $got"
            if {$got ne [ta_hex $word]} {lappend errors "RAM $a expected $word"}
        }
    }
    if {[llength $errors]} {error "$name $errors"}
    echo "TA PASS $name DYN_PRED=$dyn"
}
