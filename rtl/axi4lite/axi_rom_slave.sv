// axi_rom_slave.sv — AXI4-Lite READ-ONLY slave (instruction memory model)
// AR_DELAY = extra cycles before ARREADY goes high; R_DELAY = cycles before read data is ready.
module axi_rom_slave #(
    parameter AR_DELAY = 2,
    parameter R_DELAY  = 2
) (
    input  logic        clk,
    input  logic        rst,
    // AR channel
    input  logic [31:0] araddr,
    input  logic        arvalid,
    output logic        arready,
    // R channel
    output logic [31:0] rdata,
    output logic [1:0]  rresp,
    output logic        rvalid,
    input  logic        rready
);
    localparam S_IDLE  = 2'd0;
    localparam S_RWAIT = 2'd1;
    localparam S_RESP  = 2'd2;

    logic [1:0]  state;
    logic [7:0]  cnt;
    logic [31:0] araddr_r;
    logic [31:0] mem [0:63];
    integer i;

    initial begin
        for (i = 0; i < 64; i = i + 1)
            mem[i] = 32'h00000013;   // NOP
        mem[0] = 32'h00500093;       // ADDI x1, x0, 5
        mem[1] = 32'h00500113;       // ADDI x2, x0, 5
        mem[2] = 32'h00208663;       // BEQ  x1, x2, +12
    end

    // ARREADY goes high only after the slave has "waited" AR_DELAY cycles with ARVALID up
    assign arready = (state == S_IDLE) && arvalid && (cnt == AR_DELAY);
    assign rresp   = 2'b00;          // always OKAY

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= S_IDLE; cnt <= 0; rvalid <= 1'b0; rdata <= 32'b0; araddr_r <= 32'b0;
        end else begin
            case (state)
                S_IDLE: begin
                    if (arvalid && arready) begin      // AR handshake happens now
                        araddr_r <= araddr;
                        cnt      <= 0;
                        state    <= S_RWAIT;
                    end else if (arvalid && cnt < AR_DELAY) begin
                        cnt <= cnt + 1;
                    end
                end
                S_RWAIT: begin
                    if (cnt >= R_DELAY) begin
                        rdata  <= mem[araddr_r[7:2]];   // data and RVALID held until RREADY
                        rvalid <= 1'b1;
                        state  <= S_RESP;
                    end else begin
                        cnt <= cnt + 1;
                    end
                end
                S_RESP: begin
                    if (rvalid && rready) begin        // R handshake happens now
                        rvalid <= 1'b0;
                        cnt    <= 0;
                        state  <= S_IDLE;
                    end
                end
                default: state <= S_IDLE;
            endcase
        end
    end
endmodule