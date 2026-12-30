
`timescale 1ns/1ps

module tb_alu;

    logic [7:0] a;
    logic [7:0] b;
    logic [2:0] alu_op;

    logic [7:0] result;
    logic z;
    logic c;

    integer passed = 0;
    integer failed = 0;

    alu dut (
        .a(a),
        .b(b),
        .alu_op(alu_op),
        .result(result),
        .z(z),
        .c(c)
    );

    task automatic check(
        input logic [7:0] test_a,
        input logic [7:0] test_b,
        input logic [2:0] test_op,
        input logic [7:0] expected_result,
        input logic expected_z,
        input logic expected_c
    );

        a = test_a;
        b = test_b;
        alu_op = test_op;

        #10;

        if (result !== expected_result ||
            z !== expected_z ||
            c !== expected_c) begin

            failed++;

            $display(
                "FAIL: A=%h B=%h OP=%d",
                a, b, alu_op
            );

            $display(
                "Expected R=%h Z=%b C=%b",
                expected_result,
                expected_z,
                expected_c
            );

            $display(
                "Actual   R=%h Z=%b C=%b",
                result, z, c
            );

        end else begin

            passed++;

            $display(
                "PASS: A=%h B=%h OP=%d R=%h Z=%b C=%b",
                a, b, alu_op, result, z, c
            );

        end

    endtask

    initial begin

        $dumpfile("sim/tb_alu.vcd");
        $dumpvars(0, tb_alu);

        // ADD
        check(8'hFF, 8'h01, 3'd0, 8'h00, 1, 1);
        check(8'h7F, 8'h01, 3'd0, 8'h80, 0, 0);
        check(8'h05, 8'h03, 3'd0, 8'h08, 0, 0);
        check(8'h00, 8'h00, 3'd0, 8'h00, 1, 0);

        // SUB
        check(8'h00, 8'h01, 3'd1, 8'hFF, 0, 0);
        check(8'h05, 8'h03, 3'd1, 8'h02, 0, 1);
        check(8'h03, 8'h03, 3'd1, 8'h00, 1, 1);
        check(8'hFF, 8'h00, 3'd1, 8'hFF, 0, 1);

        // AND
        check(8'hF0, 8'h0F, 3'd2, 8'h00, 1, 0);
        check(8'hAA, 8'hFF, 3'd2, 8'hAA, 0, 0);
        check(8'hFF, 8'hFF, 3'd2, 8'hFF, 0, 0);

        // OR
        check(8'hF0, 8'h0F, 3'd3, 8'hFF, 0, 0);
        check(8'h00, 8'h00, 3'd3, 8'h00, 1, 0);
        check(8'hAA, 8'h55, 3'd3, 8'hFF, 0, 0);

        // XOR
        check(8'hAA, 8'h55, 3'd4, 8'hFF, 0, 0);
        check(8'hAA, 8'hAA, 3'd4, 8'h00, 1, 0);
        check(8'hFF, 8'h00, 3'd4, 8'hFF, 0, 0);

        // Invalid ALU operations
        check(8'hFF, 8'hFF, 3'd5, 8'h00, 1, 0);
        check(8'hFF, 8'hFF, 3'd6, 8'h00, 1, 0);
        check(8'hFF, 8'hFF, 3'd7, 8'h00, 1, 0);

        $display("---------------------------");
        $display("PASSED = %0d", passed);
        $display("FAILED = %0d", failed);
        $display("---------------------------");

        if (failed != 0)
            $fatal(1, "ALU TEST FAILED");

        $display("ALL ALU TESTS PASSED");

        $finish;

    end

endmodule

