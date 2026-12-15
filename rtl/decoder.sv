module decoder (
    input  logic [15:0] ir,

    output logic [3:0] opcode,
    output logic       indirect,
    output logic [7:0] operand,
    output logic       illegal
);

    assign opcode   = ir[15:12];
    assign indirect = ir[11];
    assign operand  = ir[7:0];

    always_comb begin
        illegal = 1'b0;

        case (opcode)

            // LOAD, STORE, ADD, SUB, AND, OR, XOR
            4'h0, 4'h1, 4'h2, 4'h3,
            4'h4, 4'h5, 4'h6: begin
                illegal = (ir[10:8] != 3'b000);
            end

            // JMP, JZ, JC
            4'h7, 4'h8, 4'h9: begin
                illegal = (ir[11:8] != 4'b0000);
            end

            // OUT, HALT
            4'hA, 4'hB: begin
                illegal = (ir[11:0] != 12'b0);
            end

            // Invalid opcode
            default: begin
                illegal = 1'b1;
            end

        endcase
    end

endmodule
