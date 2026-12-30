# CPU Mini 8-bit · Tổng hợp PA1

RTL tại `bfd8003`. Yosys 0.33, ABC, OpenSTA 2.6.0. Dùng SKY130 HD
`sky130_fd_sc_hd__tt_025C_1v80.lib` có sẵn trên máy, góc TT 25 °C, 1,80 V.
SHA-256 thư viện `ec0e1067a35c8bf20b11e58d1e8ac53326067e4dac84a125cc1b917a3518d0d9`.

## Tái lập từ thư mục gốc

```sh
make lint PA=pa1
make verify PA=pa1
make timing PA=pa1 PROFILE=raw PERIOD=20
make timing PA=pa1 PROFILE=buffered PERIOD=20
```

Có thể truyền `LIB=/duong/dan/thu_vien.lib`. Lệnh timing gọi synth trước,
sau đó dùng OpenSTA trong Docker OpenLane 2.3.10. Nếu chỉ cần Yosys,
chạy `make synth PA=pa1`. Kết quả cục bộ nằm trong
`build/synth/pa1/<profile>/{cpu8_top,alu}/`. Xem `area.txt`, `depth.txt`,
`mapped.v`, `timing.log` và `alu/equiv.log`. Dùng thư mục riêng cho từng cấu hình.
Xem các dòng VIOLATED trong timing.log ngay cả khi công cụ chạy thành công.

## Kết quả trước bố trí và đi dây

| Mạch | Cấu hình | Cell | FF | Diện tích cell (µm²) | Slack max (ns) | Slack min (ns) |
|---|---|---:|---:|---:|---:|---:|
| CPU | raw | 5799 | 2181 | 87094.7808 | −1.4691 | 0.1504 |
| CPU | buffered | 6261 | 2181 | 89568.4032 | 16.4287 | 0.1672 |
| ALU độc lập | raw | 99 | 0 | 633.1072 | 17.3259 | 0.2257 |
| ALU độc lập | buffered | 100 | 0 | 703.1744 | 17.7434 | 0.2257 |

Độ sâu bằng Yosys `ltp -noff` sau flatten trên bản sao trước ánh xạ là
24 tầng cho CPU và 21 cho ALU. Số tầng logic và đường có độ trễ lớn nhất
có thể khác nhau. Giữ phân cấp khi ánh xạ. ALU bên trong CPU buffered
chiếm 728,1984 µm². Kết quả ánh xạ độc lập được ghi riêng để so sánh hai PA.

Mốc thử 20 ns (50 MHz), clock lý tưởng, delay vào/ra bằng 0, sườn vào 0,1 ns,
tải ra 0,01 pF. ALU dùng clock ảo, độ trễ lớn nhất lần lượt 2,6741 và 2,2566 ns.
Chưa có ký sinh dây, clock tree hoặc bất định clock. Chỉ xét một góc PVT.

Ở cấu hình raw, mux lái ram_raddr[0] chịu 2,6737 pF so với giới hạn 0,1730 pF.
Đường chậm nhất đi từ FSM qua mạng chọn địa chỉ và dữ liệu RAM tới ea_reg[0].
Kết quả raw vượt giới hạn tải và sườn nên chỉ dùng để chẩn đoán.
Cấu hình buffered cho ABC dùng buf_2 và tải 10 fF để chèn đệm, chọn kích thước
cell. Diện tích tăng 2,84%. OpenSTA không báo vi phạm setup, hold, slew hoặc
capacitance trong các kiểm tra trên. Chọn buffered làm mốc so sánh PA2.

RAM 256×8 dùng 2048 FF cùng logic đọc/ghi, chiếm 82879,488 µm² (92,53%).
ROM được tối ưu theo data/program.hex mặc định. Giữ nguyên file này,
data/data.hex, cổng trace, phiên bản công cụ và ràng buộc khi chạy PA2.
FF RAM không tự nạp nội dung HEX lúc cấp nguồn trên silicon. Cần có cơ chế
khởi tạo nếu triển khai phần cứng. Diện tích trên là tổng diện tích cell.

## Kiểm chứng

- Yosys check -mapped -assert đạt cho cả hai cấu hình.
- Yosys SAT chứng minh ALU độc lập sau ánh xạ tương đương RTL cho cả hai cấu hình.
- Verilator lint đạt. RTL so với Golden Model đạt 10/10 ca, 2829 lệnh khớp.
- Chưa kiểm chứng tương đương toàn CPU ở mức cổng hoặc đo công suất.

## Hoạt động chuyển mạch và CPI ở mức RTL

Chạy `make benchmark PA=pa1` từ thư mục gốc với Verilator 5.020.
Dữ liệu đầu vào mặc định trong data/multiply và data/max. Kết quả ở
`build/bench/pa1/summary.csv`. Mỗi chương trình có cpu.vcd, rtl.jsonl,
golden.jsonl, compare.log, cpu.json và alu.json trong thư mục tương ứng.

| Chương trình | OUT | Chu kỳ | Lệnh | CPI | Bit đảo gồm clock | Bỏ clock | Bỏ clock/chu kỳ | ALU/chu kỳ |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Multiply (7 × 9) | 63 | 369 | 86 | 4,2907 | 7903 | 7166 | 19,4201 | 2,7561 |
| Max (3, 12, 7, 250, 9) | 250 | 314 | 73 | 4,3014 | 7523 | 6896 | 21,9618 | 3,0924 |

CPI bằng số chu kỳ hoạt động chia số lệnh commit, gồm HALT và bỏ hai chu kỳ
reset. Đếm từ cạnh lên đầu tiên sau reset đến cạnh lên HALT. Tất cả 159 lệnh
khớp Golden Model. Số chu kỳ từ VCD khớp harness và tổng độ trễ các lệnh theo
bảng điều khiển. Hai lần build riêng cho VCD và CSV giống nhau.

Đếm chuyển mức 0↔1 trên các tín hiệu VCD trong TOP.cpu8_top (77 ID, 553 bit,
gồm trace), bỏ X/Z và khử trùng theo ID. Phạm vi u_alu gồm cả cổng và
tín hiệu nội bộ (1017 lần đảo cho Multiply và 971 cho Max), đã nằm trong
phạm vi CPU. Số liệu phụ thuộc tập tín hiệu được ghi và dữ liệu đầu vào.
Đây là hoạt động RTL, không quy đổi trực tiếp sang công suất hay hoạt động
của netlist sau chèn đệm.
