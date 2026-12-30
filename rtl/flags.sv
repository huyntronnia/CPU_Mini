`timescale 1ns/1ps
// Co Z/C, moi co co enable rieng (flags_we_z / flags_we_c tu FSM).
// z_in phai tinh tu gia tri ACC MOI (sau mux acc_sel), de LOAD cung cap nhat Z.
module flags (
    input  logic clk,
    input  logic rst_n,
    input  logic we_z,
    input  logic we_c,
    input  logic z_in,
    input  logic c_in,
    output logic z,
    output logic c
);
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            z <= 1'b0;
            c <= 1'b0;
        end else begin
            if (we_z) z <= z_in;
            if (we_c) c <= c_in;
        end
    end
endmodule
