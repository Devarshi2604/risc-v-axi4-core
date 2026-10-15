// axi_fetch_tb.sv — Directed testbench: fetch master + ROM slave
module axi_fetch_tb;

    logic clk = 0, rst;
    always #5 clk = ~clk;

    // pipeline side
    logic        fetch_req, fetch_busy, fetch_valid, fetch_err;
    logic [31:0] fetch_addr, fetch_data;

    // AXI wires
    logic [31:0] araddr, rdata;
    logic        arvalid, arready, rvalid, rready;
    logic [1:0]  rresp;

    axi_fetch_master master (
        .clk(clk), .rst(rst),
        .fetch_req(fetch_req), .fetch_addr(fetch_addr),
        .fetch_busy(fetch_busy), .fetch_valid(fetch_valid),
        .fetch_data(fetch_data), .fetch_err(fetch_err),
        .araddr(araddr), .arvalid(arvalid), .arready(arready),
        .rdata(rdata), .rresp(rresp), .rvalid(rvalid), .rready(rready)
    );

    axi_rom_slave #(.AR_DELAY(2), .R_DELAY(2)) slave (
        .clk(clk), .rst(rst),
        .araddr(araddr), .arvalid(arvalid), .arready(arready),
        .rdata(rdata), .rresp(rresp), .rvalid(rvalid), .rready(rready)
    );

    // ---- Protocol monitor: once VALID is up, payload must not change until READY ----
    integer violations = 0;
    logic        p_arvalid = 0, p_arready = 0, p_rvalid = 0, p_rready = 0;
    logic [31:0] p_araddr = 0, p_rdata = 0;
    always @(posedge clk) begin
        if (p_arvalid && !p_arready && (!arvalid || araddr !== p_araddr)) begin
            violations = violations + 1; $display("VIOLATION: AR payload/VALID changed before ARREADY");
        end
        if (p_rvalid && !p_rready && (!rvalid || rdata !== p_rdata)) begin
            violations = violations + 1; $display("VIOLATION: R payload/VALID changed before RREADY");
        end
        p_arvalid <= arvalid; p_arready <= arready; p_araddr <= araddr;
        p_rvalid  <= rvalid;  p_rready  <= rready;  p_rdata  <= rdata;
    end

    // ---- One fetch: pulse the request, count cycles until fetch_valid, check the data ----
    integer cycles;
    integer errors = 0;
    task do_fetch(input [31:0] addr, input [31:0] expected);
        begin
            @(negedge clk); fetch_req = 1; fetch_addr = addr;
            @(negedge clk); fetch_req = 0;
            cycles = 1;
            while (!fetch_valid) begin
                @(negedge clk);
                cycles = cycles + 1;
            end
            if (fetch_data === expected && !fetch_err)
                $display("PASS  addr=%0d  data=0x%08h  latency=%0d cycles", addr, fetch_data, cycles);
            else begin
                errors = errors + 1;
                $display("FAIL  addr=%0d  expected=0x%08h got=0x%08h err=%b", addr, expected, fetch_data, fetch_err);
            end
        end
    endtask

    initial begin
        rst = 1; fetch_req = 0; fetch_addr = 0;
        #12; rst = 0;

        do_fetch(32'd0,  32'h00500093);
        do_fetch(32'd4,  32'h00500113);
        do_fetch(32'd8,  32'h00208663);
        do_fetch(32'd12, 32'h00000013);   // unfilled memory = NOP
        do_fetch(32'd0,  32'h00500093);   // re-read address 0

        $display("---- protocol violations: %0d   data errors: %0d ----", violations, errors);
        $finish;
    end

endmodule