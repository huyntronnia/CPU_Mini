`timescale 1ns/1ps
/* verilator lint_off DECLFILENAME */
module cpu8_top #(
    parameter PROG_FILE = "data/program.hex",
    parameter DATA_FILE = "data/data.hex"
) (
    input  logic        clk,
    input  logic        rst_n,
    output logic        out_valid,
    output logic [7:0]  out_data,
    output logic        halted,
    output logic        fault,
    output logic        trace_valid,
    output logic [7:0]  trace_pc,
    output logic [15:0] trace_ir,
    output logic [7:0]  trace_next_pc,
    output logic [7:0]  trace_acc,
    output logic        trace_z,
    output logic        trace_c,
    output logic        trace_mem_we,
    output logic [7:0]  trace_mem_addr,
    output logic [7:0]  trace_mem_data
);
    // Internal architectural and pipeline registers owned by top
    logic [15:0] ir_reg;
    logic [7:0]  instr_pc_reg;
    logic [7:0]  ea_reg;
    logic [7:0]  operand_reg;

    // Memory / IO wires
    logic [15:0] rom_instr;
    logic [7:0]  ram_raddr;
    logic [7:0]  ram_rdata;
    logic        ram_we_actual;

    // Decoder wires
    logic [3:0]  dec_opcode;
    logic        dec_indirect;
    logic [7:0]  dec_operand;
    logic        dec_illegal;

    // FSM control wires
    logic [3:0]  fsm_state;
    logic        ir_we;
    logic        ea_we;
    logic        ea_sel;
    logic        operand_we;
    logic        ram_we;
    logic        ram_addr_sel;
    logic        acc_we;
    logic        acc_sel;
    logic [2:0]  alu_op;
    logic        flags_we_z;
    logic        flags_we_c;
    logic        pc_we;
    logic        pc_sel;
    logic        out_we;
    logic        commit;
    logic        halt_set;
    logic        fault_set;

    // Datapath wires
    logic [7:0]  alu_result;
    logic        alu_z;
    logic        alu_c;
    logic [7:0]  acc_d;
    logic [7:0]  acc_q;
    logic        flags_z_in;
    logic        flag_z;
    logic        flag_c;
    logic [7:0]  pc_plus1;
    logic [7:0]  pc_next_val;
    logic [7:0]  pc_q;
    logic [7:0]  ea_in;

    // Post-commit architectural preview for registered trace
    logic [7:0]  arch_next_pc;
    logic [7:0]  arch_next_acc;
    logic        arch_next_z;
    logic        arch_next_c;
    logic        store_commit;

    // Combinational datapath/control routing
    assign ea_in         = ea_sel ? ram_rdata : dec_operand;
    assign ram_raddr     = ram_addr_sel ? ea_reg : dec_operand;
    assign ram_we_actual = ram_we & rst_n;

    assign acc_d         = acc_sel ? alu_result : operand_reg;
    assign flags_z_in    = acc_sel ? alu_z : (operand_reg == 8'h00);

    assign pc_plus1      = pc_q + 8'd1;
    assign pc_next_val   = pc_sel ? dec_operand : pc_plus1;

    assign arch_next_pc  = pc_we      ? pc_next_val : pc_q;
    assign arch_next_acc = acc_we     ? acc_d       : acc_q;
    assign arch_next_z   = flags_we_z ? flags_z_in  : flag_z;
    assign arch_next_c   = flags_we_c ? alu_c       : flag_c;
    assign store_commit  = (fsm_state == 4'd5) && commit && ram_we;

    // Memory & Output Port (TV3)
    rom256x16 #(
        .INIT_FILE (PROG_FILE)
    ) u_rom (
        .addr  (pc_q),
        .instr (rom_instr)
    );

    ram256x8 #(
        .INIT_FILE (DATA_FILE)
    ) u_ram (
        .clk   (clk),
        .we    (ram_we_actual),
        .raddr (ram_raddr),
        .waddr (ea_reg),
        .wdata (acc_q),
        .rdata (ram_rdata)
    );

    output_port u_output_port (
        .clk       (clk),
        .rst_n     (rst_n),
        .we        (out_we),
        .wdata     (acc_q),
        .out_data  (out_data),
        .out_valid (out_valid)
    );

    // Control (TV2)
    decoder u_decoder (
        .ir       (ir_reg),
        .opcode   (dec_opcode),
        .indirect (dec_indirect),
        .operand  (dec_operand),
        .illegal  (dec_illegal)
    );

    fsm u_fsm (
        .clk          (clk),
        .rst_n        (rst_n),
        .opcode       (dec_opcode),
        .indirect     (dec_indirect),
        .illegal      (dec_illegal),
        .z            (flag_z),
        .c            (flag_c),
        .state        (fsm_state),
        .ir_we        (ir_we),
        .ea_we        (ea_we),
        .ea_sel       (ea_sel),
        .operand_we   (operand_we),
        .ram_we       (ram_we),
        .ram_addr_sel (ram_addr_sel),
        .acc_we       (acc_we),
        .acc_sel      (acc_sel),
        .alu_op       (alu_op),
        .flags_we_z   (flags_we_z),
        .flags_we_c   (flags_we_c),
        .pc_we        (pc_we),
        .pc_sel       (pc_sel),
        .out_we       (out_we),
        .commit       (commit),
        .halt_set     (halt_set),
        .fault_set    (fault_set)
    );

    // Datapath (TV1)
    alu u_alu (
        .a      (acc_q),
        .b      (operand_reg),
        .alu_op (alu_op),
        .result (alu_result),
        .z      (alu_z),
        .c      (alu_c)
    );

    acc u_acc (
        .clk   (clk),
        .rst_n (rst_n),
        .we    (acc_we),
        .d     (acc_d),
        .q     (acc_q)
    );

    flags u_flags (
        .clk   (clk),
        .rst_n (rst_n),
        .we_z  (flags_we_z),
        .we_c  (flags_we_c),
        .z_in  (flags_z_in),
        .c_in  (alu_c),
        .z     (flag_z),
        .c     (flag_c)
    );

    pc u_pc (
        .clk     (clk),
        .rst_n   (rst_n),
        .we      (pc_we),
        .sel     (pc_sel),
        .target  (dec_operand),
        .pc_q    (pc_q)
    );

    // Top-owned internal registers, sticky status, and trace registers
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            ir_reg         <= 16'h0000;
            instr_pc_reg   <= 8'h00;
            ea_reg         <= 8'h00;
            operand_reg    <= 8'h00;
            halted         <= 1'b0;
            fault          <= 1'b0;
            trace_valid    <= 1'b0;
            trace_pc       <= 8'h00;
            trace_ir       <= 16'h0000;
            trace_next_pc  <= 8'h00;
            trace_acc      <= 8'h00;
            trace_z        <= 1'b0;
            trace_c        <= 1'b0;
            trace_mem_we   <= 1'b0;
            trace_mem_addr <= 8'h00;
            trace_mem_data <= 8'h00;
        end else begin
            if (ir_we) begin
                ir_reg       <= rom_instr;
                instr_pc_reg <= pc_q;
            end
            if (ea_we) begin
                ea_reg <= ea_in;
            end
            if (operand_we) begin
                operand_reg <= ram_rdata;
            end
            if (halt_set) begin
                halted <= 1'b1;
            end
            if (fault_set) begin
                fault <= 1'b1;
            end

            if (commit) begin
                trace_valid    <= 1'b1;
                trace_pc       <= instr_pc_reg;
                trace_ir       <= ir_reg;
                trace_next_pc  <= arch_next_pc;
                trace_acc      <= arch_next_acc;
                trace_z        <= arch_next_z;
                trace_c        <= arch_next_c;
                trace_mem_we   <= store_commit;
                trace_mem_addr <= store_commit ? ea_reg : 8'h00;
                trace_mem_data <= store_commit ? acc_q  : 8'h00;
            end else begin
                trace_valid    <= 1'b0;
                trace_mem_we   <= 1'b0;
                trace_mem_addr <= 8'h00;
                trace_mem_data <= 8'h00;
            end
        end
    end
endmodule
/* verilator lint_on DECLFILENAME */
