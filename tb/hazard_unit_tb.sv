// hazard_unit_tb.sv — Directed testbench for hazard/forwarding detection
module hazard_unit_tb;

    logic [4:0] id_ex_rs1, id_ex_rs2, id_ex_rd, if_id_rs1, if_id_rs2, ex_mem_rd, mem_wb_rd;
    logic id_ex_memread, ex_mem_regwrite, mem_wb_regwrite;
    logic [1:0] forward_a, forward_b;
    logic stall;

    hazard_unit dut (
        .id_ex_rs1(id_ex_rs1), .id_ex_rs2(id_ex_rs2), .id_ex_memread(id_ex_memread), .id_ex_rd(id_ex_rd),
        .ex_mem_rd(ex_mem_rd), .ex_mem_regwrite(ex_mem_regwrite),
        .mem_wb_rd(mem_wb_rd), .mem_wb_regwrite(mem_wb_regwrite),
        .if_id_rs1(if_id_rs1), .if_id_rs2(if_id_rs2),
        .forward_a(forward_a), .forward_b(forward_b), .stall(stall)
    );

    initial begin
        // Test 1: EX/MEM forwarding case (our ADD -> SUB example, at the cycle SUB is in EX)
        // ADD's destination (x1) is now in EX/MEM stage. SUB (in ID/EX) needs x1 as rs1.
        id_ex_rs1 = 5'd1; id_ex_rs2 = 5'd5; id_ex_rd = 5'd0; id_ex_memread = 0;
        ex_mem_rd = 5'd1; ex_mem_regwrite = 1;
        mem_wb_rd = 5'd0; mem_wb_regwrite = 0;
        if_id_rs1 = 5'd0; if_id_rs2 = 5'd0;
        #10;
        $display("Test1 (EX/MEM fwd on rs1): expected forward_a=10 got=%b", forward_a);

        // Test 2: MEM/WB forwarding case (result is now one cycle further along)
        ex_mem_rd = 5'd0; ex_mem_regwrite = 0;
        mem_wb_rd = 5'd1; mem_wb_regwrite = 1;
        #10;
        $display("Test2 (MEM/WB fwd on rs1): expected forward_a=01 got=%b", forward_a);

        // Test 3: No hazard - different registers entirely
        id_ex_rs1 = 5'd9; mem_wb_rd = 5'd1; mem_wb_regwrite = 1;
        #10;
        $display("Test3 (no hazard): expected forward_a=00 got=%b", forward_a);

        // Test 4: x0 exclusion - even if rd matches x0, must NOT forward
        id_ex_rs1 = 5'd0; ex_mem_rd = 5'd0; ex_mem_regwrite = 1;
        #10;
        $display("Test4 (x0 exclusion): expected forward_a=00 got=%b", forward_a);

        // Test 5: Load-use hazard - must stall
        id_ex_memread = 1; id_ex_rd = 5'd3; id_ex_rs1 = 5'd0;   // LW x3, 0(x0)
        if_id_rs1 = 5'd3; if_id_rs2 = 5'd8;
        #10;
        $display("Test5 (load-use stall): expected stall=1 got=%b", stall);

        // Test 6: load whose BASE register matches but destination does not - no stall
        id_ex_memread = 1; id_ex_rd = 5'd9; id_ex_rs1 = 5'd3;   // LW x9, 0(x3)
        if_id_rs1 = 5'd3; if_id_rs2 = 5'd8;
        #10;
        $display("Test6 (no false stall): expected stall=0 got=%b", stall);

        $finish;
    end

endmodule