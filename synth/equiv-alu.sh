#!/usr/bin/env bash
set -euo pipefail
lib=$1
dir=$2/alu
cat > "$dir/equiv.ys" <<YS
read_verilog -sv $3
prep -top alu
rename alu gold
read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch "$lib"
read_verilog $dir/mapped.v
rename alu gate
miter -equiv -flatten gold gate miter
hierarchy -top miter
opt_clean
sat -verify -prove trigger 0 -show-inputs miter
YS
yosys -Q -T -s "$dir/equiv.ys" > "$dir/equiv.log" 2>&1 || { tail "$dir/equiv.log"; exit 1; }
grep 'SUCCESS' "$dir/equiv.log"
