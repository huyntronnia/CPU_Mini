`timescale 1ns/1ps
module tb_decoder;
    logic [15:0] ir = 16'h0000;
    logic [3:0]  opcode;
    logic        indirect;
    logic [7:0]  operand;
    logic        illegal;

    int errors = 0;
    int total_vectors = 0;

    decoder dut (
        .ir       (ir),
        .opcode   (opcode),
        .indirect (indirect),
        .operand  (operand),
        .illegal  (illegal)
    );

    task automatic check_dec(
        input logic [15:0] instr_in,
        input logic [3:0]  exp_op,
        input logic        exp_ind,
        input logic [7:0]  exp_operand,
        input logic        exp_illegal,
        input string       label
    );
        ir = instr_in;
        #1;
        total_vectors = total_vectors + 1;
        if (opcode !== exp_op || indirect !== exp_ind ||
            operand !== exp_operand || illegal !== exp_illegal) begin
            $display("FAIL [tb_decoder] %s (ir=0x%04h): got op=%h ind=%b opr=0x%02h ill=%b, expected op=%h ind=%b opr=0x%02h ill=%b",
                label, instr_in, opcode, indirect, operand, illegal,
                exp_op, exp_ind, exp_operand, exp_illegal);
            errors = errors + 1;
        end
    endtask

    initial begin
        int i;
        logic exp_ill;

        $dumpfile("sim/decoder.vcd");
        $dumpvars(0, tb_decoder);

        // Suite 1: 12 valid direct opcodes (0x0..0xB)
        check_dec(16'h0020, 4'h0, 1'b0, 8'h20, 1'b0, "LOAD direct");
        check_dec(16'h103F, 4'h1, 1'b0, 8'h3F, 1'b0, "STORE direct");
        check_dec(16'h2001, 4'h2, 1'b0, 8'h01, 1'b0, "ADD direct");
        check_dec(16'h3055, 4'h3, 1'b0, 8'h55, 1'b0, "SUB direct");
        check_dec(16'h40AA, 4'h4, 1'b0, 8'hAA, 1'b0, "AND direct");
        check_dec(16'h500F, 4'h5, 1'b0, 8'h0F, 1'b0, "OR direct");
        check_dec(16'h60F0, 4'h6, 1'b0, 8'hF0, 1'b0, "XOR direct");
        check_dec(16'h7010, 4'h7, 1'b0, 8'h10, 1'b0, "JMP");
        check_dec(16'h8012, 4'h8, 1'b0, 8'h12, 1'b0, "JZ");
        check_dec(16'h90FF, 4'h9, 1'b0, 8'hFF, 1'b0, "JC");
        check_dec(16'hA000, 4'hA, 1'b0, 8'h00, 1'b0, "OUT");
        check_dec(16'hB000, 4'hB, 1'b0, 8'h00, 1'b0, "HALT");

        // Suite 2: 7 valid indirect memory opcodes (0x0..0x6, I=1) + boundary operands
        check_dec(16'h0830, 4'h0, 1'b1, 8'h30, 1'b0, "LOAD indirect");
        check_dec(16'h1831, 4'h1, 1'b1, 8'h31, 1'b0, "STORE indirect");
        check_dec(16'h2832, 4'h2, 1'b1, 8'h32, 1'b0, "ADD indirect");
        check_dec(16'h3833, 4'h3, 1'b1, 8'h33, 1'b0, "SUB indirect");
        check_dec(16'h4834, 4'h4, 1'b1, 8'h34, 1'b0, "AND indirect");
        check_dec(16'h5835, 4'h5, 1'b1, 8'h35, 1'b0, "OR indirect");
        check_dec(16'h6836, 4'h6, 1'b1, 8'h36, 1'b0, "XOR indirect");
        check_dec(16'h0800, 4'h0, 1'b1, 8'h00, 1'b0, "LOAD indirect 0x00");
        check_dec(16'h18FF, 4'h1, 1'b1, 8'hFF, 1'b0, "STORE indirect 0xFF");

        // Suite 3: Directed illegal encodings
        // Memory opcodes 0..6 with nonzero reserved bits [10:8]
        check_dec(16'h0120, 4'h0, 1'b0, 8'h20, 1'b1, "LOAD reserved[8]");
        check_dec(16'h1920, 4'h1, 1'b1, 8'h20, 1'b1, "STORE indirect reserved[8]");
        check_dec(16'h2200, 4'h2, 1'b0, 8'h00, 1'b1, "ADD reserved[9]");
        check_dec(16'h3C00, 4'h3, 1'b1, 8'h00, 1'b1, "SUB indirect reserved[10]");
        check_dec(16'h47FF, 4'h4, 1'b0, 8'hFF, 1'b1, "AND reserved[10:8]");
        check_dec(16'h5F01, 4'h5, 1'b1, 8'h01, 1'b1, "OR indirect reserved[10:8]");
        check_dec(16'h64AA, 4'h6, 1'b0, 8'hAA, 1'b1, "XOR reserved[10]");

        // Branch opcodes 7..9 with I=1 or nonzero reserved [10:8]
        check_dec(16'h7810, 4'h7, 1'b1, 8'h10, 1'b1, "JMP I=1 illegal");
        check_dec(16'h8812, 4'h8, 1'b1, 8'h12, 1'b1, "JZ I=1 illegal");
        check_dec(16'h9814, 4'h9, 1'b1, 8'h14, 1'b1, "JC I=1 illegal");
        check_dec(16'h7100, 4'h7, 1'b0, 8'h00, 1'b1, "JMP reserved[8]");
        check_dec(16'h8200, 4'h8, 1'b0, 8'h00, 1'b1, "JZ reserved[9]");
        check_dec(16'h94FF, 4'h9, 1'b0, 8'hFF, 1'b1, "JC reserved[10]");

        // OUT/HALT with nonzero low 12 bits
        check_dec(16'hA001, 4'hA, 1'b0, 8'h01, 1'b1, "OUT operand!=0");
        check_dec(16'hA100, 4'hA, 1'b0, 8'h00, 1'b1, "OUT reserved!=0");
        check_dec(16'hA800, 4'hA, 1'b1, 8'h00, 1'b1, "OUT I=1");
        check_dec(16'hB001, 4'hB, 1'b0, 8'h01, 1'b1, "HALT operand!=0");
        check_dec(16'hB800, 4'hB, 1'b1, 8'h00, 1'b1, "HALT I=1");
        check_dec(16'hBFFF, 4'hB, 1'b1, 8'hFF, 1'b1, "HALT all-ones low");

        // Invalid opcodes C..F
        check_dec(16'hC000, 4'hC, 1'b0, 8'h00, 1'b1, "Opcode C");
        check_dec(16'hD010, 4'hD, 1'b0, 8'h10, 1'b1, "Opcode D");
        check_dec(16'hE800, 4'hE, 1'b1, 8'h00, 1'b1, "Opcode E");
        check_dec(16'hFFFF, 4'hF, 1'b1, 8'hFF, 1'b1, "Opcode F");

        // Suite 4: Exhaustive 65,536 sweep (disable VCD logging to keep file compact)
        $dumpoff;
        for (i = 0; i < 65536; i = i + 1) begin
            ir = i[15:0];
            #1;
            total_vectors = total_vectors + 1;
            case (ir[15:12])
                4'h0, 4'h1, 4'h2, 4'h3, 4'h4, 4'h5, 4'h6:
                    exp_ill = (ir[10:8] != 3'b000);
                4'h7, 4'h8, 4'h9:
                    exp_ill = (ir[11:8] != 4'b0000);
                4'hA, 4'hB:
                    exp_ill = (ir[11:0] != 12'h000);
                default:
                    exp_ill = 1'b1;
            endcase
            if (opcode !== ir[15:12] || indirect !== ir[11] ||
                operand !== ir[7:0] || illegal !== exp_ill) begin
                $display("FAIL [tb_decoder] exhaustive ir=0x%04h: got op=%h ind=%b opr=0x%02h ill=%b, exp ill=%b",
                    ir, opcode, indirect, operand, illegal, exp_ill);
                errors = errors + 1;
                if (errors >= 10) begin
                    $fatal(1, "FAIL [tb_decoder]: too many errors in exhaustive sweep");
                end
            end
        end

        if (errors == 0) begin
            $display("PASS [tb_decoder]: %0d vectors checked (directed + 65536 exhaustive)", total_vectors);
        end else begin
            $fatal(1, "FAIL [tb_decoder]: %0d errors across %0d vectors", errors, total_vectors);
        end
        $finish;
    end
endmodule
