
import argparse
import json
import sys


FIELDS = [
    "trace_valid",
    "trace_pc",
    "trace_ir",
    "trace_next_pc",
    "trace_acc",
    "trace_z",
    "trace_c",
    "trace_mem_we",
    "trace_mem_addr",
    "trace_mem_data",
    "out_valid",
    "out_data",
    "halted",
    "fault"
]


def load_trace(path):
    records = []

    with open(path, "r", encoding="utf-8") as f:
        for line_number, line in enumerate(f, 1):

            if not line.strip():
                continue

            record = json.loads(line)

            if not isinstance(record, dict):
                raise ValueError(
                    f"{path}:{line_number}: invalid record"
                )

            for field in FIELDS:
                if field not in record:
                    raise ValueError(
                        f"{path}:{line_number}: missing {field}"
                    )

            if record["trace_valid"] not in (0, 1):
                raise ValueError(
                    f"{path}:{line_number}: invalid trace_valid"
                )

            if record["trace_valid"] == 1:
                records.append(record)

    return records


def compare_traces(expected, actual):
    if not expected or not actual:
        print("FAIL: Empty commit trace")
        return False

    if len(expected) != len(actual):
        print("FAIL: Different trace lengths")
        print(f"Expected: {len(expected)}")
        print(f"Actual:   {len(actual)}")
        return False

    for index, (exp, act) in enumerate(
        zip(expected, actual), start=1
    ):
        for field in FIELDS:

            # RAM address/data are valid only on STORE
            if field in (
                "trace_mem_addr",
                "trace_mem_data"
            ) and exp["trace_mem_we"] == 0:
                continue

            if exp[field] != act[field]:
                print(f"FAIL at commit {index}")
                print(f"PC: 0x{exp['trace_pc']:02X}")
                print(f"IR: 0x{exp['trace_ir']:04X}")
                print(f"Field: {field}")
                print(f"Expected: {exp[field]}")
                print(f"Actual:   {act[field]}")
                return False

    print(f"PASS: All {len(expected)} commits matched")
    return True


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument("expected")
    parser.add_argument("actual")

    args = parser.parse_args()

    try:
        expected = load_trace(args.expected)
        actual = load_trace(args.actual)

        if compare_traces(expected, actual):
            return 0

        return 1

    except (OSError, ValueError) as e:
        print(f"ERROR: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())

