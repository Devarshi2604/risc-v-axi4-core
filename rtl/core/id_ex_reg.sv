// id_ex_reg.sv — ID/EX Pipeline Register
// Widest register in the pipeline - carries everything EX, MEM, and WB need downstream.

module id_ex_reg (
    input  logic        clk,
    input  logic        rst,
    input  logic        flush,      // 1 = insert bubble (load-use stall)

    input  logic [31:0] pc_in,
    input  logic [31:0] rs1_data_in, rs2_data_in, imm_in,
    input  logic [6:0]  opcode_in,
    input  logic [2:0]  funct3_in,
    input  logic [6:0]  funct7_in,
    input  logic [4:0]  rs1_addr_in, rs2_addr_in, rd_addr_in,

    output logic [31:0] pc_out,
    output logic [31:0] rs1_data_out, rs2_data_out, imm_out,
    output logic [6:0]  opcode_out,
    output logic [2:0]  funct3_out,
    output logic [6:0]  funct7_out,
    output logic [4:0]  rs1_addr_out, rs2_addr_out, rd_addr_out
);

    // FIX: async reset and the synchronous flush are now separate branches.
    // "if (rst || flush)" inside an async-reset block simulates fine but cannot be
    // built correctly by synthesis (flush would become an asynchronous clear).
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            pc_out <= 32'b0; rs1_data_out <= 32'b0; rs2_data_out <= 32'b0; imm_out <= 32'b0;
            opcode_out <= 7'b0010011;   // NOP's opcode (OP-IMM)
            funct3_out <= 3'b0; funct7_out <= 7'b0;
            rs1_addr_out <= 5'b0; rs2_addr_out <= 5'b0; rd_addr_out <= 5'b0;
        end
        else if (flush) begin           // bubble: becomes ADDI x0, x0, 0
            pc_out <= 32'b0; rs1_data_out <= 32'b0; rs2_data_out <= 32'b0; imm_out <= 32'b0;
            opcode_out <= 7'b0010011;
            funct3_out <= 3'b0; funct7_out <= 7'b0;
            rs1_addr_out <= 5'b0; rs2_addr_out <= 5'b0; rd_addr_out <= 5'b0;   // rd=x0 -> harmless
        end
        else begin
            pc_out        <= pc_in;
            rs1_data_out  <= rs1_data_in;
            rs2_data_out  <= rs2_data_in;
            imm_out       <= imm_in;
            opcode_out    <= opcode_in;
            funct3_out    <= funct3_in;
            funct7_out    <= funct7_in;
            rs1_addr_out  <= rs1_addr_in;
            rs2_addr_out  <= rs2_addr_in;
            rd_addr_out   <= rd_addr_in;
        end
    end

endmodule