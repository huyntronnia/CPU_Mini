"""Run the default RTL workloads from the repository root via make benchmark."""
import csv
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

SCRIPTS = Path(__file__).resolve().parent
ROOT = SCRIPTS.parents[1]
BUILD = Path(sys.argv[1]).resolve()
LATENCY = (5, 4, 5, 5, 5, 5, 5, 3, 3, 3, 3, 2)


def run(case, expected):
    work = BUILD / case
    (work / "data").mkdir(parents=True, exist_ok=True)
    for name in ("program.hex", "data.hex"):
        shutil.copyfile(ROOT / "data" / case / name, work / "data" / name)

    def execute(*args):
        return subprocess.check_output(args, cwd=work, text=True)

    log = execute(BUILD / "obj/Vcpu8_top", "--trace-out", "rtl.jsonl",
                  "--vcd", "cpu.vcd", "--quiet-trace")
    (work / "rtl.log").write_text(log)
    match = re.search(r"STATUS=HALTED CYCLES=(\d+) COMMITS=(\d+)", log)
    if not match:
        raise RuntimeError(log)
    cycles, instructions = map(int, match.groups())
    golden = execute(sys.executable, ROOT / "sw/model/cpu_model.py",
                     "data/program.hex", "data/data.hex")
    (work / "golden.jsonl").write_text(golden)
    comparison = execute(sys.executable, SCRIPTS / "compare_trace.py",
                         "golden.jsonl", "rtl.jsonl")
    (work / "compare.log").write_text(comparison)
    print(case, comparison.strip())
    trace = [json.loads(s) for s in (work / "rtl.jsonl").read_text().splitlines()]
    outputs = [r["out_data"] for r in trace if r["out_valid"]]
    if (outputs != expected or len(trace) != instructions or not trace[-1]["halted"]
            or any(r["fault"] or not r["trace_valid"] for r in trace)
            or sum(LATENCY[r["trace_ir"] >> 12] for r in trace) != cycles):
        raise ValueError(f"{case}: inconsistent trace, output or instruction latency")

    def measure(name, scope):
        filename = name + ".json"
        report = execute(sys.executable, SCRIPTS / "toggle_count.py", "cpu.vcd",
                         "--scope", scope, "--exclude-clk", "--json", filename)
        (work / (name + ".txt")).write_text(report)
        stats = json.loads((work / filename).read_text())
        if stats["cycles"] != cycles:
            raise ValueError(f"{case}: VCD cycle count differs from harness")
        return stats

    cpu = measure("cpu", "TOP.cpu8_top")
    alu = measure("alu", "TOP.cpu8_top.u_alu")
    if cpu["total_toggles"] - cpu["non_clk_toggles"] != 2 * cycles - 1:
        raise ValueError(f"{case}: unexpected clock window")
    return dict(program=case, output=" ".join(map(str, outputs)), cycles=cycles, commits=instructions,
                cpi=round(cycles / instructions, 4), including_clk=cpu["total_toggles"],
                non_clk=cpu["non_clk_toggles"], per_cycle=round(cpu["non_clk_toggles_per_cycle"], 4),
                alu=alu["non_clk_toggles"], alu_per_cycle=round(alu["non_clk_toggles_per_cycle"], 4))


rows = [
    run("fibonacci", [0, 1, 1, 2, 3, 5, 8, 13, 21, 34]),
    run("multiply", [63]),
    run("max", [250]),
]
with (BUILD / "summary.csv").open("w", newline="") as out:
    writer = csv.DictWriter(out, fieldnames=rows[0], lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
print((BUILD / "summary.csv").read_text())
