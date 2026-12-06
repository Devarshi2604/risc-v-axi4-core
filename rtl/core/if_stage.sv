module if_stage (
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,
    input  logic        pc_redirect,
    input  logic [31:0] pc_target,
    output logic [31:0] pc_out,
    output logic [31:0] instr_out
);
    logic [31:0] pc;
    logic [31:0] instr_mem [0:63];
    integer i;

    initial begin
        for (i = 0; i < 64; i = i + 1)
            instr_mem[i] = 32'h00000013; // fill with NOPs
        // ---- Demo program (board demo + poster). Expected final values:
        // x1=5 x2=7 x3=0x0C x4=0x54 x5=0x4F x6=0x4F x7=0x9E x8=0x78 (5! = 120) x9=0 x10=1
        instr_mem[0] = 32'h00500093; //   0: addi x1, x0, 5
        instr_mem[1] = 32'h00700113; //   4: addi x2, x0, 7
        instr_mem[2] = 32'h002081b3; //   8: add  x3, x1, x2
        instr_mem[3] = 32'h02218233; //  12: mul  x4, x3, x2
        instr_mem[4] = 32'h401202b3; //  16: sub  x5, x4, x1
        instr_mem[5] = 32'h00502023; //  20: sw   x5, 0(x0)
        instr_mem[6] = 32'h00002303; //  24: lw   x6, 0(x0)
        instr_mem[7] = 32'h006303b3; //  28: add  x7, x6, x6
        instr_mem[8] = 32'h00100413; //  32: addi x8, x0, 1
        instr_mem[9] = 32'h00500493; //  36: addi x9, x0, 5
        instr_mem[10] = 32'h02940433; //  40: mul  x8, x8, x9
        instr_mem[11] = 32'hfff48493; //  44: addi x9, x9, -1
        instr_mem[12] = 32'hfe049ce3; //  48: bne  x9, x0, loop
        instr_mem[13] = 32'h00100513; //  52: addi x10, x0, 1
        instr_mem[14] = 32'h0000006f; //  56: jal  x0, halt
        // (Previous branch/jump test program is now part of tools/core_tests.py)
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            pc <= 32'b0;
        else if (pc_redirect)
            pc <= pc_target;      // branch/jump taken: go to target
        else if (stall)
            pc <= pc;             // load-use hazard: hold
        else
            pc <= pc + 32'd4;
    end

    assign pc_out    = pc;
    assign instr_out = instr_mem[pc[7:2]];
endmodule