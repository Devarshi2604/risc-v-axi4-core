// wb_stage.sv — Writeback Stage
module wb_stage (
    input  logic [6:0]  opcode,
    input  logic [31:0] alu_result,
    input  logic [31:0] mem_read_data,
    output logic [31:0] wb_data
);
    assign wb_data = (opcode == 7'b0000011) ? mem_read_data : alu_result; // LOAD uses memory value, everything else uses ALU result
endmodule