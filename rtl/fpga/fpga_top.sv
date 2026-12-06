// fpga_top.sv — Nexys 4 DDR board wrapper for the RV32IM core (hardware demo)
//
//   CPU_RESETN (red button) : restart the program
//   BTNC  (centre button)   : step mode - one clock edge per press
//   SW15                    : auto-run, about 3 instructions per second
//   SW14                    : fast run (with SW15) - program finishes instantly
//   SW4..SW0                : register number to show (x0..x31)
//   SW5                     : show the PC instead of a register
//   7-segment (8 digits)    : 32-bit value in hex
//   LED7..LED0              : PC / 4 (instruction number)
//   LED8                    : core clock (blinks on every step)
//   LED13 / LED14 / LED15   : branch flush / forwarding active / load-use stall
module fpga_top (
    input  logic        CLK100MHZ,
    input  logic        CPU_RESETN,
    input  logic        BTNC,
    input  logic [15:0] SW,
    output logic [15:0] LED,
    output logic [6:0]  SEG,     // {CG,CF,CE,CD,CC,CB,CA}, active low
    output logic        DP,
    output logic [7:0]  AN       // digit enables, active low
);
    // ---------------- reset ----------------
    logic rst;
    assign rst = ~CPU_RESETN;

    // ---------------- synchronise + debounce the step button ----------------
    // (= 0 gives the power-up value of each flip-flop after the FPGA is programmed)
    logic [2:0]  btn_sync = 3'b0;
    logic        btn_db   = 1'b0;
    logic [20:0] db_cnt   = '0;                         // ~10 ms at 100 MHz
    always_ff @(posedge CLK100MHZ) begin
        btn_sync <= {btn_sync[1:0], BTNC};
        if (btn_sync[2] == btn_db) db_cnt <= '0;
        else begin
            db_cnt <= db_cnt + 1'b1;
            if (&db_cnt) btn_db <= btn_sync[2];  // stable for 2^21 cycles -> accept
        end
    end

    // ---------------- core clock: button press, or a divided clock ----------------
    logic [26:0] div     = '0;
    logic        sw_run  = 1'b0, sw_fast = 1'b0;
    always_ff @(posedge CLK100MHZ) begin
        div     <= div + 1'b1;
        sw_run  <= SW[15];
        sw_fast <= SW[14];
    end

    logic core_clk_r = 1'b0;
    logic core_clk;
    always_ff @(posedge CLK100MHZ)
        core_clk_r <= sw_run ? (sw_fast ? div[16] : div[24]) : btn_db;  // 763 Hz / ~3 Hz / button

`ifdef SYNTHESIS
    BUFG u_bufg (.I(core_clk_r), .O(core_clk));   // put the slow clock on a global clock buffer
`else
    assign core_clk = core_clk_r;
`endif

    // ---------------- the processor ----------------
    logic [31:0] reg_val, pc;
    logic        stall, fwd, flush;
    core_top u_core (
        .clk(core_clk), .rst(rst),
        .dbg_reg_addr(SW[4:0]), .dbg_reg_data(reg_val),
        .dbg_pc(pc), .dbg_stall(stall), .dbg_forward(fwd), .dbg_flush(flush)
    );

    // ---------------- LEDs ----------------
    assign LED[7:0]   = pc[9:2];
    assign LED[8]     = core_clk_r;
    assign LED[12:9]  = 4'b0;
    assign LED[13]    = flush;
    assign LED[14]    = fwd;
    assign LED[15]    = stall;

    // ---------------- 8-digit 7-segment display ----------------
    logic [31:0] shown;
    assign shown = SW[5] ? pc : reg_val;

    logic [2:0] digit;
    assign digit = div[19:17];                  // ~760 Hz per digit, no flicker
    logic [3:0] nib;
    assign nib = shown[digit*4 +: 4];

    always_comb begin
        AN = 8'hFF;
        AN[digit] = 1'b0;
        case (nib)                              // segments g..a, active low
            4'h0: SEG = 7'b1000000;  4'h1: SEG = 7'b1111001;
            4'h2: SEG = 7'b0100100;  4'h3: SEG = 7'b0110000;
            4'h4: SEG = 7'b0011001;  4'h5: SEG = 7'b0010010;
            4'h6: SEG = 7'b0000010;  4'h7: SEG = 7'b1111000;
            4'h8: SEG = 7'b0000000;  4'h9: SEG = 7'b0010000;
            4'hA: SEG = 7'b0001000;  4'hB: SEG = 7'b0000011;
            4'hC: SEG = 7'b1000110;  4'hD: SEG = 7'b0100001;
            4'hE: SEG = 7'b0000110;  default: SEG = 7'b0001110; // F
        endcase
    end
    assign DP = 1'b1;                           // decimal points off
endmodule
