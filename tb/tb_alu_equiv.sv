`timescale 1ns/1ps
// make alu-equiv generates alu_pa2 in build/ to avoid duplicate module names.
module tb_alu_equiv;
    logic [7:0] a, b;
    logic [2:0] op;
    wire [9:0] x, y;
    alu pa1(.a(a), .b(b), .alu_op(op), .result(x[7:0]), .z(x[8]), .c(x[9]));
    alu_pa2 pa2(.a(a), .b(b), .alu_op(op), .result(y[7:0]), .z(y[8]), .c(y[9]));

    initial begin
        for (integer i = 0; i < 524288; i++) begin
            {op, a, b} = i[18:0];
            #1;
            if (x !== y || ^x === 1'bx)
                $fatal(1, "Mismatch op=%d a=%h b=%h pa1=%h pa2=%h", op, a, b, x, y);
        end
        $display("PASS: ALU PA1 vs PA2, 524288 vectors including flags");
        $finish;
    end
endmodule
