`timescale 1ns/1ps
module tb_fsm;
    logic       clk = 1'b0;
    logic       rst_n = 1'b0;
    logic [3:0] opcode = 4'h0;
    logic       indirect = 1'b0;
    logic       illegal = 1'b0;
    logic       z = 1'b0;
    logic       c = 1'b0;

    logic [3:0] state;
    logic       ir_we;
    logic       ea_we;
    logic       ea_sel;
    logic       operand_we;
    logic       ram_we;
    logic       ram_addr_sel;
    logic       acc_we;
    logic       acc_sel;
    logic [2:0] alu_op;
    logic       flags_we_z;
    logic       flags_we_c;
    logic       pc_we;
    logic       pc_sel;
    logic       out_we;
    logic       commit;
    logic       halt_set;
    logic       fault_set;

    localparam logic [3:0]
        S_FETCH  = 4'd0,
        S_DECODE = 4'd1,
        S_ADDR   = 4'd2,
        S_MEM    = 4'd3,
        S_EXEC   = 4'd4,
        S_STORE  = 4'd5,
        S_BRANCH = 4'd6,
        S_OUTPUT = 4'd7,
        S_HALTED = 4'd8;

    int errors = 0;
    int checks = 0;

    always #5 clk = ~clk;

    fsm dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .opcode       (opcode),
        .indirect     (indirect),
        .illegal      (illegal),
        .z            (z),
        .c            (c),
        .state        (state),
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

    task automatic check_ctrl(
        input string       label,
        input logic [3:0]  exp_state,
        input logic        exp_ir_we,
        input logic        exp_ea_we,
        input logic        exp_ea_sel,
        input logic        exp_operand_we,
        input logic        exp_ram_we,
        input logic        exp_ram_addr_sel,
        input logic        exp_acc_we,
        input logic        exp_acc_sel,
        input logic [2:0]  exp_alu_op,
        input logic        exp_flags_we_z,
        input logic        exp_flags_we_c,
        input logic        exp_pc_we,
        input logic        exp_pc_sel,
        input logic        exp_out_we,
        input logic        exp_commit,
        input logic        exp_halt_set,
        input logic        exp_fault_set
    );
        #1;
        checks = checks + 1;
        if (state !== exp_state ||
            ir_we !== exp_ir_we ||
            ea_we !== exp_ea_we ||
            ea_sel !== exp_ea_sel ||
            operand_we !== exp_operand_we ||
            ram_we !== exp_ram_we ||
            ram_addr_sel !== exp_ram_addr_sel ||
            acc_we !== exp_acc_we ||
            acc_sel !== exp_acc_sel ||
            alu_op !== exp_alu_op ||
            flags_we_z !== exp_flags_we_z ||
            flags_we_c !== exp_flags_we_c ||
            pc_we !== exp_pc_we ||
            pc_sel !== exp_pc_sel ||
            out_we !== exp_out_we ||
            commit !== exp_commit ||
            halt_set !== exp_halt_set ||
            fault_set !== exp_fault_set) begin
            $display("FAIL [tb_fsm] %s: state=%0d(exp %0d) ir=%b ea=%b/%b op=%b ram=%b/%b acc=%b/%b alu=%0d flg=%b/%b pc=%b/%b out=%b cmt=%b hlt=%b flt=%b",
                label, state, exp_state,
                ir_we, ea_we, ea_sel, operand_we, ram_we, ram_addr_sel,
                acc_we, acc_sel, alu_op, flags_we_z, flags_we_c,
                pc_we, pc_sel, out_we, commit, halt_set, fault_set);
            errors = errors + 1;
        end
    endtask

    task automatic step_clk();
        @(posedge clk);
        #1;
    endtask

    task automatic apply_reset();
        rst_n    = 1'b0;
        opcode   = 4'h0;
        indirect = 1'b0;
        illegal  = 1'b0;
        z        = 1'b0;
        c        = 1'b0;
        @(posedge clk);
        check_ctrl("reset active", S_FETCH, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        rst_n = 1'b1;
    endtask

    // Watchdog timeout
    initial begin
        #250000;
        $fatal(1, "FAIL [tb_fsm]: TIMEOUT");
    end

    initial begin
        logic [3:0] mem_alu_ops [0:5];
        logic [3:0] br_ops      [0:2];
        int cyc_cnt;
        int cmt_cnt;

        mem_alu_ops[0] = 4'h0; // LOAD
        mem_alu_ops[1] = 4'h2; // ADD
        mem_alu_ops[2] = 4'h3; // SUB
        mem_alu_ops[3] = 4'h4; // AND
        mem_alu_ops[4] = 4'h5; // OR
        mem_alu_ops[5] = 4'h6; // XOR

        br_ops[0] = 4'h7; // JMP
        br_ops[1] = 4'h8; // JZ
        br_ops[2] = 4'h9; // JC

        $dumpfile("sim/fsm.vcd");
        $dumpvars(0, tb_fsm);

        // Suite 1: Reset check
        apply_reset();
        check_ctrl("post-reset FETCH", S_FETCH, 1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // Suite 2: 5-cycle Memory/ALU ops (LOAD, ADD, SUB, AND, OR, XOR), direct & indirect
        for (int ind = 0; ind <= 1; ind = ind + 1) begin
            for (int k = 0; k < 6; k = k + 1) begin
                logic [3:0] op;
                logic exp_acc_sel;
                logic [2:0] exp_alu;
                logic exp_fc;
                op = mem_alu_ops[k];
                exp_acc_sel = (op != 4'h0);
                exp_alu = (op == 4'h2) ? 3'd0 :
                          (op == 4'h3) ? 3'd1 :
                          (op == 4'h4) ? 3'd2 :
                          (op == 4'h5) ? 3'd3 :
                          (op == 4'h6) ? 3'd4 : 3'd0;
                exp_fc = (op == 4'h2 || op == 4'h3);

                apply_reset();
                opcode   = op;
                indirect = ind[0];
                illegal  = 1'b0;

                check_ctrl($sformatf("MEMALU op=%h ind=%0d FETCH", op, ind),  S_FETCH,  1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
                step_clk();
                check_ctrl($sformatf("MEMALU op=%h ind=%0d DECODE", op, ind), S_DECODE, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
                step_clk();
                check_ctrl($sformatf("MEMALU op=%h ind=%0d ADDR", op, ind),   S_ADDR,   0,1,ind[0],0,0,0,0,0,0,0,0,0,0,0,0,0,0);
                step_clk();
                check_ctrl($sformatf("MEMALU op=%h ind=%0d MEM", op, ind),    S_MEM,    0,0,0,1,0,1,0,0,0,0,0,0,0,0,0,0,0);
                step_clk();
                check_ctrl($sformatf("MEMALU op=%h ind=%0d EXEC", op, ind),   S_EXEC,   0,0,0,0,0,0,1,exp_acc_sel,exp_alu,1,exp_fc,1,0,0,1,0,0);
                step_clk();
                check_ctrl($sformatf("MEMALU op=%h ind=%0d ->FETCH", op, ind),S_FETCH,  1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
            end
        end

        // Suite 3: 4-cycle STORE (direct & indirect)
        for (int ind = 0; ind <= 1; ind = ind + 1) begin
            apply_reset();
            opcode   = 4'h1;
            indirect = ind[0];
            illegal  = 1'b0;

            check_ctrl($sformatf("STORE ind=%0d FETCH", ind),  S_FETCH,  1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
            step_clk();
            check_ctrl($sformatf("STORE ind=%0d DECODE", ind), S_DECODE, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
            step_clk();
            check_ctrl($sformatf("STORE ind=%0d ADDR", ind),   S_ADDR,   0,1,ind[0],0,0,0,0,0,0,0,0,0,0,0,0,0,0);
            step_clk();
            check_ctrl($sformatf("STORE ind=%0d STORE", ind),  S_STORE,  0,0,0,0,1,0,0,0,0,0,0,1,0,0,1,0,0);
            step_clk();
            check_ctrl($sformatf("STORE ind=%0d ->FETCH", ind),S_FETCH,  1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        end

        // Suite 4: 3-cycle Branch ops (JMP, JZ, JC) across all (z, c)
        for (int zv = 0; zv <= 1; zv = zv + 1) begin
            for (int cv = 0; cv <= 1; cv = cv + 1) begin
                for (int k = 0; k < 3; k = k + 1) begin
                    logic [3:0] op;
                    logic exp_pcsel;
                    op = br_ops[k];
                    exp_pcsel = (op == 4'h7) ? 1'b1 : (op == 4'h8) ? zv[0] : cv[0];

                    apply_reset();
                    opcode   = op;
                    indirect = 1'b0;
                    illegal  = 1'b0;
                    z        = zv[0];
                    c        = cv[0];

                    check_ctrl("BR FETCH",  S_FETCH,  1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
                    step_clk();
                    check_ctrl("BR DECODE", S_DECODE, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
                    step_clk();
                    check_ctrl($sformatf("BR op=%h z=%0d c=%0d", op, zv, cv), S_BRANCH, 0,0,0,0,0,0,0,0,0,0,0,1,exp_pcsel,0,1,0,0);
                    step_clk();
                    check_ctrl("BR ->FETCH", S_FETCH, 1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
                end
            end
        end

        // Suite 5: 3-cycle OUT
        apply_reset();
        opcode = 4'hA;
        check_ctrl("OUT FETCH",  S_FETCH,  1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        step_clk();
        check_ctrl("OUT DECODE", S_DECODE, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        step_clk();
        check_ctrl("OUT OUTPUT", S_OUTPUT, 0,0,0,0,0,0,0,0,0,0,0,1,0,1,1,0,0);
        step_clk();
        check_ctrl("OUT ->FETCH",S_FETCH,  1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // Suite 6: 2-cycle HALT and sticky HALTED
        apply_reset();
        opcode = 4'hB;
        check_ctrl("HALT FETCH",   S_FETCH,  1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        step_clk();
        check_ctrl("HALT DECODE",  S_DECODE, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,1,0);
        step_clk();
        check_ctrl("HALTED cyc 1", S_HALTED, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        step_clk();
        opcode = 4'h2; // input changes must not wake HALTED
        check_ctrl("HALTED cyc 2", S_HALTED, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // Suite 7: 2-cycle Illegal instructions (illegal=1 across 0..F, and C..F with illegal=0)
        for (int op_i = 0; op_i < 16; op_i = op_i + 1) begin
            apply_reset();
            opcode  = op_i[3:0];
            illegal = 1'b1;
            step_clk();
            check_ctrl($sformatf("ILL op=%h DECODE", op_i), S_DECODE, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,1,1);
            step_clk();
            check_ctrl($sformatf("ILL op=%h HALTED", op_i), S_HALTED, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        end
        for (int op_i = 12; op_i < 16; op_i = op_i + 1) begin
            apply_reset();
            opcode  = op_i[3:0];
            illegal = 1'b0;
            step_clk();
            check_ctrl($sformatf("OP_CF=%h DECODE", op_i), S_DECODE, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,1,1);
            step_clk();
            check_ctrl($sformatf("OP_CF=%h HALTED", op_i), S_HALTED, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        end

        // Suite 8: Reset mid-instruction hazard (STORE, ADDR, MEM, EXEC, BRANCH, OUTPUT)
        // 8a: Reset during STORE (critical: ram_we must drop immediately to 0)
        apply_reset();
        opcode = 4'h1;
        step_clk(); // DECODE
        step_clk(); // ADDR
        step_clk(); // STORE
        check_ctrl("Pre-reset STORE", S_STORE, 0,0,0,0,1,0,0,0,0,0,0,1,0,0,1,0,0);
        rst_n = 1'b0;
        check_ctrl("rst_n=0 in STORE", S_STORE, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        step_clk();
        rst_n = 1'b1;
        check_ctrl("Post-reset STORE->FETCH", S_FETCH, 1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // 8b: Reset during ADDR
        apply_reset();
        opcode = 4'h0;
        step_clk(); // DECODE
        step_clk(); // ADDR
        rst_n = 1'b0;
        check_ctrl("rst_n=0 in ADDR", S_ADDR, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        step_clk();
        rst_n = 1'b1;
        check_ctrl("Post-reset ADDR->FETCH", S_FETCH, 1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // 8c: Reset during MEM
        apply_reset();
        opcode = 4'h2;
        step_clk(); // DECODE
        step_clk(); // ADDR
        step_clk(); // MEM
        rst_n = 1'b0;
        check_ctrl("rst_n=0 in MEM", S_MEM, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        step_clk();
        rst_n = 1'b1;
        check_ctrl("Post-reset MEM->FETCH", S_FETCH, 1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // 8d: Reset during EXEC
        apply_reset();
        opcode = 4'h3;
        step_clk(); // DECODE
        step_clk(); // ADDR
        step_clk(); // MEM
        step_clk(); // EXEC
        rst_n = 1'b0;
        check_ctrl("rst_n=0 in EXEC", S_EXEC, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        step_clk();
        rst_n = 1'b1;
        check_ctrl("Post-reset EXEC->FETCH", S_FETCH, 1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // 8e: Reset during BRANCH
        apply_reset();
        opcode = 4'h7;
        step_clk(); // DECODE
        step_clk(); // BRANCH
        rst_n = 1'b0;
        check_ctrl("rst_n=0 in BRANCH", S_BRANCH, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        step_clk();
        rst_n = 1'b1;
        check_ctrl("Post-reset BRANCH->FETCH", S_FETCH, 1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // 8f: Reset during OUTPUT
        apply_reset();
        opcode = 4'hA;
        step_clk(); // DECODE
        step_clk(); // OUTPUT
        rst_n = 1'b0;
        check_ctrl("rst_n=0 in OUTPUT", S_OUTPUT, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        step_clk();
        rst_n = 1'b1;
        check_ctrl("Post-reset OUTPUT->FETCH", S_FETCH, 1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // Suite 9: Continuous multi-instruction stream without intermediate reset
        // Stream: LOAD(5) -> ADD(5) -> STORE(4) -> OUT(3) -> JZ[z=0](3) -> JZ[z=1](3) -> HALT(2) = 25 cycles, 7 commits
        apply_reset();
        cyc_cnt = 0;
        cmt_cnt = 0;

        // Instruction 1: LOAD (indirect=0)
        opcode = 4'h0; indirect = 1'b0; z = 1'b0; c = 1'b0;
        while (state != S_HALTED) begin
            #1;
            cyc_cnt = cyc_cnt + 1;
            if (commit) cmt_cnt = cmt_cnt + 1;
            @(posedge clk);
            #1;
            if (state == S_FETCH) begin
                case (cmt_cnt)
                    1: begin opcode = 4'h2; indirect = 1'b1; end // ADD indirect
                    2: begin opcode = 4'h1; indirect = 1'b0; end // STORE direct
                    3: begin opcode = 4'hA; indirect = 1'b0; end // OUT
                    4: begin opcode = 4'h8; z = 1'b0; end        // JZ not taken
                    5: begin opcode = 4'h8; z = 1'b1; end        // JZ taken
                    6: begin opcode = 4'hB; end                  // HALT
                    default: ;
                endcase
            end
        end

        if (cyc_cnt !== 25 || cmt_cnt !== 7) begin
            $display("FAIL [tb_fsm] continuous stream: cyc=%0d(exp 25) cmt=%0d(exp 7)", cyc_cnt, cmt_cnt);
            errors = errors + 1;
        end

        if (errors == 0) begin
            $display("PASS [tb_fsm]: %0d checks passed (9 states, 18 ctrl signals, reset hazards, 25-cycle stream)", checks);
        end else begin
            $fatal(1, "FAIL [tb_fsm]: %0d errors across %0d checks", errors, checks);
        end
        $finish;
    end
endmodule
