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
        instr_mem[0] = 32'h00500093; // ADDI x1, x0, 5
        instr_mem[1] = 32'h00500113; // ADDI x2, x0, 5
        instr_mem[2] = 32'h00208663; // BEQ  x1, x2, +12   (taken -> jumps to index 5)
        instr_mem[3] = 32'h06300193; // ADDI x3, x0, 99    (must be skipped)
        instr_mem[4] = 32'h06300213; // ADDI x4, x0, 99    (must be skipped)
        instr_mem[5] = 32'h00700293; // ADDI x5, x0, 7
        instr_mem[6] = 32'h0080036f; // JAL  x6, +8        (jumps to index 8, x6 = link)
        instr_mem[7] = 32'h06300393; // ADDI x7, x0, 99    (must be skipped)
        instr_mem[8] = 32'h00900413; // ADDI x8, x0, 9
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