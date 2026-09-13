// id_ex_reg_tb.sv — Directed testbench for ID/EX pipeline register
module id_ex_reg_tb;

    logic clk = 0, rst, flush;
    logic [31:0] pc_in, rs1_data_in, rs2_data_in, imm_in;
    logic [6:0] opcode_in, funct7_in;
    logic [2:0] funct3_in;
    logic [4:0] rs1_addr_in, rs2_addr_in, rd_addr_in;

    logic [31:0] pc_out, rs1_data_out, rs2_data_out, imm_out;
    logic [6:0] opcode_out, funct7_out;
    logic [2:0] funct3_out;
    logic [4:0] rs1_addr_out, rs2_addr_out, rd_addr_out;

    id_ex_reg dut (
        .clk(clk), .rst(rst), .flush(flush),
        .pc_in(pc_in), .rs1_data_in(rs1_data_in), .rs2_data_in(rs2_data_in), .imm_in(imm_in),
        .opcode_in(opcode_in), .funct3_in(funct3_in), .funct7_in(funct7_in),
        .rs1_addr_in(rs1_addr_in), .rs2_addr_in(rs2_addr_in), .rd_addr_in(rd_addr_in),
        .pc_out(pc_out), .rs1_data_out(rs1_data_out), .rs2_data_out(rs2_data_out), .imm_out(imm_out),
        .opcode_out(opcode_out), .funct3_out(funct3_out), .funct7_out(funct7_out),
        .rs1_addr_out(rs1_addr_out), .rs2_addr_out(rs2_addr_out), .rd_addr_out(rd_addr_out)
    );

    always #5 clk = ~clk;

    initial begin
        rst = 1; flush = 0;
        pc_in=0; rs1_data_in=0; rs2_data_in=0; imm_in=0;
        opcode_in=0; funct3_in=0; funct7_in=0;
        rs1_addr_in=0; rs2_addr_in=0; rd_addr_in=0;
        #12; rst = 0;

        // Test 1: normal pass-through, e.g. ADD x3, x1, x2 with real operand values
        pc_in = 32'd8; rs1_data_in = 32'd10; rs2_data_in = 32'd3; imm_in = 32'd0;
        opcode_in = 7'b0110011; funct3_in = 3'b000; funct7_in = 7'b0000000;
        rs1_addr_in = 5'd1; rs2_addr_in = 5'd2; rd_addr_in = 5'd3;
        @(posedge clk); #1;
        $display("Test1 (normal): expected opcode=0110011 rd=3 rs1_data=10 got opcode=%b rd=%0d rs1_data=%0d",
                   opcode_out, rd_addr_out, rs1_data_out);

        // Test 2: flush - must become a harmless bubble regardless of inputs
        flush = 1;
        @(posedge clk); #1;
        $display("Test2 (flush): expected opcode=0010011 rd=0 got opcode=%b rd=%0d", opcode_out, rd_addr_out);

        $finish;
    end

endmodule
