`timescale 1ns/1ps

module tb_flags;

    logic clk = 0;
    logic rst_n;

    logic we_z, we_c;
    logic z_in, c_in;
    logic z, c;

    integer passed = 0;
    integer failed = 0;

    always #5 clk = ~clk;

    flags dut (
        .clk(clk),
        .rst_n(rst_n),
        .we_z(we_z),
        .we_c(we_c),
        .z_in(z_in),
        .c_in(c_in),
        .z(z),
        .c(c)
    );

    task automatic check(
        input logic expected_z,
        input logic expected_c
    );
        #1;

        if (z !== expected_z || c !== expected_c) begin
            failed++;
            $display("FAIL: Expected Z=%b C=%b",
                     expected_z, expected_c);
            $display("Actual Z=%b C=%b", z, c);
        end else begin
            passed++;
            $display("PASS: Z=%b C=%b", z, c);
        end
    endtask

    initial begin
        $dumpfile("sim/tb_flags.vcd");
        $dumpvars(0, tb_flags);

        // Reset
        rst_n = 0;
        we_z = 0;
        we_c = 0;
        z_in = 0;
        c_in = 0;

        @(posedge clk);
        check(0, 0);

        // Write both flags
        @(negedge clk);
        rst_n = 1;
        we_z = 1;
        we_c = 1;
        z_in = 1;
        c_in = 1;

        @(posedge clk);
        check(1, 1);

        // Update Z, hold Carry
        @(negedge clk);
        we_z = 1;
        we_c = 0;
        z_in = 0;
        c_in = 0;

        @(posedge clk);
        check(0, 1);

        // Update Carry, hold Z
        @(negedge clk);
        we_z = 0;
        we_c = 1;
        z_in = 1;
        c_in = 0;

        @(posedge clk);
        check(0, 0);

        // Set both flags
        @(negedge clk);
        we_z = 1;
        we_c = 1;
        z_in = 1;
        c_in = 1;

        @(posedge clk);
        check(1, 1);

        // Hold both flags
        @(negedge clk);
        we_z = 0;
        we_c = 0;
        z_in = 0;
        c_in = 0;

        @(posedge clk);
        check(1, 1);

        // Reset priority
        @(negedge clk);
        rst_n = 0;
        we_z = 1;
        we_c = 1;
        z_in = 1;
        c_in = 1;

        @(posedge clk);
        check(0, 0);

        $display("PASSED = %0d", passed);
        $display("FAILED = %0d", failed);

        if (failed != 0)
            $fatal(1, "FLAGS TEST FAILED");

        $display("ALL FLAGS TESTS PASSED");

        $finish;
    end

endmodule
