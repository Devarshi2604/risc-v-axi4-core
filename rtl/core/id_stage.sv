// id_stage.sv — Instruction Decode Stage
// Extracts fields from the fetched instruction, generates the immediate value,
// and reads the register file.

module id_stage (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] instr,        // instruction coming from IF stage
    input  logic [4:0]  wb_rd,        // (for later) register being written by WB stage
    input  logic [31:0] wb_data,      // (for later) value being written by WB stage
    input  logic         wb_we,       // (for later) write-enable from WB stage

    output logic [6:0]  opcode,
    output logic [2:0]  funct3,
    output logic [6:0]  funct7,
    output logic [4:0]  rs1_addr,
    output logic [4:0]  rs2_addr,
    output logic [4:0]  rd_addr,
    output logic [31:0] rs1_data,
    output logic [31:0] rs2_data,
    output logic [31:0] imm,

    input  logic [4:0]  dbg_addr,     // debug: register to read for the FPGA display
    output logic [31:0] dbg_data
);

    // ---- Register File ----
    // 32 registers, 32 bits wide. x0 is hardwired to zero (never actually written).
    logic [31:0] regfile [1:31];

    // Reads are combinational (happen instantly, no clock needed) — this is normal
    // for register files, since ID needs the values in the SAME cycle it decodes.
    // FIX: write-through bypass. If WB is writing the register ID is reading in this
    // same cycle, pass the new value straight through (otherwise ID latches the stale
    // value - the "distance-3" hazard that forwarding alone does not cover).
    assign rs1_data = (rs1_addr == 5'd0) ? 32'd0 :
                      (wb_we && wb_rd == rs1_addr) ? wb_data : regfile[rs1_addr];
    assign rs2_data = (rs2_addr == 5'd0) ? 32'd0 :
                      (wb_we && wb_rd == rs2_addr) ? wb_data : regfile[rs2_addr];

    // Debug read port (board demo: shows any register on the 7-segment display)
    assign dbg_data = (dbg_addr == 5'd0) ? 32'd0 : regfile[dbg_addr];

    // Writes happen on the clock edge (this will be driven by WB stage later).
    always_ff @(posedge clk) begin
        if (wb_we && wb_rd != 5'd0)
            regfile[wb_rd] <= wb_data;
    end

    // ---- Field Extraction ----
    // These positions come directly from the instruction format diagrams in your spec.
    assign opcode   = instr[6:0];
    assign rd_addr  = instr[11:7];
    assign funct3   = instr[14:12];
    assign rs1_addr = instr[19:15];
    assign rs2_addr = instr[24:20];
    assign funct7   = instr[31:25];

    // ---- Immediate Generation ----
    // Different instruction formats build their immediate differently.
    // We generate all possible versions, then pick the right one based on opcode.
    logic [31:0] imm_i, imm_s, imm_b, imm_u, imm_j;

    assign imm_i = {{20{instr[31]}}, instr[31:20]};                          // I-type: sign-extend bits [31:20]
    assign imm_s = {{20{instr[31]}}, instr[31:25], instr[11:7]};             // S-type: scattered across two fields
    assign imm_b = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0}; // B-type: scattered + always even (LSB=0)
    assign imm_u = {instr[31:12], 12'b0};                                    // U-type: just the top 20 bits, shifted
    assign imm_j = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0}; // J-type: heavily scattered

    // Pick the correct immediate based on opcode (values from your spec).
    always_comb begin
        case (opcode)
            7'b0010011, 7'b0000011, 7'b1100111: imm = imm_i; // OP-IMM, LOAD, JALR
            7'b0100011:                         imm = imm_s; // STORE
            7'b1100011:                         imm = imm_b; // BRANCH
            7'b0110111, 7'b0010111:             imm = imm_u; // LUI, AUIPC
            7'b1101111:                         imm = imm_j; // JAL
            default:                            imm = 32'd0; // R-type has no immediate
        endcase
    end

endmodule