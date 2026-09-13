// ex_mem_reg.sv — EX/MEM Pipeline Register
// Plain pass-through: carries EX's outputs to MEM. No stall/flush logic needed yet.

module ex_mem_reg (
    input  logic        clk,
    input  logic        rst,

    input  logic [31:0] alu_result_in,
    input  logic [31:0] rs2_data_in,      // needed by MEM for stores
    input  logic [6:0]  opcode_in,
    input  logic [2:0]  funct3_in,
    input  logic [4:0]  rd_addr_in,

    output logic [31:0] alu_result_out,
    output logic [31:0] rs2_data_out,
    output logic [6:0]  opcode_out,
    output logic [2:0]  funct3_out,
    output logic [4:0]  rd_addr_out
);

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            alu_result_out <= 32'b0;
            rs2_data_out   <= 32'b0;
            opcode_out     <= 7'b0010011; // NOP's opcode
            funct3_out     <= 3'b0;
            rd_addr_out    <= 5'b0;
        end
        else begin
            alu_result_out <= alu_result_in;
            rs2_data_out   <= rs2_data_in;
            opcode_out     <= opcode_in;
            funct3_out     <= funct3_in;
            rd_addr_out    <= rd_addr_in;
        end
    end

endmodule