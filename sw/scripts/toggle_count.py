#!/usr/bin/env python3
"""Count 0<->1 bit transitions (excluding X/Z) from a VCD file."""

import argparse
import json
import sys
from collections import defaultdict


def expand_vector(bits: str, width: int) -> str:
    bits = bits.lower()
    if len(bits) < width:
        pad = "0" if bits[0] in ("0", "1") else bits[0]
        bits = (pad * (width - len(bits))) + bits
    elif len(bits) > width:
        bits = bits[-width:]
    return bits


def scope_matches(scope: str, prefix: str) -> bool:
    if not prefix:
        return True
    return scope == prefix or scope.startswith(prefix + ".")


def parse_vcd_header(lines_iter):
    scopes = []
    # Map id_code -> list of (full_name, width, leaf_name, scope_str)
    vars_by_id = defaultdict(list)

    for raw in lines_iter:
        line = raw.strip()
        if not line:
            continue
        tokens = line.split()
        i = 0
        while i < len(tokens):
            tok = tokens[i]
            if tok == "$scope":
                if i + 2 < len(tokens):
                    scopes.append(tokens[i + 2])
                while i < len(tokens) and tokens[i] != "$end":
                    i += 1
            elif tok == "$upscope":
                if scopes:
                    scopes.pop()
                while i < len(tokens) and tokens[i] != "$end":
                    i += 1
            elif tok == "$var":
                # $var <type> <size> <id> <ref> [<bit_select>] $end
                end_idx = i
                while end_idx < len(tokens) and tokens[end_idx] != "$end":
                    end_idx += 1
                if end_idx >= i + 5:
                    width = int(tokens[i + 2])
                    id_code = tokens[i + 3]
                    ref = tokens[i + 4]
                    scope_str = ".".join(scopes)
                    full_name = f"{scope_str}.{ref}" if scope_str else ref
                    vars_by_id[id_code].append((full_name, width, ref, scope_str))
                i = end_idx
            elif tok == "$enddefinitions":
                while i < len(tokens) and tokens[i] != "$end":
                    i += 1
                return vars_by_id
            i += 1
    return vars_by_id


