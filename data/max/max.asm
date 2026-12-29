; Unsigned Max program - CPU Mini 8-bit (Group 05 - Topic 10)
; RAM[0x00] = 0x00 (const 0), RAM[0x01] = 0x01 (const 1)
; RAM[0x30] = ptr, RAM[0x31] = count, RAM[0x32] = max
; Array stored at RAM[ptr .. ptr + count - 1]

start:
    LOAD  0x00      ; PC=0x00 (0000): ACC <- 0
    STORE 0x32      ; PC=0x01 (1032): max <- 0
loop:
    LOAD  0x31      ; PC=0x02 (0031): ACC <- count, Z = (count == 0)
    JZ    done      ; PC=0x03 (8010): if count == 0 -> done
    LOAD  0x32      ; PC=0x04 (0032): ACC <- max
    SUB   @0x30     ; PC=0x05 (3830): ACC <- max - RAM[ptr], C=1 if max >= RAM[ptr]
    JC    keep      ; PC=0x06 (9009): if max >= RAM[ptr] -> keep
    LOAD  @0x30     ; PC=0x07 (0830): ACC <- RAM[ptr]
    STORE 0x32      ; PC=0x08 (1032): max <- RAM[ptr]
keep:
    LOAD  0x30      ; PC=0x09 (0030): ACC <- ptr
    ADD   0x01      ; PC=0x0A (2001): ACC <- ptr + 1
    STORE 0x30      ; PC=0x0B (1030): ptr <- ptr + 1
    LOAD  0x31      ; PC=0x0C (0031): ACC <- count
    SUB   0x01      ; PC=0x0D (3001): ACC <- count - 1
    STORE 0x31      ; PC=0x0E (1031): count <- count - 1
    JMP   loop      ; PC=0x0F (7002): jump to loop
done:
    LOAD  0x32      ; PC=0x10 (0032): ACC <- max
    OUT             ; PC=0x11 (A000): output max byte
    HALT            ; PC=0x12 (B000): halt CPU
