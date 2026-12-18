# Sourced by the flow with $period already set, so one file serves every target frequency.
create_clock -name clk -period $period [get_ports clk_i]
set_clock_uncertainty [expr {$period * 0.05}] clk

set_output_delay -clock clk [expr {$period * 0.2}] [all_outputs]

# The reset is asynchronous, and the load port of the instruction memory exists only in the
# synthesis top, so neither belongs to the clock period of the system.
set_false_path -from [get_ports {rst_ni imem_we_i imem_waddr_i[*] imem_wdata_i[*]}]
