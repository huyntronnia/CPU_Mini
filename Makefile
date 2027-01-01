SHELL := /bin/bash
LIB ?= $(HOME)/eda/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
TB_TOP ?= tb_memory
PA ?= pa1
PROG ?= data/program.hex
DATA ?= data/data.hex
DEMO_ARGS ?=
VCD ?= sim/demo.vcd

DATAPATH_SRCS := rtl/$(PA)/alu.sv rtl/acc.sv rtl/flags.sv rtl/pc.sv
CPU_CORE_SRCS := $(DATAPATH_SRCS) rtl/rom256x16.sv rtl/ram256x8.sv rtl/output_port.sv rtl/decoder.sv rtl/fsm.sv rtl/top.sv

ifeq ($(TB_TOP),tb_memory)
	RTL_SRCS := rtl/ram256x8.sv rtl/rom256x16.sv rtl/output_port.sv
else ifeq ($(TB_TOP),tb_decoder)
	RTL_SRCS := rtl/decoder.sv
else ifeq ($(TB_TOP),tb_fsm)
	RTL_SRCS := rtl/fsm.sv
else ifeq ($(TB_TOP),tb_alu)
	RTL_SRCS := rtl/$(PA)/alu.sv
else ifeq ($(TB_TOP),tb_top)
	RTL_SRCS := $(CPU_CORE_SRCS)
