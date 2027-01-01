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
- rtl/: RTL tổng hợp được; top.sv tích hợp cpu8_top.
- rtl/pa1/ và rtl/pa2/: ALU hai phương án, cùng tên module và giao diện.
- tb/: testbench; bao gồm tb_memory.sv và tb_top.sv.
- sim/: kết quả mô phỏng cục bộ, không commit.
- synth/reports/: kết quả PPA chính thức khi có RTL và thư viện thống nhất.
- sw/harness/: Verilator C++.
- sw/model/: mô hình vàng Python.
- sw/scripts/: compare_trace.py, toggle_count.py.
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
Dùng make demo để chạy CPU với harness C++.

## So sánh PA1 và PA2

Chạy `make synth PA=pa1` để tổng hợp CPU và ALU độc lập, kiểm tra tương đương ALU.
Chạy `make timing PA=pa1` để tổng hợp và phân tích timing bằng Docker.
Bài thực hành Output Port dùng `make synth-output-port`.

| Phương án | Cell | FF | Diện tích cell (µm²) | Độ sâu trước mapping |
|---|---:|---:|---:|---:|
| PA1 buffered | 6261 | 2181 | 89568.4032 | 24 |
| PA2 buffered | 6245 | 2181 | 89493.3312 | 36 |

[Xem điều kiện đo, giới hạn và kết quả PA1](synth/reports/pa1.md).

[So sánh PA1 và PA2 trên Fibonacci, Multiply và Max](synth/reports/pa1-pa2.md).
Bảng trên dùng ROM mặc định. Chạy `make alu-equiv` để so sánh hai ALU.
Dùng `make verify PA=pa2` cho 14 ca, `make benchmark PA=pa2` cho ba chương trình.
