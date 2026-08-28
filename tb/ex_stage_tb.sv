// ex_stage_tb.sv — Directed testbench for EX stage
module ex_stage_tb;

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;
    logic [31:0] rs1_data, rs2_data, imm;
    logic [31:0] alu_result;
    logic branch_taken;

    ex_stage dut (
        .opcode(opcode), .funct3(funct3), .funct7(funct7),
        .rs1_data(rs1_data), .rs2_data(rs2_data), .imm(imm),
        .alu_result(alu_result), .branch_taken(branch_taken)
    );

    initial begin
        // Test 1: ADDI -> rs1=10, imm=5, expect alu_result=15
        opcode=7'b0010011; funct3=3'b000; funct7=7'b0000000;
        rs1_data=32'd10; imm=32'd5; rs2_data=32'd0;
        #10;
        $display("ADDI test: expected=15 got=%0d", alu_result);

        // Test 2: SUB -> rs1=10, rs2=3, expect alu_result=7
        opcode=7'b0110011; funct3=3'b000; funct7=7'b0100000;
        rs1_data=32'd10; rs2_data=32'd3;
        #10;
        $display("SUB test: expected=7 got=%0d", alu_result);

        // Test 3: MUL -> rs1=6, rs2=7, expect alu_result=42
        opcode=7'b0110011; funct3=3'b000; funct7=7'b0000001;
        rs1_data=32'd6; rs2_data=32'd7;
        #10;
        $display("MUL test: expected=42 got=%0d", alu_result);

        // Test 4: BEQ, equal values -> expect branch_taken=1
        opcode=7'b1100011; funct3=3'b000; funct7=7'b0000000;
        rs1_data=32'd9; rs2_data=32'd9;
        #10;
        $display("BEQ (equal) test: expected branch_taken=1 got=%0d", branch_taken);

        // Test 5: BEQ, different values -> expect branch_taken=0
        rs1_data=32'd9; rs2_data=32'd8;
        #10;
        $display("BEQ (not equal) test: expected branch_taken=0 got=%0d", branch_taken);

        // Test 6: BLT, signed comparison with a negative number
        // rs1 = -5 (as 32-bit two's complement), rs2 = 3 -> -5 < 3 is true
        opcode=7'b1100011; funct3=3'b100;
        rs1_data=32'hFFFFFFFB; rs2_data=32'd3; // 0xFFFFFFFB = -5
        #10;
        $display("BLT (signed) test: expected branch_taken=1 got=%0d", branch_taken);

        $finish;
    end

endmodule