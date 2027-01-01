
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


## 7. PA2 Verification

Verified commit: 465f18e (TV1 PR #6).

| Test | Result |
|---|---|
| ALU PA2 | 20/20 PASS |
| PA1/PA2 exhaustive vectors | 524288/524288 PASS |
| CPU Top PA2 | PASS |
| RTL vs Golden Model PA2 | 10/10 PASS |
| Matched instruction commits | 2829 |

Regression command: make verify PA=pa2

Evidence:
- CPU_Mini/sim/logs/tb_alu_pa2.log
- CPU_Mini_verify_pa2/sim/equiv/result.log
- CPU_Mini_verify_pa2/sim/tb_top_pa2.log
- CPU_Mini_verify_pa2/sim/verify/


## 8. Fibonacci Verification

Verified commit: 9b775c8 (TV1 PR #9).

| Test case | PA1 | PA2 |
|---|---|---|
| Default | PASS | PASS |
| Count 0 | PASS | PASS |
| Count 1 | PASS | PASS |
| Overflow | PASS | PASS |

Fibonacci matched commits: 390 per architecture.

## 9. Final Functional Regression

| Architecture | Passed cases | Matched commits |
|---|---|---|
| PA1 | 14/14 | 3219 |
| PA2 | 14/14 | 3219 |
| Total | 28/28 | 6438 |

Evidence:
- CPU_Mini_verify_fibonacci/sim/

All executed functional verification cases passed.
No functional mismatch detected.

Pending: final team review, PR merges and
regression on the final integrated version.
