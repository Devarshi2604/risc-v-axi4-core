// mem_stage.sv — Memory Access Stage
// Performs loads and stores against a simple byte-addressable memory model.
// This gets replaced by the real AXI4-Lite interface later.

module mem_stage (
    input  logic        clk,
    input  logic [6:0]  opcode,
    input  logic [2:0]  funct3,
    input  logic [31:0] alu_result,   // address for load/store (computed in EX)
    input  logic [31:0] rs2_data,     // data to store (for stores only)
    output logic [31:0] mem_read_data
);

    // Simple byte-addressable memory: 256 bytes. Replaced by AXI4-Lite later.
    logic [7:0] data_mem [0:255];

    logic [7:0] addr;
    assign addr = alu_result[7:0]; // only need 8 bits to index 256 bytes

    logic is_load, is_store;
    assign is_load  = (opcode == 7'b0000011);
    assign is_store = (opcode == 7'b0100011);

    // ---- Reads (combinational — loads need the value in the same cycle) ----
    always_comb begin
        mem_read_data = 32'd0;
        if (is_load) begin
            case (funct3)
                3'b000: mem_read_data = {{24{data_mem[addr][7]}}, data_mem[addr]};              // LB (sign-extend)
                3'b001: mem_read_data = {{16{data_mem[addr+1][7]}}, data_mem[addr+1], data_mem[addr]}; // LH (sign-extend)
                3'b010: mem_read_data = {data_mem[addr+3], data_mem[addr+2], data_mem[addr+1], data_mem[addr]}; // LW
                3'b100: mem_read_data = {24'b0, data_mem[addr]};                                 // LBU (zero-extend)
                3'b101: mem_read_data = {16'b0, data_mem[addr+1], data_mem[addr]};                // LHU (zero-extend)
                default: mem_read_data = 32'd0;
            endcase
        end
    end

    // ---- Writes (synchronous — stores happen on the clock edge) ----
    always_ff @(posedge clk) begin
        if (is_store) begin
            case (funct3)
                3'b000: data_mem[addr] <= rs2_data[7:0];                       // SB
                3'b001: begin                                                  // SH
                    data_mem[addr]   <= rs2_data[7:0];
                    data_mem[addr+1] <= rs2_data[15:8];
                end
                3'b010: begin                                                  // SW
                    data_mem[addr]   <= rs2_data[7:0];
                    data_mem[addr+1] <= rs2_data[15:8];
                    data_mem[addr+2] <= rs2_data[23:16];
                    data_mem[addr+3] <= rs2_data[31:24];
                end
            endcase
        end
    end

endmodule