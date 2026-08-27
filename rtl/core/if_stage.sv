// if_stage.sv — Instruction Fetch Stage
// Reads the current instruction from memory and advances the Program Counter (PC).

module if_stage (
    input  logic        clk,
    input  logic        rst,          // active-high reset
    output logic [31:0] pc_out,       // current PC value (this cycle's instruction address)
    output logic [31:0] instr_out     // instruction fetched at pc_out
);

    logic [31:0] pc;

    // Simple instruction memory model: 64 words (256 bytes) of program space.
    // Later, this gets replaced by the real AXI4-Lite memory interface.
    logic [31:0] instr_mem [0:63];

    // Load a test program into memory at simulation start.
    initial begin
        instr_mem[0] = 32'h00000013; // ADDI x0, x0, 0  (NOP, from your spec)
        instr_mem[1] = 32'h00100093; // ADDI x1, x0, 1
        instr_mem[2] = 32'h00200113; // ADDI x2, x0, 2
        // rest of memory defaults to 0
    end

    // PC update logic: on reset, PC goes to 0. Otherwise, PC increases by 4 each cycle.
    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            pc <= 32'b0;
        else
            pc <= pc + 32'd4;
    end

    assign pc_out    = pc;
    assign instr_out = instr_mem[pc[7:2]]; // pc/4 gives the word index into instr_mem

endmodule