// axi_fetch_master.sv — AXI4-Lite read-only master for instruction fetch
module axi_fetch_master (
    input  logic        clk,
    input  logic        rst,

    // ---- pipeline side ----
    input  logic        fetch_req,     // pulse: "please fetch the word at fetch_addr"
    input  logic [31:0] fetch_addr,
    output logic        fetch_busy,    // 1 while a fetch is in progress
    output logic        fetch_valid,   // 1-cycle pulse: fetch_data is ready
    output logic [31:0] fetch_data,
    output logic        fetch_err,     // 1 if the slave returned an error response

    // ---- AXI4-Lite read channels (master side) ----
    output logic [31:0] araddr,
    output logic        arvalid,
    input  logic        arready,
    input  logic [31:0] rdata,
    input  logic [1:0]  rresp,
    input  logic        rvalid,
    output logic        rready
);
    localparam S_IDLE = 2'd0;
    localparam S_ADDR = 2'd1;
    localparam S_DATA = 2'd2;

    logic [1:0]  state;
    logic [31:0] araddr_r;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= S_IDLE; araddr_r <= 32'b0;
            fetch_valid <= 1'b0; fetch_data <= 32'b0; fetch_err <= 1'b0;
        end else begin
            fetch_valid <= 1'b0;                       // default: valid pulse lasts one cycle
            case (state)
                S_IDLE: if (fetch_req) begin
                    araddr_r <= fetch_addr;            // latch the address: it must stay stable
                    state    <= S_ADDR;
                end
                S_ADDR: if (arready) state <= S_DATA;  // AR handshake done
                S_DATA: if (rvalid) begin              // R handshake done
                    fetch_data  <= rdata;
                    fetch_err   <= rresp[1];           // SLVERR (10) or DECERR (11)
                    fetch_valid <= 1'b1;
                    state       <= S_IDLE;
                end
                default: state <= S_IDLE;
            endcase
        end
    end

    assign araddr     = araddr_r;
    assign arvalid    = (state == S_ADDR);
    assign rready     = (state == S_DATA);
    assign fetch_busy = (state != S_IDLE);
endmodule