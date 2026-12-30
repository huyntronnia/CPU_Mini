`timescale 1ns/1ps
module tb_memory;
    logic clk = 1'b0;
    always #5 clk = ~clk;

    logic       ram_we    = 1'b0;
    logic [7:0] ram_raddr = 8'h00;
    logic [7:0] ram_waddr = 8'h00;
    logic [7:0] ram_wdata = 8'h00;
    logic [7:0] ram_rdata;

    logic [7:0]  rom_addr = 8'h00;
    logic [15:0] rom_instr;

    logic       rst_n     = 1'b0;
    logic       out_we    = 1'b0;
    logic [7:0] out_wdata = 8'h00;
    logic [7:0] out_data;
    logic       out_valid;

    ram256x8 u_ram (
        .clk   (clk),
        .we    (ram_we),
        .raddr (ram_raddr),
        .waddr (ram_waddr),
        .wdata (ram_wdata),
        .rdata (ram_rdata)
    );

    rom256x16 u_rom (
        .addr  (rom_addr),
        .instr (rom_instr)
    );

    output_port u_out (
        .clk       (clk),
        .rst_n     (rst_n),
        .we        (out_we),
        .wdata     (out_wdata),
        .out_data  (out_data),
        .out_valid (out_valid)
    );

    task automatic expect8(input logic [7:0] got, expected, input string msg);
        if (got !== expected) begin
            $display("FAIL [tb_memory] %s: got=0x%02h expected=0x%02h", msg, got, expected);
            $fatal(1);
        end
    endtask

    task automatic expect16(input logic [15:0] got, expected, input string msg);
        if (got !== expected) begin
            $display("FAIL [tb_memory] %s: got=0x%04h expected=0x%04h", msg, got, expected);
            $fatal(1);
        end
    endtask

    task automatic expect1(input logic got, expected, input string msg);
        if (got !== expected) begin
            $display("FAIL [tb_memory] %s: got=%b expected=%b", msg, got, expected);
            $fatal(1);
        end
    endtask

    initial begin
        $dumpfile("sim/memory.vcd");
        $dumpvars(0, tb_memory);

        // 1. ROM initialization from data/program.hex
        #1;
        expect16(rom_instr, 16'h0000, "ROM[0x00]");
        rom_addr = 8'h01; #1; expect16(rom_instr, 16'h2001, "ROM[0x01]");
        rom_addr = 8'h03; #1; expect16(rom_instr, 16'hA000, "ROM[0x03]");
        rom_addr = 8'h04; #1; expect16(rom_instr, 16'hB000, "ROM[0x04]");
        rom_addr = 8'hFF; #1; expect16(rom_instr, 16'hB000, "ROM[0xFF]");

        // 2. RAM initialization from data/data.hex
        ram_raddr = 8'h00; #1; expect8(ram_rdata, 8'h07, "RAM init [0x00]");
        ram_raddr = 8'h01; #1; expect8(ram_rdata, 8'h09, "RAM init [0x01]");
        ram_raddr = 8'hFF; #1; expect8(ram_rdata, 8'h00, "RAM init [0xFF]");

        // 3. output_port reset priority even when we=1
        @(negedge clk);
        rst_n     = 1'b0;
        out_we    = 1'b1;
        out_wdata = 8'h5A;
        @(posedge clk); #1;
        expect8(out_data, 8'h00, "output_port reset out_data");
        expect1(out_valid, 1'b0, "output_port reset out_valid");

        @(negedge clk);
        rst_n  = 1'b1;
        out_we = 1'b0;

        // 4. RAM write ignored when we=0
        @(negedge clk);
        ram_we    = 1'b0;
        ram_waddr = 8'h00;
        ram_wdata = 8'hEE;
        ram_raddr = 8'h00;
        @(posedge clk); #1;
        expect8(ram_rdata, 8'h07, "RAM write ignored when we=0");

        // 5. RAM 1R1W independent raddr/waddr
        @(negedge clk);
        ram_we    = 1'b1;
        ram_waddr = 8'h2A;
        ram_wdata = 8'hA5;
        ram_raddr = 8'h01;
        #1;
        expect8(ram_rdata, 8'h09, "RAM 1R1W raddr!=waddr before clock");
        @(posedge clk); #1;
        ram_we = 1'b0;
        expect8(ram_rdata, 8'h09, "RAM 1R1W raddr!=waddr after clock");
        ram_raddr = 8'h2A; #1;
        expect8(ram_rdata, 8'hA5, "RAM read written 0x2A");

        // Write boundary 0xFF and read-old / read-new at same address
        @(negedge clk);
        ram_we    = 1'b1;
        ram_waddr = 8'hFF;
        ram_raddr = 8'hFF;
        ram_wdata = 8'h3C;
        #1;
        expect8(ram_rdata, 8'h00, "RAM same-addr old value before clock");
        @(posedge clk); #1;
        ram_we = 1'b0;
        expect8(ram_rdata, 8'h3C, "RAM same-addr new value after clock");
        ram_raddr = 8'h2A; #1;
        expect8(ram_rdata, 8'hA5, "RAM 0x2A preserved");

        // 6. output_port 1-cycle out_valid pulse and hold on we=0
        @(negedge clk);
        out_we    = 1'b1;
        out_wdata = 8'h77;
        @(posedge clk); #1;
        expect8(out_data, 8'h77, "output_port write 0x77");
        expect1(out_valid, 1'b1, "output_port out_valid high 1 cycle");

        @(negedge clk);
        out_we    = 1'b0;
        out_wdata = 8'h22;
        @(posedge clk); #1;
        expect8(out_data, 8'h77, "output_port hold when we=0");
        expect1(out_valid, 1'b0, "output_port out_valid returns 0");

        $display("PASS [tb_memory]: ROM, RAM 1R1W, output_port verified");
        $finish;
    end
endmodule
