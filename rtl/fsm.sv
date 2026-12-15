
module fsm (
    input  logic       clk,
    input  logic       rst_n,
    input  logic [3:0] opcode,
    input  logic       indirect,
    input  logic       illegal,
    input  logic       z,
    input  logic       c,

    output logic [3:0] state,
    output logic       ir_we,
    output logic       ea_we,
    output logic       ea_sel,
    output logic       operand_we,
    output logic       ram_we,
    output logic       ram_addr_sel,
    output logic       acc_we,
    output logic       acc_sel,
    output logic [2:0] alu_op,
    output logic       flags_we_z,
    output logic       flags_we_c,
    output logic       pc_we,
    output logic       pc_sel,
    output logic       out_we,
    output logic       commit,
    output logic       halt_set,
    output logic       fault_set
);

    // State encoding
    localparam logic [3:0]
        FETCH  = 4'd0,
        DECODE = 4'd1,
        ADDR   = 4'd2,
        MEM    = 4'd3,
        EXEC   = 4'd4,
        STORE  = 4'd5,
        BRANCH = 4'd6,
        OUTPUT = 4'd7,
        HALTED = 4'd8;

    logic [3:0] state_next;

    // State register
    always_ff @(posedge clk) begin
        if (!rst_n)
            state <= FETCH;
        else
            state <= state_next;
    end

    // Next-state logic and control signals
    always_comb begin

        // Default values
        state_next   = state;
        ir_we        = 1'b0;
        ea_we        = 1'b0;
        ea_sel       = 1'b0;
        operand_we   = 1'b0;
        ram_we       = 1'b0;
        ram_addr_sel = 1'b0;
        acc_we       = 1'b0;
        acc_sel      = 1'b0;
        alu_op       = 3'b000;
        flags_we_z   = 1'b0;
        flags_we_c   = 1'b0;
        pc_we        = 1'b0;
        pc_sel       = 1'b0;
        out_we       = 1'b0;
        commit       = 1'b0;
        halt_set     = 1'b0;
        fault_set    = 1'b0;

        if (rst_n) begin
            case (state)

                FETCH: begin
                    ir_we      = 1'b1;
                    state_next = DECODE;
                end

                DECODE: begin
                    if (illegal) begin
                        commit     = 1'b1;
                        halt_set   = 1'b1;
                        fault_set  = 1'b1;
                        state_next = HALTED;
                    end
                    else begin
                        case (opcode)

                            4'h0, 4'h1, 4'h2, 4'h3,
                            4'h4, 4'h5, 4'h6:
                                state_next = ADDR;

                            4'h7, 4'h8, 4'h9:
                                state_next = BRANCH;

                            4'hA:
                                state_next = OUTPUT;

                            4'hB: begin
                                commit     = 1'b1;
                                halt_set   = 1'b1;
                                state_next = HALTED;
                            end

                            default: begin
                                commit     = 1'b1;
                                halt_set   = 1'b1;
                                fault_set  = 1'b1;
                                state_next = HALTED;
                            end

                        endcase
                    end
                end

                ADDR: begin
                    ea_we        = 1'b1;
                    ea_sel       = indirect;
                    ram_addr_sel = 1'b0;

                    if (opcode == 4'h1)
                        state_next = STORE;
                    else
                        state_next = MEM;
                end

                MEM: begin
                    ram_addr_sel = 1'b1;
                    operand_we   = 1'b1;
                    state_next   = EXEC;
                end

                EXEC: begin
                    acc_we       = 1'b1;
                    flags_we_z   = 1'b1;
                    pc_we        = 1'b1;
                    commit       = 1'b1;
                    state_next   = FETCH;

                    case (opcode)

                        4'h0: begin // LOAD
                            acc_sel = 1'b0;
                        end

                        4'h2: begin // ADD
                            acc_sel    = 1'b1;
                            alu_op     = 3'd0;
                            flags_we_c = 1'b1;
                        end

                        4'h3: begin // SUB
                            acc_sel    = 1'b1;
                            alu_op     = 3'd1;
                            flags_we_c = 1'b1;
                        end

                        4'h4: begin // AND
                            acc_sel = 1'b1;
                            alu_op  = 3'd2;
                        end

                        4'h5: begin // OR
                            acc_sel = 1'b1;
                            alu_op  = 3'd3;
                        end

                        4'h6: begin // XOR
                            acc_sel = 1'b1;
                            alu_op  = 3'd4;
                        end

                        default: begin
                            acc_we     = 1'b0;
                            flags_we_z = 1'b0;
                            pc_we      = 1'b0;
                            commit     = 1'b0;
                        end

                    endcase
                end

                STORE: begin
                    ram_we     = 1'b1;
                    pc_we      = 1'b1;
                    commit     = 1'b1;
                    state_next = FETCH;
                end

                BRANCH: begin
                    pc_we      = 1'b1;
                    commit     = 1'b1;
                    state_next = FETCH;

                    case (opcode)
                        4'h7: pc_sel = 1'b1; // JMP
                        4'h8: pc_sel = z;    // JZ
                        4'h9: pc_sel = c;    // JC
                        default: pc_sel = 1'b0;
                    endcase
                end

                OUTPUT: begin
                    out_we     = 1'b1;
                    pc_we      = 1'b1;
                    commit     = 1'b1;
                    state_next = FETCH;
                end

                HALTED: begin
                    state_next = HALTED;
                end

                default: begin
                    state_next = HALTED;
                end

            endcase
        end
    end

endmodule

