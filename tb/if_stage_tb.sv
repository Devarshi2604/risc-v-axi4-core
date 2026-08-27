// if_stage_tb.sv — Directed testbench for the IF stage
module if_stage_tb;

    logic clk = 0;
    logic rst;
    logic [31:0] pc_out;
    logic [31:0] instr_out;

    if_stage dut (
        .clk(clk),
        .rst(rst),
        .pc_out(pc_out),
        .instr_out(instr_out)
    );

    always #5 clk = ~clk;   // clock toggles every 5 time units

    initial begin
        rst = 1;
        #12;
        rst = 0;

        repeat (5) begin
            @(posedge clk);
            $display("Time=%0t  PC=%0d  Instruction=0x%08h", $time, pc_out, instr_out);
        end

        $finish;
    end

endmodule