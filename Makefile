SHELL := /bin/bash
LIB ?= $(HOME)/eda/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
TB_TOP ?= tb_memory

ifeq ($(TB_TOP),tb_memory)
	RTL_SRCS := rtl/ram256x8.sv rtl/rom256x16.sv rtl/output_port.sv
else ifeq ($(TB_TOP),tb_decoder)
	RTL_SRCS := rtl/decoder.sv
else ifeq ($(TB_TOP),tb_fsm)
	RTL_SRCS := rtl/fsm.sv
else
	RTL_SRCS := $(wildcard rtl/*.sv)
endif

.PHONY: help lint sim sim-verilator sim-control sim-control-verilator wave synth clean

help:
	@echo "make lint                   kiem tra tat ca rtl/*.sv bang Verilator"
	@echo "make sim [TB_TOP=...]       mo phong bang Icarus Verilog (mac dinh: tb_memory)"
	@echo "make sim-verilator [TB_TOP=...] mo phong bang Verilator"
	@echo "make sim-control            chay tb_decoder va tb_fsm bang Icarus Verilog"
	@echo "make sim-control-verilator  chay tb_decoder va tb_fsm bang Verilator"
	@echo "make wave                   mo sim/memory.vcd bang GTKWave"
	@echo "make synth                  tong hop thu output_port voi SKY130 Liberty"
	@echo "make clean                  xoa thu muc sim/"

lint:
	@for f in rtl/*.sv; do \
		echo "Linting $$f"; \
		verilator --lint-only -Wall "$$f" || exit 1; \
	done

sim:
	@mkdir -p sim synth/reports
	iverilog -g2012 -Wall -s $(TB_TOP) -o sim/$(TB_TOP).vvp $(RTL_SRCS) tb/$(TB_TOP).sv
	vvp sim/$(TB_TOP).vvp

sim-verilator:
	@mkdir -p sim synth/reports
	verilator --binary --timing --trace -Wall -Wno-fatal --top-module $(TB_TOP) --Mdir sim/obj_$(TB_TOP) $(RTL_SRCS) tb/$(TB_TOP).sv
	./sim/obj_$(TB_TOP)/V$(TB_TOP)

sim-control:
	$(MAKE) sim TB_TOP=tb_decoder
	$(MAKE) sim TB_TOP=tb_fsm

sim-control-verilator:
	$(MAKE) sim-verilator TB_TOP=tb_decoder
	$(MAKE) sim-verilator TB_TOP=tb_fsm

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
