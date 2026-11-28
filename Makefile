SHELL := /bin/bash
LIB ?= $(HOME)/eda/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

.PHONY: sim sim-verilator wave synth clean

sim:
	@mkdir -p sim synth/reports
	iverilog -g2012 -Wall -s tb_memory -o sim/tb_memory.vvp rtl/ram256x8.sv rtl/rom256x16.sv rtl/output_port.sv tb/tb_memory.sv
	vvp sim/tb_memory.vvp

sim-verilator:
	@mkdir -p sim synth/reports
	verilator --binary --timing --trace -Wno-fatal --top-module tb_memory --Mdir sim/obj_dir rtl/ram256x8.sv rtl/rom256x16.sv rtl/output_port.sv tb/tb_memory.sv
	./sim/obj_dir/Vtb_memory

wave: sim
	gtkwave sim/memory.vcd

synth:
	@test -s "$(LIB)" || (echo "Missing SKY130 Liberty: $(LIB)"; exit 1)
	@mkdir -p sim synth/reports
	yosys -Q -T -l synth/reports/practice_output_port.log -p "read_verilog -sv rtl/output_port.sv; synth -top output_port; dfflibmap -liberty $(LIB); abc -liberty $(LIB); clean; stat -liberty $(LIB); write_verilog -noattr synth/output_port_sky130.v"
	@echo "Mapped netlist: synth/output_port_sky130.v"
	@echo "Yosys log: synth/reports/practice_output_port.log"

clean:
	rm -rf sim