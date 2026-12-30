#!/usr/bin/env bash
# Run from the repository root. Preserve module boundaries for per-block area.
set -euo pipefail
lib=$1
dir=$2/$3
top=$3
shift 3
case "$PROFILE" in
    buffered) options="-constr synth/abc.constr" ;;
    raw) options="" ;;
    *) echo "Choose PROFILE=raw or buffered" >&2; exit 1 ;;
esac
mkdir -p "$dir"
cat > "$dir/map.ys" <<YS
read_verilog -sv $*
hierarchy -check -top $top
synth -top $top -noabc
check -assert
design -save generic
flatten
tee -o $dir/depth.txt ltp -noff
design -load generic
dfflibmap -liberty "$lib"
abc -liberty "$lib" $options
clean
read_liberty -lib -ignore_miss_func "$lib"
check -mapped -assert
tee -o $dir/area.txt stat -liberty "$lib" -top $top
write_verilog -noattr -noexpr -nodec $dir/mapped.v
YS
yosys -Q -T -l "$dir/yosys.log" -s "$dir/map.ys" > "$dir/console.log" 2>&1 || {
    tail -15 "$dir/console.log"
    exit 1
}
grep 'Longest topological path' "$dir/depth.txt"
grep -E 'Number of cells:|Chip area' "$dir/area.txt" | tail -2
