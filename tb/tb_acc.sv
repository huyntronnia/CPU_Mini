`timescale 1ns/1ps

module tb_acc;

    logic clk = 0;
    logic rst_n;
    logic we;
    logic [7:0] d;
    logic [7:0] q;

    integer passed = 0;
    integer failed = 0;

    always #5 clk = ~clk;

    acc dut (
        .clk(clk),
        .rst_n(rst_n),
        .we(we),
        .d(d),
        .q(q)
    );

    task automatic check(
        input logic [7:0] expected
    );
        #1;

        if (q !== expected) begin
            failed++;
            $display("FAIL: Expected=%h Actual=%h",
                     expected, q);
        end else begin
            passed++;
            $display("PASS: ACC=%h", q);
        end
    endtask

    initial begin
        $dumpfile("sim/tb_acc.vcd");
        $dumpvars(0, tb_acc);

        // Reset
        rst_n = 0;
        we = 0;
        d = 8'hFF;

        @(posedge clk);
        check(8'h00);

        // Write
        @(negedge clk);
        rst_n = 1;
        we = 1;
        d = 8'h55;

        @(posedge clk);
        check(8'h55);

        // Hold
        @(negedge clk);
        we = 0;
        d = 8'hAA;

        @(posedge clk);
        check(8'h55);

        // Maximum value
        @(negedge clk);
        we = 1;
        d = 8'hFF;

        @(posedge clk);
        check(8'hFF);

        // Minimum value
        @(negedge clk);
        d = 8'h00;

        @(posedge clk);
        check(8'h00);

        // Write non-zero value
        @(negedge clk);
        d = 8'h80;

        @(posedge clk);
        check(8'h80);

        // Reset priority over write
        @(negedge clk);
        rst_n = 0;
        we = 1;
        d = 8'hFF;

        @(posedge clk);
        check(8'h00);

        $display("PASSED = %0d", passed);
        $display("FAILED = %0d", failed);

        if (failed != 0)
            $fatal(1, "ACC TEST FAILED");

        $display("ALL ACC TESTS PASSED");

        $finish;
    end

endmodule
