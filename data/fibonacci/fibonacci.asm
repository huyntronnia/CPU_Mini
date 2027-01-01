; Fibonacci - in ra N so dau tien, modulo 256
; RAM[0x01] = 1 (hang so)
; RAM[0x10] = a, RAM[0x11] = b, RAM[0x12] = temp, RAM[0x13] = count (N)

loop:
    LOAD  0x13      ; PC=0x00 (0013): ACC <- count, Z = (count == 0)
    JZ    done      ; PC=0x01 (800E): het so can in -> done
    LOAD  0x10      ; PC=0x02 (0010): ACC <- a
    OUT             ; PC=0x03 (A000): in a
    ADD   0x11      ; PC=0x04 (2011): ACC <- a + b (modulo 256)
    STORE 0x12      ; PC=0x05 (1012): temp <- a + b
    LOAD  0x11      ; PC=0x06 (0011): ACC <- b
    STORE 0x10      ; PC=0x07 (1010): a <- b
    LOAD  0x12      ; PC=0x08 (0012): ACC <- temp
    STORE 0x11      ; PC=0x09 (1011): b <- temp
    LOAD  0x13      ; PC=0x0A (0013): ACC <- count
    SUB   0x01      ; PC=0x0B (3001): ACC <- count - 1
    STORE 0x13      ; PC=0x0C (1013): count <- count - 1
    JMP   loop      ; PC=0x0D (7000): lap lai
done:
    HALT            ; PC=0x0E (B000): dung CPU
