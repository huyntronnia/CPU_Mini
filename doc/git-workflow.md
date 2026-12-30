# Quy trình Git của nhóm (3 thành viên)

Mục tiêu: mỗi người làm trên nhánh riêng, `develop` là nhánh tích hợp, `main` chỉ chứa bản ổn định.
Không ai commit trực tiếp lên `main`.

## 1. Sơ đồ nhánh

```
main                                  <- bản nộp / bản chạy được, chỉ merge từ develop
└── develop                           <- nhánh tích hợp, luôn build + sim được
    ├── feature/tv1-datapath-alu      <- TV1: datapath, ALU PA1/PA2, assembler
    ├── feature/<nhanh-cua-ban>       <- TV2: decoder, FSM, golden model
    └── feature/tv3-memory-top-harness<- TV3: ROM, RAM, OUT, top, harness C++, PPA
```

- `feature/*`: nhánh làm việc cá nhân, chỉ người phụ trách push lên.
- `develop`: nơi gom code. Chỉ nhận code qua Pull Request.
- `main`: chỉ merge từ `develop` khi đã chạy `make sim` + review chéo xong.
- `hotfix/<ten-loi>`: sửa gấp lỗi trên `main`, sau đó merge ngược lại `develop`.

## 2. Vùng file thuộc quyền từng người

Chỉ sửa file trong vùng của mình. Đây là cách chống xung đột hiệu quả nhất.

| Thành viên | File / thư mục được sửa |
|---|---|
| TV1 | `rtl/datapath*.sv`, `rtl/alu*.sv`, `rtl/pa1/`, `rtl/pa2/`, `sw/scripts/assembler*` |
| TV2 | `rtl/decoder*.sv`, `rtl/control*.sv`, `rtl/fsm*.sv`, `sw/model/` |
| TV3 | `rtl/rom256x16.sv`, `rtl/ram256x8.sv`, `rtl/output_port.sv`, `rtl/top.sv`, `sw/harness/`, `synth/`, `data/` |
| Cả nhóm | `README.md`, `doc/`, `Makefile` (báo trước khi sửa) |

- `rtl/top.sv` do TV3 giữ. TV1/TV2 **không** sửa `top.sv`; nếu cần đổi port thì báo TV3.
- Testbench cá nhân đặt tên riêng, ví dụ `tb/tb_tv2_decoder.sv`, để không ghi đè `tb/tb_memory.sv` của giảng viên.
- Không commit `sim/`, file `.vcd`, `.vvp`, log, `obj_dir/` (đã có trong `.gitignore`).

## 3. Việc cần làm mỗi ngày

Bắt đầu làm:

```bash
git switch feature/<nhanh-cua-ban>
git fetch origin
git merge origin/develop        # lấy code mới nhất của nhóm vào nhánh mình
```

Kết thúc một phần việc:

```bash
git add <cac-file-vua-sua>
git commit -m "feat(decoder): them giai ma 12 lenh"
git push -u origin feature/<nhanh-cua-ban>
```

Trước khi mở Pull Request, đồng bộ lại một lần nữa để tự giải quyết xung đột trên máy mình:

```bash
git fetch origin
git merge origin/develop
# sua file xung dot -> git add <file> -> git commit
git push
```

## 4. Quy tắc Pull Request

1. PR từ `feature/*` vào `develop`, không bao giờ vào `main`.
2. Tiêu đề rõ: `[TVx] Mo ta ngan`.
3. Người review là người kiểm chứng chéo ghi trong README (TV1 kiểm chứng TV3, TV2 kiểm chứng TV1, TV3 kiểm chứng TV2).
4. Chỉ merge khi: `make sim` chạy qua, không còn conflict, đã review.
5. Xoá nhánh feature sau khi merge (nút Delete branch trên GitHub).
6. Merge `develop` -> `main` bằng PR, gắn tag bản nộp: `git tag -a v1.0 -m "Ban nop"`.

## 5. Quy ước commit message

```
feat(alu): them phep XOR cho PA1
fix(fsm): sua trang thai FETCH bi ket
docs(report): cap nhat bang PPA
test(tb): them testbench decoder
```

- `feat` thêm chức năng, `fix` sửa lỗi, `docs` tài liệu, `test` testbench, `chore` linh tinh.
- Mỗi commit chỉ nên giải quyết một việc, tránh commit cả trăm file.

## 6. Chống xung đột (conflict)

- Kéo code (`git merge origin/develop`) **hằng ngày**, đừng để 1 tuần mới gộp.
- Không format lại toàn bộ file của người khác, không đổi indent hàng loạt.
- Không sửa cùng lúc một file với người khác; nếu buộc phải sửa, chia theo dòng/module và báo trong nhóm.
- Đổi interface module (tên port, độ rộng bus) phải báo nhóm và merge vào `develop` trước, rồi người khác mới cập nhật theo.
- Nếu conflict: mở file, tìm `<<<<<<<`, `=======`, `>>>>>>>`, giữ lại phần đúng, xoá dấu, `git add`, `git commit`.
- Lỡ làm hỏng nhánh: `git switch <nhanh>`, `git reset --hard origin/<nhanh>` (chỉ khi đã chắc chắn muốn bỏ thay đổi cục bộ).

## 7. Xuống dòng (CRLF/LF)

Nhóm dùng cả Windows và Ubuntu nên đã có `.gitattributes` ép `Makefile`, `*.sh`, `*.py` dùng LF.
Nếu file hiện ra "đổi toàn bộ" dù không sửa gì, chạy:

```bash
git add --renormalize .
git commit -m "chore: chuan hoa xuong dong"
```
