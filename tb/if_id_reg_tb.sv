// if_id_reg_tb.sv — Directed testbench for IF/ID pipeline register
module if_id_reg_tb;

    logic clk = 0, rst, stall, flush;
    logic [31:0] pc_in, instr_in, pc_out, instr_out;

    if_id_reg dut (
        .clk(clk), .rst(rst), .stall(stall), .flush(flush),
        .pc_in(pc_in), .instr_in(instr_in),
        .pc_out(pc_out), .instr_out(instr_out)
    );

    always #5 clk = ~clk;

    initial begin
        rst = 1; stall = 0; flush = 0; pc_in = 0; instr_in = 0;
        #12; rst = 0;

        // Test 1: normal pass-through
        pc_in = 32'd4; instr_in = 32'h00100093;
        @(posedge clk); #1;
        $display("Test1 (normal): expected pc=4 instr=00100093 got pc=%0d instr=%08h", pc_out, instr_out);

        // Test 2: stall - value must NOT change even though inputs did
        pc_in = 32'd8; instr_in = 32'hDEADBEEF; stall = 1;
        @(posedge clk); #1;
        $display("Test2 (stall):  expected pc=4 instr=00100093 got pc=%0d instr=%08h", pc_out, instr_out);

        // Test 3: flush - must become NOP regardless of inputs
        stall = 0; flush = 1;
        @(posedge clk); #1;
        $display("Test3 (flush):  expected instr=00000013 got instr=%08h", instr_out);

        $finish;
    end

endmodule