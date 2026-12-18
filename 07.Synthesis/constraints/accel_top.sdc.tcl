# The accelerator alone, with the same margins as the system. The bus takes 20% of the period on
# each side, as it would coming from and going to the interconnect.
create_clock -name clk -period $period [get_ports clk_i]
set_clock_uncertainty [expr {$period * 0.05}] clk

set_input_delay -clock clk [expr {$period * 0.2}] [get_ports {mode_i load_i start_i clr_error_i s_axi_*}]
set_output_delay -clock clk [expr {$period * 0.2}] [all_outputs]

set_false_path -from [get_ports rst_ni]
