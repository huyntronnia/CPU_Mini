
import argparse
import json
import re
import sys


def load_hex(path, digits):
    with open(path, "r", encoding="utf-8") as f:
        lines = f.read().splitlines()

    if len(lines) != 256:
        raise ValueError(f"{path}: expected 256 lines")

    pattern = rf"[0-9a-fA-F]{{{digits}}}"

    for i, line in enumerate(lines):
        if not re.fullmatch(pattern, line):
            raise ValueError(f"{path}: invalid HEX at line {i + 1}")

    return [int(line, 16) for line in lines]


class CPUModel:

    def __init__(self, program, data):
        self.rom = list(program)
        self.ram = list(data)
        self.reset()

    def reset(self):
        self.pc = 0
        self.acc = 0
        self.z = 0
        self.c = 0
        self.halted = False
        self.fault = False
        self.out_data = 0
        self.outputs = []
        self.instructions = 0

    def step(self):

        if self.halted:
            return None

        old_pc = self.pc
        ir = self.rom[self.pc]

        opcode = (ir >> 12) & 0xF
        indirect = (ir >> 11) & 1
        operand = ir & 0xFF

        next_pc = (self.pc + 1) & 0xFF

        mem_we = 0
        mem_addr = 0
        mem_data = 0
        out_valid = 0

        # Validate instruction encoding
        if opcode <= 6:
            illegal = (ir & 0x0700) != 0
        elif opcode <= 9:
            illegal = (ir & 0x0F00) != 0
        elif opcode <= 11:
            illegal = (ir & 0x0FFF) != 0
        else:
            illegal = True

        # Invalid instruction
        if illegal:
            self.fault = True
            self.halted = True
            next_pc = self.pc

        # Memory instructions
        elif opcode <= 6:

            ea = self.ram[operand] if indirect else operand
            m = self.ram[ea]

            if opcode == 0:       # LOAD
                self.acc = m

            elif opcode == 1:     # STORE
                self.ram[ea] = self.acc
                mem_we = 1
                mem_addr = ea
                mem_data = self.acc

            elif opcode == 2:     # ADD
                total = self.acc + m
                self.acc = total & 0xFF
                self.c = int(total > 255)

            elif opcode == 3:     # SUB
                self.c = int(self.acc >= m)
                self.acc = (self.acc - m) & 0xFF

            elif opcode == 4:     # AND
                self.acc &= m

            elif opcode == 5:     # OR
                self.acc |= m

            elif opcode == 6:     # XOR
                self.acc ^= m

            if opcode != 1:
                self.z = int(self.acc == 0)

        elif opcode == 7:         # JMP
            next_pc = operand

        elif opcode == 8:         # JZ
            if self.z:
                next_pc = operand

        elif opcode == 9:         # JC
            if self.c:
                next_pc = operand

        elif opcode == 10:        # OUT
            self.out_data = self.acc
            self.outputs.append(self.acc)
            out_valid = 1

        elif opcode == 11:        # HALT
            self.halted = True
            next_pc = self.pc

        self.pc = next_pc
        self.instructions += 1

        return {
            "trace_valid": 1,
            "trace_pc": old_pc,
            "trace_ir": ir,
            "trace_next_pc": self.pc,
            "trace_acc": self.acc,
            "trace_z": self.z,
            "trace_c": self.c,
            "trace_mem_we": mem_we,
            "trace_mem_addr": mem_addr,
            "trace_mem_data": mem_data,
            "out_valid": out_valid,
            "out_data": self.out_data,
            "halted": int(self.halted),
            "fault": int(self.fault)
        }

    def run(self, max_steps=100000):
        trace = []

        for _ in range(max_steps):
            if self.halted:
                break

            trace.append(self.step())

        if not self.halted:
            raise RuntimeError("CPU timeout")

        return trace


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("program")
    parser.add_argument("data")
    parser.add_argument("--max-steps", type=int, default=100000)
    args = parser.parse_args()

    try:
        program = load_hex(args.program, 4)
        data = load_hex(args.data, 2)

        cpu = CPUModel(program, data)

        for record in cpu.run(args.max_steps):
            print(json.dumps(record))

    except (OSError, ValueError, RuntimeError) as e:
        print(f"ERROR: {e}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())

