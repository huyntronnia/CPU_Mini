# Chương trình Tìm Max Unsigned (`data/max/`)

## Bố trí bộ nhớ RAM
- `0x00`: hằng `0x00`
- `0x01`: hằng `0x01`
- `0x30`: `ptr` (con trỏ tới phần tử hiện tại)
- `0x31`: `count` (số phần tử còn lại)
- `0x32`: `max` (giá trị lớn nhất tạm thời)
- `0x40..0xFF`: vùng mảng dữ liệu đầu vào (tối đa 192 phần tử nếu bắt đầu từ `0x40`)

## Thuật toán (`max.asm`)
1. Khởi tạo `max = 0`.
2. Kiểm tra `count == 0` trước vòng lặp (`LOAD 0x31` + `JZ done`).
3. Tính `max - RAM[ptr]` bằng `SUB @0x30`. Nếu `C = 1` (`max >= RAM[ptr]` theo unsigned), nhảy `JC keep`; ngược lại cập nhật `max <- RAM[ptr]`.
4. Tăng `ptr += 1`, giảm `count -= 1`, lặp lại tới khi `count == 0`.
5. Xuất `max` qua `OUT` và dừng bằng `HALT`.

## Bộ dữ liệu kiểm thử
| File dữ liệu | Mô tả | Kết quả `OUT` mong đợi |
|---|---|---|
| `data.hex` | Mẫu nghiệm thu `[3, 12, 7, 250, 9]` tại `0x40..0x44` | `0xFA` (`250`) |
| `data_count0.hex` | Biên `count = 0` | `0x00` (`0`) |
| `data_first_unsigned.hex` | Max ở phần tử đầu, kiểm tra unsigned `[0xFF, 0x80, 0x00, 0x7F]` | `0xFF` (`255`) |
| `data_last_ram_end.hex` | Max ở phần tử cuối sát biên RAM `0xFC..0xFF` | `0xFF` (`255`) |