def count_bit_toggles(prev: str, curr: str) -> int:
    toggles = 0
    for a, b in zip(prev, curr):
        if (a == "0" and b == "1") or (a == "1" and b == "0"):
            toggles += 1
    return toggles


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Count 0<->1 bit toggles (ignoring X/Z) in a VCD file."
    )
    parser.add_argument("vcd_path", help="Path to input VCD file")
    parser.add_argument("--scope", default="", help="Optional scope prefix filter (e.g. TOP.cpu8_top)")
    parser.add_argument("--clk", default="clk", help="Clock leaf signal name (default: clk)")
    parser.add_argument("--rst-n", default="rst_n", help="Active-low reset leaf signal name (default: rst_n)")
    parser.add_argument("--halted", default="halted", help="Halt leaf signal name (default: halted)")
    parser.add_argument("--start-time", type=int, default=None, help="Explicit VCD start timestamp (inclusive)")
    parser.add_argument("--end-time", type=int, default=None, help="Explicit VCD end timestamp (inclusive)")
    parser.add_argument("--cycles", type=int, default=None, help="Manual cycle count override")
    parser.add_argument("--exclude-clk", action="store_true", help="Exclude clock net from primary toggle_per_cycle")
    parser.add_argument("--no-dedup-nets", action="store_true", help="Count aliased VCD IDs multiple times")
    parser.add_argument("--top", type=int, default=10, help="Show top K toggling nets (default: 10)")
    parser.add_argument("--json", default="", help="Optional JSON output file path")
    args = parser.parse_args()

    with open(args.vcd_path, "r", encoding="utf-8", errors="replace") as f:
        vars_by_id = parse_vcd_header(f)

        # Select tracked nets in scope
        selected_ids = {}
        clk_ids = set()
        rst_n_ids = set()
        halted_ids = set()

        for id_code, entries in vars_by_id.items():
            in_scope = [e for e in entries if scope_matches(e[3], args.scope)]
            if not in_scope:
                continue
            chosen = in_scope if args.no_dedup_nets else [in_scope[0]]
            selected_ids[id_code] = chosen
            for full_name, width, ref, _scope in in_scope:
                if ref == args.clk and width == 1:
                    clk_ids.add(id_code)
                if ref == args.rst_n and width == 1:
                    rst_n_ids.add(id_code)
                if ref == args.halted and width == 1:
                    halted_ids.add(id_code)

        if not selected_ids:
            print(f"ERROR: No VCD signals found for scope '{args.scope}' in {args.vcd_path}", file=sys.stderr)
            return 1

        # Current values for all known IDs (needed to track rst_n/clk/halted even if outside scope)
        width_by_id = {id_code: entries[0][1] for id_code, entries in vars_by_id.items()}
        for id_code, entries in vars_by_id.items():
            for _fn, width, ref, _sc in entries:
                if ref == args.clk and width == 1:
                    clk_ids.add(id_code)
                if ref == args.rst_n and width == 1:
                    rst_n_ids.add(id_code)
                if ref == args.halted and width == 1:
                    halted_ids.add(id_code)

        curr_val = {id_code: "x" * width for id_code, width in width_by_id.items()}
        toggles_by_id = defaultdict(int)

        auto_rst_mode = (args.start_time is None) and bool(rst_n_ids)
        auto_halt_mode = (args.end_time is None) and bool(halted_ids)
        window_started = (args.start_time is None) and (not auto_rst_mode)
        window_ended = False

        cur_time = 0
        first_active_time = None
        last_active_time = None
        counted_cycles = 0
        pending_events = []

        def flush_timestamp(ts: int, events):
            nonlocal window_started, window_ended, first_active_time, last_active_time, counted_cycles
            if window_ended or not events:
                return
            if args.end_time is not None and ts > args.end_time:
                window_ended = True
                return

            prev_snapshot = {}
            for id_code, new_val in events:
                if id_code not in prev_snapshot:
                    prev_snapshot[id_code] = curr_val.get(id_code, "x" * len(new_val))
                curr_val[id_code] = new_val

            # Check window start
            if not window_started:
                if args.start_time is not None and ts >= args.start_time:
                    window_started = True
                elif auto_rst_mode:
                    if any(curr_val[rid] == "1" for rid in rst_n_ids):
                        window_started = True
                        # Do not count the reset-release edge timestamp itself if only reset changed
                        # Active clock cycles start on subsequent timestamps
                        if not any(
                            cid in prev_snapshot and prev_snapshot[cid] == "0" and curr_val[cid] == "1"
                            for cid in clk_ids
                        ):
                            return

            if not window_started or window_ended:
                return

            if first_active_time is None:
                first_active_time = ts
            last_active_time = ts

            # Count clock rising edges in active window
            if any(
                cid in prev_snapshot and prev_snapshot[cid] == "0" and curr_val[cid] == "1"
                for cid in clk_ids
            ):
                counted_cycles += 1

            # Count 0<->1 bit transitions for selected nets
            for id_code, old_val in prev_snapshot.items():
                if id_code in selected_ids:
                    new_val = curr_val[id_code]
                    t = count_bit_toggles(old_val, new_val)
                    if t > 0:
                        mult = len(selected_ids[id_code])
                        toggles_by_id[id_code] += t * mult

            # Close window after commit cycle that asserts halted=1
            if auto_halt_mode:
                if any(
                    hid in prev_snapshot and prev_snapshot[hid] == "0" and curr_val[hid] == "1"
                    for hid in halted_ids
                ):
                    window_ended = True

        in_dumpvars = False
        for raw in f:
            line = raw.strip()
            if not line:
                continue
            if line.startswith("$"):
                if line.startswith("$dumpvars"):
                    in_dumpvars = True
                elif line.startswith("$end") and in_dumpvars:
                    in_dumpvars = False
                    flush_timestamp(cur_time, pending_events)
                    pending_events = []
                continue

            if line.startswith("#"):
                flush_timestamp(cur_time, pending_events)
                pending_events = []
                cur_time = int(line[1:])
                if window_ended:
                    break
                continue

            if line[0] in ("b", "B"):
                parts = line.split()
                if len(parts) == 2:
                    bits = parts[0][1:]
                    id_code = parts[1]
                    if id_code in width_by_id:
                        pending_events.append((id_code, expand_vector(bits, width_by_id[id_code])))
            elif line[0] in ("r", "R"):
                # Real value; not bit-toggle counted
                continue
            elif len(line) >= 2 and line[0].lower() in ("0", "1", "x", "z"):
                val = line[0].lower()
                id_code = line[1:].strip()
                if id_code in width_by_id:
                    pending_events.append((id_code, val))

        if not window_ended:
            flush_timestamp(cur_time, pending_events)

    cycles = args.cycles if args.cycles is not None else counted_cycles
    total_toggles = sum(toggles_by_id.values())
    clk_toggles = sum(v for k, v in toggles_by_id.items() if k in clk_ids)
    non_clk_toggles = total_toggles - clk_toggles

    total_per_cyc = (total_toggles / cycles) if cycles > 0 else 0.0
    non_clk_per_cyc = (non_clk_toggles / cycles) if cycles > 0 else 0.0

    net_count = sum(len(v) for v in selected_ids.values())
    bit_count = sum(e[1] for entries in selected_ids.values() for e in entries)

    ranked = sorted(
        (
            (toggles_by_id[id_code], selected_ids[id_code][0][0], selected_ids[id_code][0][1])
            for id_code in toggles_by_id
        ),
        key=lambda item: (-item[0], item[1]),
    )

    print(f"VCD: {args.vcd_path}")
    print(f"Scope: {args.scope if args.scope else '<ALL>'} (nets={net_count}, bits={bit_count})")
    print(f"Window: {first_active_time} .. {last_active_time}")
    print(f"Cycles: {cycles}")
    print(f"Total bit toggles (0<->1): {total_toggles} ({total_per_cyc:.4f} toggles/cycle)")
    print(f"Non-clock bit toggles:     {non_clk_toggles} ({non_clk_per_cyc:.4f} toggles/cycle)")
    if args.exclude_clk:
        print(f"Primary metric (exclude_clk): {non_clk_per_cyc:.4f} toggles/cycle")
    else:
        print(f"Primary metric (total):       {total_per_cyc:.4f} toggles/cycle")

    if args.top > 0 and ranked:
        print(f"Top {min(args.top, len(ranked))} toggling nets:")
        for t, name, width in ranked[: args.top]:
            print(f"  {t:8d}  [{width:2d}b]  {name}")

    if args.json:
        payload = {
            "vcd_path": args.vcd_path,
            "scope": args.scope or "<ALL>",
            "nets": net_count,
            "bits": bit_count,
            "window_start": first_active_time,
            "window_end": last_active_time,
            "cycles": cycles,
            "total_toggles": total_toggles,
            "non_clk_toggles": non_clk_toggles,
            "total_toggles_per_cycle": total_per_cyc,
            "non_clk_toggles_per_cycle": non_clk_per_cyc,
            "top_nets": [
                {"name": name, "width": width, "toggles": t}
                for t, name, width in ranked[: args.top]
            ],
        }
        with open(args.json, "w", encoding="utf-8", newline="\n") as jf:
            json.dump(payload, jf, indent=2)
            jf.write("\n")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
