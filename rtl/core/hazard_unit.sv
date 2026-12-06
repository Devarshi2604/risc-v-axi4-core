// hazard_unit.sv — Forwarding and stall/load-use hazard detection
module hazard_unit (
    // ID/EX stage register info (the instruction currently in EX)
    input  logic [4:0] id_ex_rs1,
    input  logic [4:0] id_ex_rs2,
    input  logic       id_ex_memread,   // 1 if ID/EX instruction is a LOAD
    input  logic [4:0] id_ex_rd,        // destination register of the instruction in EX

    // EX/MEM stage register info (the instruction currently in MEM)
    input  logic [4:0] ex_mem_rd,
    input  logic       ex_mem_regwrite,

    // MEM/WB stage register info (the instruction currently in WB)
    input  logic [4:0] mem_wb_rd,
    input  logic       mem_wb_regwrite,

    // IF/ID stage register info (for load-use stall detection)
    input  logic [4:0] if_id_rs1,
    input  logic [4:0] if_id_rs2,

    output logic [1:0] forward_a,   // controls EX's operand-A mux
    output logic [1:0] forward_b,   // controls EX's operand-B mux
    output logic       stall        // 1 = freeze PC/IF-ID, insert bubble into ID/EX
);

    // ---- Forwarding for operand A (rs1) ----
    always_comb begin
        if (ex_mem_regwrite && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_ex_rs1))
            forward_a = 2'b10;   // forward from EX/MEM
        else if (mem_wb_regwrite && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_ex_rs1))
            forward_a = 2'b01;   // forward from MEM/WB
        else
            forward_a = 2'b00;   // no hazard, use regfile value
    end

    // ---- Forwarding for operand B (rs2) ----
    always_comb begin
        if (ex_mem_regwrite && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_ex_rs2))
            forward_b = 2'b10;
        else if (mem_wb_regwrite && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_ex_rs2))
            forward_b = 2'b01;
        else
            forward_b = 2'b00;
    end

    // ---- Load-use hazard: stall one cycle ----
    // Triggers when the instruction in EX is a LOAD, and the instruction currently
    // in ID needs the value that load is about to bring back (not ready yet - no
    // forwarding path exists for this case since MEM hasn't happened yet).
    always_comb begin
        // FIX: compare the load's DESTINATION register (rd) with the sources of the
        // instruction in ID. (Was comparing the load's rs1, i.e. its base address.)
        if (id_ex_memread && (id_ex_rd != 5'd0) &&
            ((id_ex_rd == if_id_rs1) || (id_ex_rd == if_id_rs2)))
            stall = 1'b1;
        else
            stall = 1'b0;
    end

endmodule