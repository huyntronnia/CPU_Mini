`timescale 1ns/1ps

module tb_pc;

    logic clk = 0;
    logic rst_n;
    logic we;
    logic sel;

    logic [7:0] target;
    logic [7:0] q;

    integer passed = 0;
    integer failed = 0;

    always #5 clk = ~clk;

    pc dut (
        .clk(clk),
        .rst_n(rst_n),
        .we(we),
        .sel(sel),
        .target(target),
        .pc_q(q)
    );

    task automatic check(
        input logic [7:0] expected
    );
        #1;

        if (q !== expected) begin
            failed++;
            $display("FAIL: Expected PC=%h Actual=%h",
                     expected, q);
        end else begin
            passed++;
            $display("PASS: PC=%h", q);
        end
    endtask

    initial begin
        $dumpfile("sim/tb_pc.vcd");
        $dumpvars(0, tb_pc);

        // Reset
        rst_n = 0;
        we = 0;
        sel = 0;
        target = 8'h00;

        @(posedge clk);
        check(8'h00);

        // Increment
        @(negedge clk);
        rst_n = 1;
        we = 1;
        sel = 0;

        @(posedge clk);
        check(8'h01);

        // Increment again
        @(posedge clk);
        check(8'h02);

        // Hold
        @(negedge clk);
        we = 0;

        @(posedge clk);
        check(8'h02);

        // Jump
        @(negedge clk);
        we = 1;
        sel = 1;
        target = 8'h80;

        @(posedge clk);
        check(8'h80);

        // Jump to maximum address
        @(negedge clk);
        target = 8'hFF;

        @(posedge clk);
        check(8'hFF);

        // Wrap FF to 00
        @(negedge clk);
        sel = 0;

        @(posedge clk);
        check(8'h00);

        // Disabled jump
        @(negedge clk);
        we = 0;
        sel = 1;
        target = 8'h55;

        @(posedge clk);
        check(8'h00);

        // Jump before reset
        @(negedge clk);
        we = 1;
        sel = 1;
        target = 8'hAA;

        @(posedge clk);
        check(8'hAA);

        // Reset priority
        @(negedge clk);
        rst_n = 0;
        we = 1;
        sel = 1;
        target = 8'hFF;

        @(posedge clk);
        check(8'h00);

        $display("PASSED = %0d", passed);
        $display("FAILED = %0d", failed);

        if (failed != 0)
            $fatal(1, "PC TEST FAILED");

        $display("ALL PC TESTS PASSED");

        $finish;
    end

endmodule
