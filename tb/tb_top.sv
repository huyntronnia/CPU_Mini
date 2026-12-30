`timescale 1ns/1ps

module tb_top;

    logic clk = 0;
    logic rst_n = 0;
    logic fault_rst_n = 0;

    logic halted, fault;
    logic out_valid;
    logic [7:0] out_data;

    logic trace_valid;
    logic [7:0] trace_pc, trace_next_pc;
    logic [15:0] trace_ir;
    logic [7:0] trace_acc;
    logic trace_z, trace_c;
    logic trace_mem_we;
    logic [7:0] trace_mem_addr, trace_mem_data;

    logic fault_halted, fault_flag;
    logic fault_trace_valid;
    logic [7:0] fault_trace_pc;
    logic [15:0] fault_trace_ir;

    always #5 clk = ~clk;

    // CPU normal execution
    cpu8_top #(
        .PROG_FILE("data/verification/program.hex"),
        .DATA_FILE("data/verification/data.hex")
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .halted(halted),
        .fault(fault),
        .out_valid(out_valid),
        .out_data(out_data),
        .trace_valid(trace_valid),
        .trace_pc(trace_pc),
        .trace_ir(trace_ir),
        .trace_next_pc(trace_next_pc),
        .trace_acc(trace_acc),
        .trace_z(trace_z),
        .trace_c(trace_c),
        .trace_mem_we(trace_mem_we),
        .trace_mem_addr(trace_mem_addr),
        .trace_mem_data(trace_mem_data)
    );

    // CPU illegal instruction
    cpu8_top #(
        .PROG_FILE("data/verification/fault.hex"),
        .DATA_FILE("data/verification/data.hex")
    ) fault_dut (
        .clk(clk),
        .rst_n(fault_rst_n),
        .halted(fault_halted),
        .fault(fault_flag),
        .trace_valid(fault_trace_valid),
        .trace_pc(fault_trace_pc),
        .trace_ir(fault_trace_ir),
.out_valid(),
.out_data(),
.trace_next_pc(),
.trace_acc(),
.trace_z(),
.trace_c(),
.trace_mem_we(),
.trace_mem_addr(),
.trace_mem_data()
    );

    task automatic tick;
        @(posedge clk);
        #1;
    endtask

    task automatic must(
        input logic condition,
        input string message
    );
        if (condition !== 1'b1)
            $fatal(1, "FAIL: %s", message);
    endtask

    task automatic expect_commit(
        input integer cycles,
        input logic [7:0] pc,
        input logic [15:0] ir,
        input logic [7:0] next_pc,
        input logic [7:0] acc,
        input logic z,
        input logic c,
        input logic store,
        input logic output_en,
        input logic halt
    );

        for (integer i = 1; i <= cycles; i++) begin
            tick();

            must(trace_valid === (i == cycles),
                 "Incorrect commit timing");

            if (i < cycles) begin
                must(!out_valid, "Unexpected OUT");
                must(!trace_mem_we, "Unexpected STORE");
            end
        end

        must(trace_pc === pc, "Incorrect trace PC");
        must(trace_ir === ir, "Incorrect instruction");
        must(trace_next_pc === next_pc, "Incorrect next PC");
        must(trace_acc === acc, "Incorrect ACC");
        must(trace_z === z, "Incorrect Z");
        must(trace_c === c, "Incorrect C");
        must(trace_mem_we === store, "Incorrect STORE");
        must(out_valid === output_en, "Incorrect OUT valid");
        must(halted === halt, "Incorrect HALT");
        must(!fault, "Unexpected fault");

        if (store) begin
            must(trace_mem_addr === 8'h11,
                 "Incorrect STORE address");
            must(trace_mem_data === 8'hAA,
                 "Incorrect STORE data");
        end

        if (output_en)
            must(out_data === acc, "Incorrect OUT data");

        $display("PASS: PC=%h IR=%h NEXT=%h ACC=%h",
                 pc, ir, next_pc, acc);

    endtask

    initial begin

        $dumpfile("sim/tb_top.vcd");
        $dumpvars(0, tb_top);

        tick();

        // Reset during STORE
        @(negedge clk);
        rst_n = 1;

        while (dut.fsm_state !== 4'd5)
            tick();

        must(dut.u_ram.mem[8'h11] === 8'h35,
             "RAM changed before STORE");

        @(negedge clk);
        rst_n = 0;

        tick();

        must(dut.u_ram.mem[8'h11] === 8'h35,
             "Reset failed to suppress STORE");

        must(!trace_valid && !out_valid &&
             !halted && !fault,
             "Reset failed");

        $display("PASS: Reset during STORE");

        // Restart CPU
        @(negedge clk);
        rst_n = 1;

        // cycles, PC, IR, Next PC, ACC, Z, C,
        // STORE, OUT, HALT

        expect_commit(3, 8'h00, 16'h9008,
                      8'h01, 8'h00, 0, 0, 0, 0, 0);

        expect_commit(5, 8'h01, 16'h0010,
                      8'h02, 8'hAA, 0, 0, 0, 0, 0);

        expect_commit(4, 8'h02, 16'h1011,
                      8'h03, 8'hAA, 0, 0, 1, 0, 0);

        expect_commit(5, 8'h03, 16'h0011,
                      8'h04, 8'hAA, 0, 0, 0, 0, 0);

        expect_commit(5, 8'h04, 16'h2012,
                      8'h05, 8'h00, 1, 1, 0, 0, 0);

        expect_commit(3, 8'h05, 16'h8007,
                      8'h07, 8'h00, 1, 1, 0, 0, 0);

        expect_commit(3, 8'h07, 16'h70FF,
                      8'hFF, 8'h00, 1, 1, 0, 0, 0);

        expect_commit(3, 8'hFF, 16'hA000,
                      8'h00, 8'h00, 1, 1, 0, 1, 0);

        expect_commit(3, 8'h00, 16'h9008,
                      8'h08, 8'h00, 1, 1, 0, 0, 0);

        expect_commit(3, 8'h08, 16'hA000,
                      8'h09, 8'h00, 1, 1, 0, 1, 0);

        expect_commit(2, 8'h09, 16'hB000,
                      8'h09, 8'h00, 1, 1, 0, 0, 1);

        // HALT must remain active
        repeat (5) begin
            tick();
            must(halted && !fault &&
                 !trace_valid && !out_valid &&
                 !trace_mem_we,
                 "CPU active after HALT");
        end

        $display("PASS: HALT hold");

        // Illegal instruction
        @(negedge clk);
        fault_rst_n = 1;

        tick();
        must(!fault_trace_valid,
             "Early illegal commit");

        tick();

        must(fault_halted && fault_flag &&
             fault_trace_valid,
             "Illegal instruction did not halt");

        must(fault_trace_pc === 8'h00 &&
             fault_trace_ir === 16'hC000,
             "Incorrect fault trace");

        repeat (5) begin
            tick();
            must(fault_halted && fault_flag &&
                 !fault_trace_valid,
                 "Fault not sticky");
        end

        $display("PASS: Illegal instruction");

        // Reset clears status
        @(negedge clk);
        fault_rst_n = 0;

        tick();

        must(!fault_halted && !fault_flag &&
             !fault_trace_valid,
             "Fault reset failed");

        $display("ALL TOP TESTS PASSED");

        $finish;
    end

    // Simulation timeout
    initial begin
        #10000;
        $fatal(1, "SIMULATION TIMEOUT");
    end

endmodule
