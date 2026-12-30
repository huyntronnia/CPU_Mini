`timescale 1ns/1ps
module ram256x8 #(
    parameter INIT_FILE = "data/data.hex"
) (
    input  logic       clk,
    input  logic       we,
    input  logic [7:0] raddr,
    input  logic [7:0] waddr,
    input  logic [7:0] wdata,
    output logic [7:0] rdata
);
    logic [7:0] mem [0:255];

    initial begin
        $readmemh(INIT_FILE, mem);
    end

    always_ff @(posedge clk) begin
        if (we) begin
            mem[waddr] <= wdata;
        end
    end

    assign rdata = mem[raddr];
endmodule
