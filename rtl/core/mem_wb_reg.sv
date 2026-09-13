// mem_wb_reg.sv — MEM/WB Pipeline Register
// Simplest register in the pipeline. Carries MEM's outputs to WB.

module mem_wb_reg (
    input  logic        clk,
    input  logic        rst,

    input  logic [31:0] mem_read_data_in,
    input  logic [31:0] alu_result_in,
    input  logic [6:0]  opcode_in,
    input  logic [4:0]  rd_addr_in,

    output logic [31:0] mem_read_data_out,
    output logic [31:0] alu_result_out,
    output logic [6:0]  opcode_out,
    output logic [4:0]  rd_addr_out
);

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            mem_read_data_out <= 32'b0;
            alu_result_out    <= 32'b0;
            opcode_out        <= 7'b0010011; // NOP's opcode
            rd_addr_out       <= 5'b0;
        end
        else begin
            mem_read_data_out <= mem_read_data_in;
            alu_result_out    <= alu_result_in;
            opcode_out        <= opcode_in;
            rd_addr_out       <= rd_addr_in;
        end
    end

endmodule