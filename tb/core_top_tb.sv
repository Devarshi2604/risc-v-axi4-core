// core_top_tb.sv — Full pipeline integration test
// Watches WB writes via hierarchical reference (dut.wb_*) to check final register values.
module core_top_tb;

    logic clk = 0, rst;

    core_top dut (.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    initial begin
        rst = 1;
        #12; rst = 0;

        repeat (12) begin
            @(posedge clk); #1;
            if (dut.wb_we)
                $display("Time=%0t  WB writes x%0d = %0d (0x%08h)", $time, dut.wb_rd_addr, dut.wb_data, dut.wb_data);
        end

        $finish;
    end

endmodule