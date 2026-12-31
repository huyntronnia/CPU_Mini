`timescale 1ns/1ps
// ALU 8 bit - Phuong an 2 (PA2): ADD va SUB dung chung mot bo cong.
// SUB: A - B = A + (NOT B) + 1 (bu hai).
// alu_op, z, c: cung quy uoc voi PA1.
module alu (
    input  logic [7:0] a,        // ACC cu
    input  logic [7:0] b,        // operand_reg (du lieu doc tu RAM)
    input  logic [2:0] alu_op,
    output logic [7:0] result,
    output logic       z,
    output logic       c
);

    logic       sub;
    logic [7:0] b_mux;
    logic [8:0] sum9;

    assign sub   = (alu_op == 3'd1);
    assign b_mux = b ^ {8{sub}};
    assign sum9  = {1'b0, a} + {1'b0, b_mux} + {8'd0, sub};

    always_comb begin
        result = 8'h00;
        c      = 1'b0;
        case (alu_op)
            3'd0, 3'd1: begin result = sum9[7:0]; c = sum9[8]; end
            3'd2: result = a & b;
            3'd3: result = a | b;
            3'd4: result = a ^ b;
            default: result = 8'h00;
        endcase
    end

    assign z = (result == 8'h00);

endmodule
