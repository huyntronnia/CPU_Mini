
# TV2 - Control and Verification Report

## 1. Completed Modules

- Instruction Decoder
- 9-state FSM
- Control Signal Table
- Python Golden Model
- Trace Comparator
- Multiply Program and Test Cases
- Datapath Cross-verification
- CPU Top Testbench

## 2. Verified RTL Versions

- TV1: cc49f2c (PA1 Datapath)
- TV3: 7a827c4 (CPU Top and Harness)
- TV2: 0034055 (Top Testbench)

## 3. Verification Results

| Module | Result |
|---|---|
| Decoder | 65580 vectors PASS |
| FSM | 248 checks PASS |
| ALU PA1 | 20/20 PASS |
| ACC | 7/7 PASS |
| Flags | 7/7 PASS |
| PC | 10/10 PASS |
| CPU Top | PASS |
| RTL vs Golden Model | 10/10 cases PASS |

Total matched instruction commits: 2829.

## 4. CPU Top Verification

- Reset during STORE
- LOAD and STORE
- Arithmetic and flag updates
- JMP, JZ and JC
- PC wraparound FF to 00
- Instruction latency and commit trace
- HALT and illegal instruction
- Fault reset

## 5. Fixed Issues

- Updated PC testbench port from q to pc_q.
- Corrected expected Zero flag for unused ALU operation codes.
- Connected unused fault testbench outputs explicitly.

## 6. Evidence

Datapath and top simulation:
- sim/logs/
- sim/tb_alu.vcd
- sim/tb_acc.vcd
- sim/tb_flags.vcd
- sim/tb_pc.vcd
- sim/tb_top.vcd

Integration regression:
- CPU_Mini_verify/sim/verify/
- golden.jsonl
- rtl.jsonl
- compare.log

Regression command: make verify PA=pa1

Generated simulation files are kept locally
and are not committed to GitHub.

## 7. Pending Work

- ALU PA2 verification after TV1 delivery.
- Confirm unused ALU opcode behavior with TV1.
- Fibonacci regression after program delivery.
- Final integrated regression and team review.

Conclusion: PA1 passed all executed verification
cases. PA2 has not yet been verified.

