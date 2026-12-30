; Multiply A * COUNT modulo 256
; RAM[0x01] = 1
; RAM[0x10] = A
; RAM[0x11] = COUNT
; RAM[0x12] = PRODUCT

LOOP:
    LOAD 0x11
    JZ DONE

    LOAD 0x12
    ADD 0x10
    STORE 0x12

    LOAD 0x11
    SUB 0x01
    STORE 0x11

    JMP LOOP

DONE:
    LOAD 0x12
    OUT
    HALT