else
	RTL_SRCS := $(wildcard rtl/*.sv)
endif

.PHONY: help lint sim sim-verilator sim-control sim-control-verilator demo toggle wave synth clean

help:
	@echo "make verify                 so sanh 14 ca RTL voi Golden Model TV2 (PA=pa1)"
	@echo "make lint                   kiem tra RTL bang Verilator"
	@echo "make sim [TB_TOP=...]       mo phong bang Icarus Verilog (mac dinh: tb_memory)"
	@echo "make sim-verilator [TB_TOP=...] mo phong bang Verilator"
	@echo "make sim-control            chay tb_decoder va tb_fsm bang Icarus Verilog"
	@echo "make sim-control-verilator  chay tb_decoder va tb_fsm bang Verilator"
	@echo "make demo [PA=pa1] [PROG=...] [DATA=...]  chay demo C++/Verilator tren cpu8_top"
	@echo "make toggle [VCD=sim/demo.vcd]            dem bit dao 0<->1 tu file VCD"
	@echo "make wave                   mo sim/memory.vcd bang GTKWave"
	@echo "make synth PA=pa1           map CPU and ALU to SKY130 HD"
	@echo "make timing PA=pa1          synthesis and pre-layout OpenSTA (Docker)"
	@echo "make benchmark PA=pa1       verify Fibonacci, Multiply and Max, measure CPI and toggles"
	@echo "make alu-equiv              compare PA1 and PA2 on all 524288 vectors"
	@echo "make timing-program PA=pa2 PROGRAM=max  map one ROM image"
	@echo "make synth-output-port      original practice example"
	@echo "make clean                  xoa thu muc sim/"

lint:
	@for f in rtl/*.sv; do \
		if [ "$$f" = "rtl/top.sv" ] || [ "$$f" = "rtl/pc.sv" ]; then continue; fi; \
		echo "Linting $$f"; \
		verilator --lint-only -Wall "$$f" || exit 1; \
	done
	@missing=0; \
	for f in $(DATAPATH_SRCS); do \
		if [ ! -f "$$f" ]; then missing=1; fi; \
	done; \
	if [ $$missing -eq 0 ]; then \
		echo "Linting full hierarchy cpu8_top ($(PA))"; \
		verilator --lint-only -Wall --top-module cpu8_top $(CPU_CORE_SRCS); \
	else \
		echo "[lint] Skipping rtl/top.sv hierarchy lint (waiting for TV1 datapath in $(DATAPATH_SRCS))"; \
	fi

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

demo:
	@for f in $(DATAPATH_SRCS); do \
		if [ ! -f "$$f" ]; then \
			echo "ERROR: Missing $$f (waiting for TV1 datapath). Cannot build cpu8_top demo yet."; \
			exit 1; \
		fi; \
	done
	@mkdir -p sim
	verilator --cc --exe --build --trace -Wall -Wno-fatal -j 0 \
		-GPROG_FILE='"$(PROG)"' -GDATA_FILE='"$(DATA)"' \
		--top-module cpu8_top --Mdir sim/obj_demo \
		$(CPU_CORE_SRCS) $(abspath sw/harness/main.cpp)
	./sim/obj_demo/Vcpu8_top --vcd sim/demo.vcd $(DEMO_ARGS)

# Use local files first, then existing Git refs for missing dependencies.
TV1_REF ?= origin/feature/tv1-datapath-alu
TV2_REF ?= origin/feature/tv2-decoder-fsm
VERIFY_CASES := fibonacci fib_count0 fib_count1 fib_overflow \
                default multiply max_value overflow zero_count zero_operand \
                max max_count0 max_first_unsigned max_last_ram_end

.PHONY: verify
verify:
	@set -euo pipefail; \
	root="$$PWD/sim/verify"; mkdir -p "$$root"; \
	work=$$(mktemp -d "$$root/build.XXXXXX"); \
	trap 'rm -rf "$$work"' EXIT; \
	stage() { \
		local ref="$$1" file="$$2" dest="$$3"; \
		mkdir -p "$$(dirname "$$dest")"; \
		if [[ -f "$$file" ]]; then cp "$$file" "$$dest"; \
		elif [[ -n "$$ref" ]]; then git show "$$ref:$$file" > "$$dest"; \
		else echo "Missing $$file" >&2; return 1; fi; \
	}; \
	for f in $(DATAPATH_SRCS); do stage "$(TV1_REF)" "$$f" "$$work/$$f"; done; \
	for f in sw/model/cpu_model.py sw/scripts/compare_trace.py; do \
		stage "$(TV2_REF)" "$$f" "$$work/$$f"; \
	done; \
	echo "Building cpu8_top ($(PA))"; \
	verilator --cc --exe --build --trace -Wall -Wno-fatal -j 4 \
		--top-module cpu8_top --Mdir "$$work/obj" \
		$(addprefix "$$work"/,$(DATAPATH_SRCS)) \
		$(filter-out $(DATAPATH_SRCS),$(CPU_CORE_SRCS)) \
		"$(abspath sw/harness/main.cpp)" > "$$root/build.log" 2>&1 \
		|| { tail -40 "$$root/build.log"; exit 1; }; \
	passed=0; total=0; commits=0; \
	for name in $(VERIFY_CASES); do \
		total=$$((total+1)); dir="$$root/$$name"; ref=""; data=data.hex; \
		case "$$name" in \
			default) src=data ;; \
			max) src=data/max ;; \
			max_count0|max_first_unsigned|max_last_ram_end) src=data/max; data="data_$${name#max_}.hex" ;; \
			fibonacci) src=data/fibonacci ;; \
			fib_count0|fib_count1|fib_overflow) src=data/fibonacci; data="data_$${name#fib_}.hex" ;; \
			multiply) src=data/multiply; ref="$(TV2_REF)" ;; \
			*) src="data/multiply/cases/$$name"; ref="$(TV2_REF)" ;; \
		esac; \
		printf '%-22s ' "$$name"; \
		stage "$$ref" "$$src/program.hex" "$$dir/data/program.hex"; \
		stage "$$ref" "$$src/$$data" "$$dir/data/data.hex"; \
		if (cd "$$dir" && \
			python3 "$$work/sw/model/cpu_model.py" data/program.hex data/data.hex > golden.jsonl && \
			"$$work/obj/Vcpu8_top" --quiet-trace --trace-out rtl.jsonl > rtl.log && \
			python3 "$$work/sw/scripts/compare_trace.py" golden.jsonl rtl.jsonl) \
			2>&1 | tee "$$dir/compare.log"; then \
			passed=$$((passed+1)); commits=$$((commits+$$(wc -l < "$$dir/rtl.jsonl"))); \
		else echo "FAIL: see $$dir"; fi; \
	done; \
	echo "$$passed/$$total passed, $$commits matched commits (sim/verify/)"; \
	test "$$passed" -eq "$$total"

toggle:
	python3 sw/scripts/toggle_count.py $(VCD)

wave: sim
	gtkwave sim/memory.vcd

synth-output-port:
	@test -s "$(LIB)" || (echo "Missing SKY130 Liberty: $(LIB)"; exit 1)
	@mkdir -p sim synth/reports
	yosys -Q -T -l synth/reports/practice_output_port.log -p "read_verilog -sv rtl/output_port.sv; synth -top output_port; dfflibmap -liberty $(LIB); abc -liberty $(LIB); clean; stat -liberty $(LIB); write_verilog -noattr synth/output_port_sky130.v"
	@echo "Mapped netlist: synth/output_port_sky130.v"
	@echo "Yosys log: synth/reports/practice_output_port.log"

clean:
	rm -rf sim

.PHONY: synth-output-port
PROFILE ?= buffered
SYNTH_DIR := build/synth/$(PA)/$(PROFILE)
synth:
	@test -s "$(LIB)" || (echo "Missing SKY130 Liberty: $(LIB)"; exit 1)
	@test -s rtl/$(PA)/alu.sv || (echo "Missing RTL for $(PA)"; exit 1)
	@PROFILE="$(PROFILE)" bash synth/map.sh "$(LIB)" "$(SYNTH_DIR)" cpu8_top $(CPU_CORE_SRCS)
	@PROFILE="$(PROFILE)" bash synth/map.sh "$(LIB)" "$(SYNTH_DIR)" alu rtl/$(PA)/alu.sv

	@bash synth/equiv-alu.sh "$(LIB)" "$(SYNTH_DIR)" rtl/$(PA)/alu.sv

PERIOD ?= 20
STA_IMAGE ?= ghcr.io/efabless/openlane2:2.3.10
.PHONY: timing
timing: synth
	@set -e; for top in cpu8_top alu; do \
		log="$(SYNTH_DIR)/$$top/timing.log"; \
		docker run --rm --network none --entrypoint sta \
			-v "$(abspath $(SYNTH_DIR)):/work:ro" -v "$(abspath $(LIB)):/liberty.lib:ro" \
			-v "$(CURDIR)/synth/timing.tcl:/timing.tcl:ro" -e TOP=$$top -e PERIOD=$(PERIOD) \
			$(STA_IMAGE) -no_init -exit /timing.tcl > "$$log" 2>&1 || { tail "$$log"; exit 1; }; \
		if grep -E 'Error:|No paths found|unconstrained endpoints' "$$log"; then exit 1; fi; \
		echo "$$top"; grep -c "VIOLATED" "$$log" | xargs echo "Violations:"; grep 'worst slack' "$$log"; \
	done

.PHONY: benchmark
BENCH_DIR := build/bench/$(PA)
benchmark:
	@mkdir -p $(BENCH_DIR)
	@verilator --cc --exe --build --trace -Wall -Wno-fatal -j 4 \
		--top-module cpu8_top --Mdir $(BENCH_DIR)/obj \
		$(CPU_CORE_SRCS) $(abspath sw/harness/main.cpp) >$(BENCH_DIR)/build.log 2>&1 \
		|| { tail -30 $(BENCH_DIR)/build.log; exit 1; }
	@python3 sw/scripts/benchmark.py $(BENCH_DIR)

.PHONY: alu-equiv
alu-equiv:
	@mkdir -p build/equiv
	sed -E 's/^module alu[[:space:]]*\(/module alu_pa2 (/' rtl/pa2/alu.sv >build/equiv/alu_pa2.sv
	iverilog -g2012 -s tb_alu_equiv -o build/equiv/alu.vvp rtl/pa1/alu.sv build/equiv/alu_pa2.sv tb/tb_alu_equiv.sv
	vvp build/equiv/alu.vvp

# Isolate each ROM image without changing the tracked default data files.
.PHONY: timing-program
timing-program:
	@case "$(PROGRAM)" in fibonacci|multiply|max) ;; *) echo "Use PROGRAM=fibonacci, multiply or max"; exit 1;; esac
	@set -e; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
		mkdir -p "$$work/data"; cp -r rtl "$$work/"; \
		cp data/$(PROGRAM)/{program,data}.hex "$$work/data/"; \
		cp Makefile "$$work/"; mkdir "$$work/synth"; cp synth/*.sh synth/*.tcl synth/abc.constr "$$work/synth/"; \
		$(MAKE) -C "$$work" timing LIB="$(abspath $(LIB))"; \
		dest="build/programs/$(PROGRAM)/$(SYNTH_DIR)"; mkdir -p "$$dest"; \
		cp -r "$$work/$(SYNTH_DIR)"/{cpu8_top,alu} "$$dest/"
