# The whole system (or the accelerator alone, with SYN_TOP), one mesh size and one clock period per
# run, always from scratch.
# Paths are relative to the repo root because the absolute path contains spaces.

set top     $env(SYN_TOP)
set run     $env(SYN_RUN)
set period  $env(SYN_PERIOD)
set params  $env(SYN_PARAMS)
set effort  $env(SYN_EFFORT)
set run_dir $env(SYN_OUT)/$run
file mkdir $run_dir

set_db init_lib_search_path 07.Synthesis/lib
read_libs slow_vdd1v0_basicCells.lib

# The RTL is the one the system environment simulates: the list comes from its own file list.
set f [open 05.Verification/soc/sim/soc.f]
set rtl {}
foreach line [split [read $f] "\n"] {
  if {[regexp {^(?:\.\./)+(04\.RTL/\S+)} $line -> path]} { lappend rtl $path }
}
close $f
lappend rtl 07.Synthesis/rtl/mem_instr_loadable.sv 07.Synthesis/rtl/soc_syn_top.sv

# One directory per run for the working files of Genus, so that runs can go in parallel.
set_db verification_directory_naming_style build/syn/fv/$run/%s

# Most of the flow is serial, so a few processors per run leave room for the other meshes.
set_db max_cpus_per_server 4

# The area is reported per block, so the hierarchy is kept, at some cost in frequency.
set_db auto_ungroup none

read_hdl -sv $rtl
elaborate -parameters $params $top
source 07.Synthesis/constraints/$top.sdc.tcl

check_design -unresolved > $run_dir/check_design.rpt
check_design > $run_dir/check_design_summary.rpt

set_db syn_generic_effort $effort
syn_generic
set_db syn_map_effort $effort
syn_map
set_db syn_opt_effort $effort
syn_opt

report_timing -nworst 3 > $run_dir/timing.rpt
report_area > $run_dir/area_hier.rpt
report_area -depth 0 > $run_dir/area.rpt
report_gates > $run_dir/gates.rpt
report_qor > $run_dir/qor.rpt
report_power > $run_dir/power.rpt

# Worst path inside each block: the system period is set by one of them, and hides the others.
foreach {block path} {
  cpu   u_cpu/*
  dma   u_subsys/u_dma/*
  accel u_subsys/u_accel/*
} {
  set flops [get_db insts -if {.is_sequential == true && .name == $path}]
  set n [llength $flops]
  puts "BLOCO $block flipflops=$n"
  if {$n > 0} { report_timing -from $flops -to $flops > $run_dir/timing_$block.rpt }
}

puts "RESUMO_SINTESE $run top=$top period=$period params=$params"
