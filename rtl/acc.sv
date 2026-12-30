`timescale 1ns/1ps
// Thanh ghi tich luy 8 bit: reset dong bo muc thap, ghi canh len khi we=1.
module acc (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       we,
    input  logic [7:0] d,
    output logic [7:0] q
);
    always_ff @(posedge clk) begin
        if (!rst_n)    q <= 8'h00;
        else if (we)   q <= d;
    end
endmodule
