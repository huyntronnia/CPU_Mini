`timescale 1ns/1ps
// ALU 8 bit - Phuong an 1 (PA1): ADD va SUB la hai bieu thuc rieng.
// alu_op (khop fsm.sv): 000 ADD, 001 SUB, 010 AND, 011 OR, 100 XOR.
// z : result == 0.
// c : ADD -> carry-out; SUB -> 1 neu A >= B (khong muon); logic -> 0.
//     Viec giu C o lenh logic/LOAD do flags_we_c = 0 (flags.sv) dam nhiem.
module alu (
    input  logic [7:0] a,        // ACC cu
    input  logic [7:0] b,        // operand_reg (du lieu doc tu RAM)
    input  logic [2:0] alu_op,
    output logic [7:0] result,
    output logic       z,
    output logic       c
);

    logic [8:0] sum9;
    logic [8:0] diff9;

    assign sum9  = {1'b0, a} + {1'b0, b};
    assign diff9 = {1'b0, a} - {1'b0, b};

    always_comb begin
        result = 8'h00;
        c      = 1'b0;
        case (alu_op)
            3'd0: begin result = sum9[7:0];  c = sum9[8];  end
            3'd1: begin result = diff9[7:0]; c = ~diff9[8]; end
            3'd2: result = a & b;
            3'd3: result = a | b;
            3'd4: result = a ^ b;
            default: result = 8'h00;
        endcase
    end

    assign z = (result == 8'h00);

endmodule
