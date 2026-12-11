# Compiles every RTL file in dependency order. Run from the REPO ROOT.
# When you add a new RTL file, add it here AND in quartus/processor.qsf.
if {[file exists work]} {vdel -lib work -all}
vlib work
vmap work work
vcom -93 -work work rtl/pkg/cpu_pkg.vhd
vcom -93 -work work rtl/memory/memory.vhd
vcom -93 -work work rtl/memory/addr_sel.vhd
vcom -93 -work work rtl/fetch/pc_unit.vhd
vcom -93 -work work rtl/fetch/pc_control.vhd
vcom -93 -work work rtl/fetch/vector_addr.vhd
vcom -93 -work work rtl/fetch/int_reset_halt.vhd
vcom -93 -work work rtl/fetch/bht.vhd
vcom -93 -work work rtl/decode/instr_sel.vhd
vcom -93 -work work rtl/decode/control_unit.vhd
vcom -93 -work work rtl/decode/register_file.vhd
vcom -93 -work work rtl/decode/hazard_unit.vhd
vcom -93 -work work rtl/execute/forwarding_unit.vhd
vcom -93 -work work rtl/execute/alu.vhd
vcom -93 -work work rtl/execute/ccr_unit.vhd
vcom -93 -work work rtl/execute/branch_unit.vhd
vcom -93 -work work rtl/execute/sp_unit.vhd
vcom -93 -work work rtl/execute/addr_calc.vhd
vcom -93 -work work rtl/mem_wb/mem_stage.vhd
vcom -93 -work work rtl/mem_wb/wb_stage.vhd
vcom -93 -work work rtl/pipeline_regs/if_id_reg.vhd
vcom -93 -work work rtl/pipeline_regs/id_ex1_reg.vhd
vcom -93 -work work rtl/pipeline_regs/ex1_ex2_reg.vhd
vcom -93 -work work rtl/pipeline_regs/ex2_mem_reg.vhd
vcom -93 -work work rtl/pipeline_regs/mem_wb_reg.vhd
vcom -93 -work work rtl/top/processor.vhd
