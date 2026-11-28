`timescale 1ns/1ps
module output_port (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       we,
    input  logic [7:0] wdata,
    output logic [7:0] out_data
);
    // Chan output luu gia tri den lan ghi tiep theo.
    always_ff @(posedge clk) begin
        if (!rst_n)
            out_data <= 8'h00;
        else if (we)
            out_data <= wdata;
    end
endmodule