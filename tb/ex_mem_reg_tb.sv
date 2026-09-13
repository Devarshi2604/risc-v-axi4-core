// ex_mem_reg_tb.sv — Directed testbench for EX/MEM pipeline register
module ex_mem_reg_tb;

    logic clk = 0, rst;
    logic [31:0] alu_result_in, rs2_data_in;
    logic [6:0] opcode_in;
    logic [2:0] funct3_in;
    logic [4:0] rd_addr_in;

    logic [31:0] alu_result_out, rs2_data_out;
    logic [6:0] opcode_out;
    logic [2:0] funct3_out;
    logic [4:0] rd_addr_out;

    ex_mem_reg dut (
        .clk(clk), .rst(rst),
        .alu_result_in(alu_result_in), .rs2_data_in(rs2_data_in),
        .opcode_in(opcode_in), .funct3_in(funct3_in), .rd_addr_in(rd_addr_in),
        .alu_result_out(alu_result_out), .rs2_data_out(rs2_data_out),
        .opcode_out(opcode_out), .funct3_out(funct3_out), .rd_addr_out(rd_addr_out)
    );

    always #5 clk = ~clk;

    initial begin
        rst = 1;
        alu_result_in=0; rs2_data_in=0; opcode_in=0; funct3_in=0; rd_addr_in=0;
        #12; rst = 0;

        // Test: SW-like case - alu_result is the store address, rs2_data is the value to store
        alu_result_in = 32'd100; rs2_data_in = 32'hCAFEF00D;
        opcode_in = 7'b0100011; funct3_in = 3'b010; rd_addr_in = 5'd0; // stores don't write rd
        @(posedge clk); #1;
        $display("Test1 (normal): expected alu=100 rs2=cafef00d opcode=0100011 got alu=%0d rs2=%08h opcode=%b",
                   alu_result_out, rs2_data_out, opcode_out);

        $finish;
    end

endmodule