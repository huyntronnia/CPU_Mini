`timescale 1ns/1ps
module output_port (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       we,
    input  logic [7:0] wdata,
    output logic [7:0] out_data,
    output logic       out_valid
);
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            out_data  <= 8'h00;
            out_valid <= 1'b0;
        end else begin
            out_valid <= we;
            if (we) begin
                out_data <= wdata;
            end
        end
    end
endmodule
