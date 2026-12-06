`timescale 1ns/1ps
module fpga_tb;
    logic clk = 0, rstn = 1, btnc = 0;
    logic [15:0] sw = 0, led;
    logic [6:0] seg; logic dp; logic [7:0] an;
    fpga_top dut (.CLK100MHZ(clk), .CPU_RESETN(rstn), .BTNC(btnc), .SW(sw), .LED(led), .SEG(seg), .DP(dp), .AN(an));
    always #5 clk = ~clk;
    function [3:0] dec(input [6:0] s);
        case (s) 7'b1000000: dec=0; 7'b1111001: dec=1; 7'b0100100: dec=2; 7'b0110000: dec=3;
            7'b0011001: dec=4; 7'b0010010: dec=5; 7'b0000010: dec=6; 7'b1111000: dec=7;
            7'b0000000: dec=8; 7'b0010000: dec=9; 7'b0001000: dec=10; 7'b0000011: dec=11;
            7'b1000110: dec=12; 7'b0100001: dec=13; 7'b0000110: dec=14; default: dec=15; endcase
    endfunction
    // read the whole 8-digit display by watching each digit once
    task read_display(output [31:0] v);
        integer k; begin
            v = 0;
            for (k = 0; k < 8; k++) begin
                wait (an == ~(8'b1 << k)); #20;
                v[k*4 +: 4] = dec(seg);
                wait (an != ~(8'b1 << k));
            end
        end
    endtask
    integer errs = 0; logic [31:0] v;
    integer r; logic [31:0] exp [0:10];
    initial begin
        exp[0]=0; exp[1]=5; exp[2]=7; exp[3]=12; exp[4]=84; exp[5]=79; exp[6]=79; exp[7]=158; exp[8]=120; exp[9]=0; exp[10]=1;
        // speed up the divider for simulation: force fast-run clock
        #50 rstn = 0; #50 rstn = 1;
        // --- step mode: 3 button presses -> PC should advance by 3 instructions
        repeat (3) begin
            force dut.btn_db = 1; repeat (20) @(posedge clk); force dut.btn_db = 0; repeat (20) @(posedge clk);
        end
        $display("after 3 steps: PC = %0d (expect 12), LED[7:0] = %0d", dut.pc, led[7:0]);
        if (dut.pc !== 12) errs++;
        release dut.btn_db;
        // --- run mode (fast) until the program halts
        sw[15] = 1; sw[14] = 1;
        repeat (120) @(posedge dut.core_clk);
        sw[15] = 0;
        for (r = 0; r <= 10; r++) begin
            sw[4:0] = r; sw[5] = 0;
            read_display(v); read_display(v);
            $display("SW=%0d  display=%08h  expected=%08h  %s", r, v, exp[r], v===exp[r] ? "ok" : "WRONG");
            if (v !== exp[r]) errs++;
        end
        sw[5] = 1; read_display(v); read_display(v);
        $display("SW5 (PC) display=%08h  expected 38..40 (halt loop at 56 keeps flushing)", v);
        if (v < 32'h38 || v > 32'h40) errs++;
        if (errs == 0) $display("FPGA TOP: ALL PASS"); else $display("FPGA TOP: %0d FAILURES", errs);
        $finish;
    end
endmodule
