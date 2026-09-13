// mem_wb_reg_tb.sv — Directed testbench for MEM/WB pipeline register
module mem_wb_reg_tb;

    logic clk = 0, rst;
    logic [31:0] mem_read_data_in, alu_result_in;
    logic [6:0] opcode_in;
    logic [4:0] rd_addr_in;

    logic [31:0] mem_read_data_out, alu_result_out;
    logic [6:0] opcode_out;
    logic [4:0] rd_addr_out;

    mem_wb_reg dut (
        .clk(clk), .rst(rst),
        .mem_read_data_in(mem_read_data_in), .alu_result_in(alu_result_in),
        .opcode_in(opcode_in), .rd_addr_in(rd_addr_in),
        .mem_read_data_out(mem_read_data_out), .alu_result_out(alu_result_out),
        .opcode_out(opcode_out), .rd_addr_out(rd_addr_out)
    );

    always #5 clk = ~clk;

    initial begin
        rst = 1;
        mem_read_data_in=0; alu_result_in=0; opcode_in=0; rd_addr_in=0;
        #12; rst = 0;

        // Test 1: LOAD case - WB must eventually pick mem_read_data (not alu_result)
        mem_read_data_in = 32'hAAAABBBB; alu_result_in = 32'd100; // address, not the real result
        opcode_in = 7'b0000011; rd_addr_in = 5'd6; // LOAD opcode
        @(posedge clk); #1;
        $display("Test1 (load): expected mem_data=aaaabbbb opcode=0000011 rd=6 got mem_data=%08h opcode=%b rd=%0d",
                   mem_read_data_out, opcode_out, rd_addr_out);

        // Test 2: ADD case - WB must eventually pick alu_result
        alu_result_in = 32'd77; opcode_in = 7'b0110011; rd_addr_in = 5'd8;
        @(posedge clk); #1;
        $display("Test2 (add): expected alu=77 opcode=0110011 rd=8 got alu=%0d opcode=%b rd=%0d",
                   alu_result_out, opcode_out, rd_addr_out);

        $finish;
    end

endmodule