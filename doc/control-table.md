
# CPU Mini - Control Signal Table

## FSM States

| State | Encoding | Next State | Active Control Signals |
|---|---|---|---|
| FETCH | 0 | DECODE | ir_we |
| DECODE | 1 | ADDR / BRANCH / OUTPUT / HALTED | Depends on opcode |
| ADDR | 2 | STORE / MEM | ea_we, ea_sel=indirect |
| MEM | 3 | EXEC | ram_addr_sel, operand_we |
| EXEC | 4 | FETCH | acc_we, flags_we_z, pc_we, commit |
| STORE | 5 | FETCH | ram_we, pc_we, commit |
| BRANCH | 6 | FETCH | pc_we, commit |
| OUTPUT | 7 | FETCH | out_we, pc_we, commit |
| HALTED | 8 | HALTED | None |

## EXEC Control

| Instruction | acc_sel | alu_op | flags_we_z | flags_we_c |
|---|---|---|---|---|
| LOAD | 0 | 000 | 1 | 0 |
| ADD | 1 | 000 | 1 | 1 |
| SUB | 1 | 001 | 1 | 1 |
| AND | 1 | 010 | 1 | 0 |
| OR | 1 | 011 | 1 | 0 |
| XOR | 1 | 100 | 1 | 0 |

## Branch Control

| Instruction | pc_we | pc_sel |
|---|---|---|
| JMP | 1 | 1 |
| JZ | 1 | Z |
| JC | 1 | C |

## Halt and Fault

| Condition | commit | halt_set | fault_set |
|---|---|---|---|
| HALT | 1 | 1 | 0 |
| Illegal instruction | 1 | 1 | 1 |

## Instruction Latency

| Instruction | Clock Cycles |
|---|---|
| LOAD, ADD, SUB, AND, OR, XOR | 5 |
| STORE | 4 |
| JMP, JZ, JC, OUT | 3 |
| HALT, Illegal | 2 |

## Notes

- Unlisted control signals default to zero.
- Reset is synchronous and active-low.
- Reset returns the FSM to FETCH.
- Each completed instruction produces one commit.
- HALTED remains active until reset.
- Carry is updated only by ADD and SUB.
- Datapath mux connections must match the integration interface.

