# Nhóm 05 – Đề 10 – CPU Mini 8-bit

> Bản khung để nhóm kiểm duyệt. Chưa phải RTL hoặc báo cáo hoàn chỉnh.

## Mục tiêu
CPU tích lũy 8 bit bằng SystemVerilog, RAM 256 byte, ROM chương trình, 12 lệnh,
mô hình vàng Python, demo Verilator/C++ và so sánh PPA hai phương án ALU.

## Thành viên và phân công

| Vai trò | Thành viên | Trách nhiệm | Kiểm chứng chéo |
|---|---|---|---|
| TV1 | Chờ nhóm điền | Datapath, ALU PA1/PA2, assembler | ROM/RAM/OUT của TV3 |
| TV2 | Chờ nhóm điền | Decoder, FSM, golden model | Datapath của TV1 |
| TV3 | Chờ nhóm điền | ROM, RAM, OUT, top, harness C++, Yosys/PPA | Decoder/FSM của TV2 |

Không coi testbench thực hành cá nhân là unit test chính thức của nhóm.

## Cấu trúc
- rtl/: RTL tổng hợp được; top.sv sẽ được nhóm triển khai.
- rtl/pa1/ và rtl/pa2/: ALU hai phương án, cùng tên module và giao diện.
- tb/: testbench; tb_memory.sv hiện là bài thực hành, tb_top.sv chưa có.
- sim/: kết quả mô phỏng cục bộ, không commit.
- synth/reports/: kết quả PPA chính thức khi có RTL và thư viện thống nhất.
- sw/harness/: Verilator C++.
- sw/model/: mô hình vàng Python.
- sw/scripts/: assembler, toggle_count.py (chưa triển khai).
- data/: dữ liệu HEX/testbench; rom.hex hiện chỉ là dữ liệu thực hành.
- doc/: đặc tả, nhật ký lỗi, nhật ký AI, hình và báo cáo PDF.

## Chạy bài thực hành hiện có
Yêu cầu: Ubuntu 24.04, Icarus Verilog, Verilator, GTKWave, G++, Make, Yosys.

```bash
make sim
make sim-verilator
make wave
make synth LIB=/duong/dan/sky130_fd_sc_hd__tt_025C_1v80.lib
```

Makefile hiện là bản thực hành đã chỉnh đường dẫn. Khi nhận được Makefile gốc
của giảng viên, thay bằng bản gốc và chỉ sửa phần cấu hình của nhóm theo yêu cầu.
Mục make demo chính thức sẽ bổ sung sau khi có top và harness C++.

## Bảng PPA (chưa đo)

| Phương án | Cell | FF | Diện tích (µm²) | Độ sâu logic | Bit đảo/chu kỳ | Chu kỳ Fib | Chu kỳ nhân | Chu kỳ max |
|---|---|---|---|---|---|---|---|---|
| PA1 | — | — | — | — | — | — | — | — |
| PA2 | — | — | — | — | — | — | — | — |

Kết quả tổng hợp Output Port thực hành không phải PPA của CPU.
Chưa chốt thư viện Liberty chính thức do giảng viên cấp.
