`timescale 1ns/1ps
module rom256x16 #(
    parameter INIT_FILE = "data/program.hex"
) (
    input  logic [7:0]  addr,
    output logic [15:0] instr
);
    logic [15:0] mem [0:255];

    initial begin
        $readmemh(INIT_FILE, mem);
    end

    assign instr = mem[addr];
endmodule
