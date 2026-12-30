`timescale 1ns/1ps
// Program counter 8 bit. we=0: giu. we=1: sel=1 -> target, sel=0 -> pc+1 (mod 256).
module pc (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       we,
    input  logic       sel,
    input  logic [7:0] target,
    output logic [7:0] pc_q
);
    always_ff @(posedge clk) begin
        if (!rst_n)  pc_q <= 8'h00;
        else if (we) pc_q <= sel ? target : pc_q + 8'd1;
    end
endmodule
