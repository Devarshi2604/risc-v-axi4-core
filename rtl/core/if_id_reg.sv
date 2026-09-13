// if_id_reg.sv — IF/ID Pipeline Register
// Latches IF's outputs so ID reads them one cycle later, in sync with the pipeline.

module if_id_reg (
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,     // 1 = hold current values (load-use hazard)
    input  logic        flush,     // 1 = clear to NOP (branch misprediction, later use)
    input  logic [31:0] pc_in,
    input  logic [31:0] instr_in,
    output logic [31:0] pc_out,
    output logic [31:0] instr_out
);

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            pc_out    <= 32'b0;
            instr_out <= 32'h00000013; // NOP
        end
        else if (flush) begin
            pc_out    <= pc_out;       // PC doesn't matter for a bubble
            instr_out <= 32'h00000013; // insert NOP
        end
        else if (stall) begin
            pc_out    <= pc_out;       // hold - do not advance
            instr_out <= instr_out;
        end
        else begin
            pc_out    <= pc_in;
            instr_out <= instr_in;
        end
    end

endmodule