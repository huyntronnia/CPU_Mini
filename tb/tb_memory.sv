`timescale 1ns/1ps
module tb_memory;
    logic clk = 1'b0;
    always #5 clk = ~clk; // 10 ns / chu ky

    logic ram_we = 1'b0;
    logic [7:0] ram_addr = 8'h00;
    logic [7:0] ram_wdata = 8'h00;
    wire  [7:0] ram_rdata;

    logic [7:0] rom_addr = 8'h00;
    wire [15:0] rom_data;

    logic rst_n = 1'b0;
    logic out_we = 1'b0;
    logic [7:0] out_wdata = 8'h00;
    wire [7:0] out_data;

    ram256x8 u_ram(
        .clk(clk), .we(ram_we), .addr(ram_addr),
        .wdata(ram_wdata), .rdata(ram_rdata)
    );
    rom256x16 u_rom(.addr(rom_addr), .data(rom_data));
    output_port u_out(
        .clk(clk), .rst_n(rst_n), .we(out_we),
        .wdata(out_wdata), .out_data(out_data)
    );

    task automatic expect8(input logic [7:0] got, expected,
                           input string message);
        if (got !== expected) begin
            $display("FAIL %s: got=%h expected=%h",message,got,expected);
            $fatal(1);
        end
    endtask

    initial begin
        $dumpfile("sim/memory.vcd");
        $dumpvars(0, tb_memory);

        // ROM: file HEX nap cac gia tri mau.
        #1;
        if (rom_data !== 16'h1234) $fatal(1, "ROM[0] wrong");
        rom_addr = 8'h01; #1;
        if (rom_data !== 16'hBEEF) $fatal(1, "ROM[1] wrong");
        rom_addr = 8'hFF; #1;
        if (rom_data !== 16'h0000) $fatal(1, "ROM[255] wrong");

        // Kiem tra reset output_port.
        @(posedge clk); #1;
        expect8(out_data, 8'h00, "output reset");
        rst_n = 1'b1;

        // Ghi RAM tai dia chi 2A.
        @(negedge clk);
        ram_addr = 8'h2A;
        ram_wdata = 8'hA5;
        ram_we = 1'b1;
        @(posedge clk); #1;
        ram_we = 1'b0;
        expect8(ram_rdata, 8'hA5, "RAM read after write at 2A");

        // Ghi RAM tai dia chi bien FF.
        @(negedge clk);
        ram_addr = 8'hFF;
        ram_wdata = 8'h3C;
        ram_we = 1'b1;
        @(posedge clk); #1;
        ram_we = 1'b0;
        expect8(ram_rdata, 8'h3C, "RAM read FF");
        ram_addr = 8'h2A; #1;
        expect8(ram_rdata, 8'hA5, "RAM 2A preserved");

        // Port chi doi gia tri khi we = 1.
        @(negedge clk);
        out_wdata = 8'h77;
        out_we = 1'b1;
        @(posedge clk); #1;
        out_we = 1'b0;
        expect8(out_data, 8'h77, "output write");

        @(negedge clk);
        out_wdata = 8'h22;
        @(posedge clk); #1;
        expect8(out_data, 8'h77, "output holds when we=0");

        $display("PASS: ROM, RAM 256x8, output_port");
        $finish;
    end
endmodule