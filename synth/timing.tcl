read_liberty /liberty.lib
set top $::env(TOP)
read_verilog /work/$top/mapped.v
link_design $top
set period $::env(PERIOD)
if {$top eq "cpu8_top"} {
    create_clock -name clk -period $period [get_ports clk]
    set inputs [get_ports rst_n]
} else {
    create_clock -name clk -period $period
    set inputs [all_inputs]
}
set_input_delay 0 -clock clk $inputs
set_input_transition 0.1 $inputs
set_output_delay 0 -clock clk [all_outputs]
set_load 0.01 [all_outputs]
check_setup -verbose
report_check_types -max_slew -max_capacitance -violators -digits 4
report_checks -path_delay max -digits 4
report_checks -path_delay min -digits 4
report_worst_slack -max -digits 4
report_worst_slack -min -digits 4
