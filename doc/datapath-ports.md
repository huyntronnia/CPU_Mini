# Datapath (TV1) - bang cong v0.1 (de xuat, cho TV2/TV3 duyet)

Ma `alu_op` va cac tin hieu dieu khien lay NGUYEN tu `rtl/fsm.sv` cua TV2.

| alu_op | Phep | c |
|---|---|---|
| 000 | ADD | carry-out |
| 001 | SUB | 1 neu A >= B (khong muon) |
| 010 | AND | 0 (FSM khong bat flags_we_c) |
| 011 | OR  | 0 |
| 100 | XOR | 0 |

| Module | Cong vao | Cong ra | Ghi chu |
|---|---|---|---|
| `alu` (rtl/pa1, rtl/pa2) | a[7:0]=ACC, b[7:0]=operand_reg, alu_op[2:0] | result[7:0], z, c | to hop |
| `acc` | clk, rst_n, we=acc_we, d[7:0] | q[7:0] | reset dong bo, ve 0 |
| `flags` | clk, rst_n, we_z=flags_we_z, we_c=flags_we_c, z_in, c_in | z, c | reset ve 0; moi co enable rieng |
| `pc` | clk, rst_n, we=pc_we, sel=pc_sel, target[7:0]=operand | pc_q[7:0] | sel=1: target; sel=0: pc+1 mod 256 |

Noi day trong `top.sv` (TV3):
- `acc_d = acc_sel ? alu_result : operand_reg`  (LOAD: acc_sel=0)
- `flags.z_in = (acc_d == 0)`  <- Z tinh tu ACC MOI, khong lay `alu.z`, vi LOAD khong qua ALU
- `flags.c_in = alu_c`
