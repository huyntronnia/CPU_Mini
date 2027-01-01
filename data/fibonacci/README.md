# Chương trình Fibonacci (data/fibonacci/)

In ra N số Fibonacci đầu tiên qua lệnh OUT, bắt đầu từ 0.

## Bố trí RAM
- 0x01: hằng số 1
- 0x10: a (số hiện tại, ban đầu 0)
- 0x11: b (số kế tiếp, ban đầu 1)
- 0x12: temp
- 0x13: count (N)

## Thuật toán
1. Nếu count == 0 thì HALT.
2. OUT a.
3. temp = a + b; a = b; b = temp.
4. count = count - 1, quay lại bước 1.

## Xử lý tràn 8 bit
Kết quả lấy modulo 256, chương trình không dừng khi tràn.
14 số đầu (0 đến 233) còn đúng. Số thứ 15 là 377, chỉ còn 121 (0x79).

## Bộ dữ liệu kiểm thử
| File | N | OUT mong đợi |
|---|---|---|
| data.hex | 10 | 0 1 1 2 3 5 8 13 21 34 |
| data_count0.hex | 0 | không in gì |
| data_count1.hex | 1 | 0 |
| data_overflow.hex | 16 | 0 1 1 2 3 5 8 13 21 34 55 89 144 233 121 98 |
