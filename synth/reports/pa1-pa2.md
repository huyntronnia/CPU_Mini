# CPU Mini · So sánh PA1 và PA2

Nhóm 05, đề 10. RTL ở develop sau PR #9 và #7 (82e8277).
PA1 mô tả ADD và SUB riêng. PA2 dùng chung bộ cộng, đảo có điều kiện toán
hạng B và cộng thêm 1 khi trừ. Giữ nguyên FSM, RAM và các cổng trace.

**Ở 50 MHz, PA2 tiết kiệm diện tích và giảm số bit đảo quan sát được trên
cả ba chương trình. PA1 có nhiều dư địa timing hơn.** Hai PA hoàn thành
cùng số lệnh trong cùng số chu kỳ. Không có bằng chứng PA2 chạy nhanh hơn.

## Kiểm chứng và thời gian thực thi

Cả hai PA qua lint và 8 testbench. So sánh 524.288 tổ hợp A, B và alu_op,
bao gồm cả 3 mã dự phòng, cho cùng kết quả và cờ Z, C. Mỗi PA khớp Golden
Model 3.219 lệnh trong 14 ca. Bốn ca Fibonacci dùng N bằng 0, 1, 10 và 16.
Đã so sánh trực tiếp hai trace JSONL trên từng chương trình mặc định.

| Chương trình | OUT | Lệnh | Chu kỳ | CPI | Thời gian ở 50 MHz (µs) |
|---|---|---:|---:|---:|---:|
| Fibonacci N=10 | 0 1 1 2 3 5 8 13 21 34 | 143 | 610 | 4,2657 | 12,20 |
| Multiply 7 × 9 | 63 | 86 | 369 | 4,2907 | 7,38 |
| Max [3,12,7,250,9] | 250 | 73 | 314 | 4,3014 | 6,28 |

CPI = chu kỳ / số lệnh commit. Bỏ hai chu kỳ reset, tính cả HALT.
Thời gian ghi trong bảng bằng số chu kỳ nhân 20 ns.

## Hoạt động chuyển mạch RTL

| Chương trình | Bit đảo CPU PA1 → PA2 | Bit đảo CPU/chu kỳ PA1 → PA2 | Giảm CPU | Bit đảo ALU PA1 → PA2 | Giảm ALU |
|---|---:|---:|---:|---:|---:|
| Fibonacci | 11985 → 11739 | 19,6475 → 19,2443 | 2,05% | 1482 → 1236 | 16,60% |
| Multiply | 7166 → 7142 | 19,4201 → 19,3550 | 0,33% | 1017 → 993 | 2,36% |
| Max | 6896 → 6866 | 21,9618 → 21,8662 | 0,44% | 971 → 941 | 3,09% |

Verilator ghi VCD từ cạnh lên đầu tiên sau reset đến cạnh HALT. Đếm 0↔1
trong TOP.cpu8_top, bỏ clock và X/Z, khử trùng theo ID. Có 553 bit gồm trace,
77 ID ở PA1 và 78 ở PA2. u_alu gồm cổng và tín hiệu nội bộ, đã nằm trong CPU.
Tập tín hiệu nội bộ khác nhau giữa hai thiết kế. Chưa đo năng lượng hoặc
công suất, chưa tính điện dung, glitch hay chuyển mạch của cây clock.

## Tổng hợp và timing

Yosys 0.33, ABC buffered, OpenSTA 2.6.0, SKY130 HD TT 25 °C 1,80 V.
Giữ phân cấp, clock lý tưởng 20 ns, trễ I/O bằng 0, sườn vào 0,1 ns,
tải ra 10 fF. Diện tích là tổng diện tích cell. Kết quả trước layout,
chưa xét ký sinh dây hoặc các góc PVT khác.

| Chỉ tiêu | PA1 | PA2 |
|---|---:|---:|
| Cell ALU độc lập | 100 | 95 |
| Diện tích ALU độc lập (µm²) | 703,1744 | 664,3872 |
| Trễ lớn nhất ALU độc lập (ns) | 2,2566 | 2,7804 |
| Độ sâu ALU trước mapping | 21 | 25 |
| Diện tích ALU tích hợp với ROM mặc định (µm²) | 728,1984 | 653,1264 |
| Diện tích CPU với ROM mặc định (µm²) | 89568,4032 | 89493,3312 |
| Độ sâu CPU trước mapping với ROM mặc định | 24 | 36 |

ALU độc lập giảm 5,52% diện tích nhưng tăng 23,21% độ trễ. Với ROM mặc
định, đường chậm nhất của PA1 qua RAM đến ea_reg[0], của PA2 qua ALU
đến trace_acc[7]. RAM chiếm khoảng 92,5% diện tích CPU, nên mức tiết kiệm
toàn CPU nhỏ hơn nhiều. SAT đã xác nhận từng ALU độc lập sau ánh xạ
tương đương RTL. Chưa chứng minh tương đương toàn CPU sau tổng hợp.

### Tổng hợp lại với từng ảnh ROM

| ROM | Cell PA1 → PA2 | Diện tích CPU PA1 → PA2 (µm²) | Giảm | Setup slack PA1 → PA2 (ns) |
|---|---:|---:|---:|---:|
| Fibonacci | 6281 → 6270 | 89689,7696 → 89620,9536 | 0,077% | 16,4287 → 15,6805 |
| Multiply | 6279 → 6266 | 89678,5088 → 89618,4512 | 0,067% | 16,4287 → 15,6916 |
| Max | 6292 → 6282 | 89729,8080 → 89711,0400 | 0,021% | 16,4287 → 15,6805 |

Mỗi cặp dùng cùng program.hex và data.hex của chương trình tương ứng.
Yosys tối ưu logic ROM theo nội dung. Đây là sáu netlist khác nhau, không
phải diện tích của một chip thay đổi trong khi chạy. Mọi cấu hình đều đạt
setup và hold với hold slack 0,1672 ns. OpenSTA không báo vi phạm slew
hay capacitance. RAM dùng FF, cần cơ chế nạp dữ liệu khi triển khai thực tế.

## Tái lập từ thư mục gốc

```bash
set -e
make alu-equiv
for pa in pa1 pa2; do
    make lint PA="$pa"
    for tb in memory decoder fsm alu acc flags pc top; do
        make sim PA="$pa" TB_TOP="tb_$tb"
    done
    make verify PA="$pa"
    make benchmark PA="$pa"
    make timing PA="$pa" PROFILE=buffered PERIOD=20
    for prog in fibonacci multiply max; do
        make timing-program PROGRAM="$prog" PA="$pa" PROFILE=buffered PERIOD=20
    done
done
```

Xem `build/bench/<PA>/summary.csv` và `build/programs/<PROGRAM>/build/synth/<PA>/buffered/`.
Các thư mục build và sim chỉ lưu cục bộ. Dùng cùng thư viện và Docker
như hướng dẫn trong [báo cáo PA1](pa1.md).
