`timescale 1ns/1ps
module rom256x16 (
    input  logic [7:0]  addr,
    output logic [15:0] data
);
    // Vi du ROM 256 lenh x 16 bit.
    // 16 bit la LUA CHON TAM THOI cho bai thuc hanh,
    // KHONG PHAI do rong lenh CPU ma nhom da thong nhat.
    logic [15:0] mem [0:255];

    initial begin
        $readmemh("data/rom.hex", mem);
    end

    assign data = mem[addr];
endmodule