// mem_stage_tb.sv — Directed testbench for MEM stage
module mem_stage_tb;

    logic clk = 0;
    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [31:0] alu_result;
    logic [31:0] rs2_data;
    logic [31:0] mem_read_data;

    mem_stage dut (
        .clk(clk), .opcode(opcode), .funct3(funct3),
        .alu_result(alu_result), .rs2_data(rs2_data),
        .mem_read_data(mem_read_data)
    );

    always #5 clk = ~clk;

    initial begin
        // Test 1: SW 0xDEADBEEF to address 0, then LW it back
        opcode = 7'b0100011; funct3 = 3'b010; alu_result = 32'd0; rs2_data = 32'hDEADBEEF;
        @(negedge clk); // let the store's posedge happen first

        opcode = 7'b0000011; funct3 = 3'b010; // LW
        #1;
        $display("SW/LW test: expected=deadbeef got=%08h", mem_read_data);

        // Test 2: SB a negative byte (0x80 = -128), then compare LB (signed) vs LBU (unsigned)
        opcode = 7'b0100011; funct3 = 3'b000; alu_result = 32'd4; rs2_data = 32'hFFFFFF80;
        @(negedge clk);

        opcode = 7'b0000011; funct3 = 3'b000; // LB
        #1;
        $display("LB (signed) test:   expected=ffffff80 got=%08h", mem_read_data);

        opcode = 7'b0000011; funct3 = 3'b100; // LBU
        #1;
        $display("LBU (unsigned) test: expected=00000080 got=%08h", mem_read_data);

        $finish;
    end

endmodule