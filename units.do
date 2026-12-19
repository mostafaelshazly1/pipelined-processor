onerror {quit -f -code 2}
do sim/compile.do
vcom -93 -work work tb/unit/addr_calc_tb.vhd
vsim -t ns work.addr_calc_tb
run -all
quit -sim
vcom -93 -work work tb/unit/addr_sel_tb.vhd
vsim -t ns work.addr_sel_tb
run -all
quit -sim
vcom -93 -work work tb/unit/alu_tb.vhd
vsim -t ns work.alu_tb
run -all
quit -sim
vcom -93 -work work tb/unit/bht_tb.vhd
vsim -t ns work.bht_tb
run -all
quit -sim
vcom -93 -work work tb/unit/branch_unit_tb.vhd
vsim -t ns work.branch_unit_tb
run -all
quit -sim
vcom -93 -work work tb/unit/ccr_unit_tb.vhd
vsim -t ns work.ccr_unit_tb
run -all
quit -sim
vcom -93 -work work tb/unit/control_unit_tb.vhd
vsim -t ns work.control_unit_tb
run -all
quit -sim
vcom -93 -work work tb/unit/ex1_ex2_reg_tb.vhd
vsim -t ns work.ex1_ex2_reg_tb
run -all
quit -sim
vcom -93 -work work tb/unit/ex2_mem_reg_tb.vhd
vsim -t ns work.ex2_mem_reg_tb
run -all
quit -sim
vcom -93 -work work tb/unit/forwarding_unit_tb.vhd
vsim -t ns work.forwarding_unit_tb
run -all
quit -sim
vcom -93 -work work tb/unit/hazard_unit_tb.vhd
vsim -t ns work.hazard_unit_tb
run -all
quit -sim
vcom -93 -work work tb/unit/id_ex1_reg_tb.vhd
vsim -t ns work.id_ex1_reg_tb
run -all
quit -sim
vcom -93 -work work tb/unit/if_id_reg_tb.vhd
vsim -t ns work.if_id_reg_tb
run -all
quit -sim
vcom -93 -work work tb/unit/instr_sel_tb.vhd
vsim -t ns work.instr_sel_tb
run -all
quit -sim
vcom -93 -work work tb/unit/int_reset_halt_tb.vhd
vsim -t ns work.int_reset_halt_tb
run -all
quit -sim
vcom -93 -work work tb/unit/mem_stage_tb.vhd
vsim -t ns work.mem_stage_tb
run -all
quit -sim
vcom -93 -work work tb/unit/mem_wb_reg_tb.vhd
vsim -t ns work.mem_wb_reg_tb
run -all
quit -sim
vcom -93 -work work tb/unit/memory_tb.vhd
vsim -t ns work.memory_tb
run -all
quit -sim
vcom -93 -work work tb/unit/pc_control_tb.vhd
vsim -t ns work.pc_control_tb
run -all
quit -sim
vcom -93 -work work tb/unit/pc_unit_tb.vhd
vsim -t ns work.pc_unit_tb
run -all
quit -sim
vcom -93 -work work tb/unit/register_file_tb.vhd
vsim -t ns work.register_file_tb
run -all
quit -sim
vcom -93 -work work tb/unit/sp_unit_tb.vhd
vsim -t ns work.sp_unit_tb
run -all
quit -sim
vcom -93 -work work tb/unit/vector_addr_tb.vhd
vsim -t ns work.vector_addr_tb
run -all
quit -sim
vcom -93 -work work tb/unit/wb_stage_tb.vhd
vsim -t ns work.wb_stage_tb
run -all
quit -sim
quit -f
