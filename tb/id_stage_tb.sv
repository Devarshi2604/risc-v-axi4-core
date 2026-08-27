// id_stage_tb.sv — Directed testbench for ID stage
module id_stage_tb;

    logic clk = 0;
    logic rst;
    logic [31:0] instr;
    logic [4:0] wb_rd;
    logic [31:0] wb_data;
    logic wb_we;

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;
    logic [4:0] rs1_addr, rs2_addr, rd_addr;
    logic [31:0] rs1_data, rs2_data, imm;

    id_stage dut (
        .clk(clk), .rst(rst), .instr(instr),
        .wb_rd(wb_rd), .wb_data(wb_data), .wb_we(wb_we),
        .opcode(opcode), .funct3(funct3), .funct7(funct7),
        .rs1_addr(rs1_addr), .rs2_addr(rs2_addr), .rd_addr(rd_addr),
        .rs1_data(rs1_data), .rs2_data(rs2_data), .imm(imm)
    );

    always #5 clk = ~clk;

    initial begin
        rst = 1; wb_we = 0; wb_rd = 0; wb_data = 0;
        #12; rst = 0;

        // Test 1: ADDI x1, x0, 5  -> should decode imm = 5, rs1=0, rd=1
        instr = 32'h00500093;
        #10;
        $display("ADDI test: opcode=%b funct3=%b rd=%0d rs1=%0d imm=%0d", opcode, funct3, rd_addr, rs1_addr, imm);

        // Manually write x1 = 5 (simulating what WB will do later)
        @(negedge clk);
        wb_we = 1; wb_rd = 5'd1; wb_data = 32'd5;
        @(negedge clk);
        wb_we = 0;

        // Test 2: ADD x3, x1, x2 -> should read rs1_data = 5 (what we just wrote)
        instr = 32'h002081B3;
        #10;
        $display("ADD test: opcode=%b funct3=%b funct7=%b rd=%0d rs1_data=%0d rs2_addr=%0d",
                   opcode, funct3, funct7, rd_addr, rs1_data, rs2_addr);

        $finish;
    end

endmodule