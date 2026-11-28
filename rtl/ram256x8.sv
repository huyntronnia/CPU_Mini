`timescale 1ns/1ps
module ram256x8 (
    input  logic       clk,
    input  logic       we,
    input  logic [7:0] addr,
    input  logic [7:0] wdata,
    output logic [7:0] rdata
);
    // 256 dia chi, moi dia chi chua 8 bit.
    logic [7:0] mem [0:255];

    // Ghi tai canh len clock.
    always_ff @(posedge clk) begin
        if (we)
            mem[addr] <= wdata;
    end

    // Doc bat dong bo: doi addr la rdata thay doi.
    assign rdata = mem[addr];
endmodule