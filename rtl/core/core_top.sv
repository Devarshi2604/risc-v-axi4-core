module core_top (
    input  logic        clk,
    input  logic        rst,
    // ---- debug outputs for the FPGA demo (not needed in simulation) ----
    input  logic [4:0]  dbg_reg_addr,   // which register to show
    output logic [31:0] dbg_reg_data,   // its value
    output logic [31:0] dbg_pc,         // PC of the instruction being fetched
    output logic        dbg_stall,      // load-use stall this cycle
    output logic        dbg_forward,    // a forwarding path is in use this cycle
    output logic        dbg_flush       // branch/jump taken: pipeline flushed
);
    // ---------------- Control signals (declared first - used by several blocks) ----------------
    logic stall;
    logic [1:0] forward_a, forward_b;
    logic        pc_redirect;
    logic [31:0] pc_target;

    // ---------------- IF stage ----------------
    logic [31:0] if_pc, if_instr;
    if_stage u_if (
        .clk(clk), .rst(rst), .stall(stall),
        .pc_redirect(pc_redirect), .pc_target(pc_target),
        .pc_out(if_pc), .instr_out(if_instr)
    );

    // ---------------- IF/ID register ----------------
    logic [31:0] ifid_pc, ifid_instr;
    if_id_reg u_ifid (
        .clk(clk), .rst(rst), .stall(stall), .flush(pc_redirect),
        .pc_in(if_pc), .instr_in(if_instr),
        .pc_out(ifid_pc), .instr_out(ifid_instr)
    );

    logic [4:0] ifid_rs1_addr, ifid_rs2_addr;
    assign ifid_rs1_addr = ifid_instr[19:15];
    assign ifid_rs2_addr = ifid_instr[24:20];

    // ---------------- WB feedback wires ----------------
    logic [4:0]  wb_rd_addr;
    logic [31:0] wb_data;
    logic        wb_we;

    // ---------------- ID stage ----------------
    logic [6:0]  id_opcode, id_funct7;
    logic [2:0]  id_funct3;
    logic [4:0]  id_rs1_addr, id_rs2_addr, id_rd_addr;
    logic [31:0] id_rs1_data, id_rs2_data, id_imm;
    id_stage u_id (
        .clk(clk), .rst(rst), .instr(ifid_instr),
        .wb_rd(wb_rd_addr), .wb_data(wb_data), .wb_we(wb_we),
        .opcode(id_opcode), .funct3(id_funct3), .funct7(id_funct7),
        .rs1_addr(id_rs1_addr), .rs2_addr(id_rs2_addr), .rd_addr(id_rd_addr),
        .rs1_data(id_rs1_data), .rs2_data(id_rs2_data), .imm(id_imm),
        .dbg_addr(dbg_reg_addr), .dbg_data(dbg_reg_data)
    );

    // ---------------- ID/EX register ----------------
    logic [31:0] idex_pc, idex_rs1_data, idex_rs2_data, idex_imm;
    logic [6:0]  idex_opcode, idex_funct7;
    logic [2:0]  idex_funct3;
    logic [4:0]  idex_rs1_addr, idex_rs2_addr, idex_rd_addr;
    id_ex_reg u_idex (
        .clk(clk), .rst(rst), .flush(stall || pc_redirect),
        .pc_in(ifid_pc),
        .rs1_data_in(id_rs1_data), .rs2_data_in(id_rs2_data), .imm_in(id_imm),
        .opcode_in(id_opcode), .funct3_in(id_funct3), .funct7_in(id_funct7),
        .rs1_addr_in(id_rs1_addr), .rs2_addr_in(id_rs2_addr), .rd_addr_in(id_rd_addr),
        .pc_out(idex_pc),
        .rs1_data_out(idex_rs1_data), .rs2_data_out(idex_rs2_data), .imm_out(idex_imm),
        .opcode_out(idex_opcode), .funct3_out(idex_funct3), .funct7_out(idex_funct7),
        .rs1_addr_out(idex_rs1_addr), .rs2_addr_out(idex_rs2_addr), .rd_addr_out(idex_rd_addr)
    );

    logic idex_memread;
    assign idex_memread = (idex_opcode == 7'b0000011);

    // ---------------- EX/MEM and MEM/WB forward-declared wires ----------------
    logic [31:0] exmem_alu_result_ff, exmem_rs2_data_ff;
    logic [6:0]  exmem_opcode_ff;
    logic [2:0]  exmem_funct3_ff;
    logic [4:0]  exmem_rd_addr_ff;
    logic [31:0] memwb_alu_result_ff, memwb_mem_data_ff;
    logic [6:0]  memwb_opcode_ff;
    logic [4:0]  memwb_rd_addr_ff;

    logic exmem_regwrite, memwb_regwrite;
    assign exmem_regwrite = !((exmem_opcode_ff == 7'b0100011) || (exmem_opcode_ff == 7'b1100011));
    assign memwb_regwrite = !((memwb_opcode_ff == 7'b0100011) || (memwb_opcode_ff == 7'b1100011));

    // ---------------- Hazard unit ----------------
    hazard_unit u_hazard (
        .id_ex_rs1(idex_rs1_addr), .id_ex_rs2(idex_rs2_addr), .id_ex_memread(idex_memread),
        .id_ex_rd(idex_rd_addr),
        .ex_mem_rd(exmem_rd_addr_ff), .ex_mem_regwrite(exmem_regwrite),
        .mem_wb_rd(memwb_rd_addr_ff), .mem_wb_regwrite(memwb_regwrite),
        .if_id_rs1(ifid_rs1_addr), .if_id_rs2(ifid_rs2_addr),
        .forward_a(forward_a), .forward_b(forward_b), .stall(stall)
    );

    // ---------------- Forwarding muxes ----------------
    logic [31:0] ex_operand1, ex_operand2_reg;
    always_comb begin
        case (forward_a)
            2'b10:   ex_operand1 = exmem_alu_result_ff;
            2'b01:   ex_operand1 = wb_data;
            default: ex_operand1 = idex_rs1_data;
        endcase
    end
    always_comb begin
        case (forward_b)
            2'b10:   ex_operand2_reg = exmem_alu_result_ff;
            2'b01:   ex_operand2_reg = wb_data;
            default: ex_operand2_reg = idex_rs2_data;
        endcase
    end

    // ---------------- EX stage ----------------
    logic [31:0] ex_alu_result;
    logic        ex_branch_taken;
    ex_stage u_ex (
        .opcode(idex_opcode), .funct3(idex_funct3), .funct7(idex_funct7),
        .rs1_data(ex_operand1), .rs2_data(ex_operand2_reg), .imm(idex_imm),
        .alu_result(ex_alu_result), .branch_taken(ex_branch_taken)
    );

    // ---------------- Control flow + special results (NEW) ----------------
    logic ex_is_branch, ex_is_jal, ex_is_jalr, ex_is_lui, ex_is_auipc;
    assign ex_is_branch = (idex_opcode == 7'b1100011);
    assign ex_is_jal    = (idex_opcode == 7'b1101111);
    assign ex_is_jalr   = (idex_opcode == 7'b1100111);
    assign ex_is_lui    = (idex_opcode == 7'b0110111);
    assign ex_is_auipc  = (idex_opcode == 7'b0010111);

    // Redirect the PC when a branch is taken, or on any jump
    assign pc_redirect = (ex_is_branch && ex_branch_taken) || ex_is_jal || ex_is_jalr;

    // Branch/JAL target = pc + imm.  JALR target = (rs1 + imm) with bit 0 cleared.
    assign pc_target = ex_is_jalr ? (ex_alu_result & 32'hFFFFFFFE) : (idex_pc + idex_imm);

    // Value that continues down the pipeline as this instruction's "result"
    logic [31:0] ex_result_final;
    always_comb begin
        if (ex_is_jal || ex_is_jalr) ex_result_final = idex_pc + 32'd4;   // link address
        else if (ex_is_lui)          ex_result_final = idex_imm;
        else if (ex_is_auipc)        ex_result_final = idex_pc + idex_imm;
        else                         ex_result_final = ex_alu_result;
    end

    // ---------------- EX/MEM register ----------------
    ex_mem_reg u_exmem (
        .clk(clk), .rst(rst),
        .alu_result_in(ex_result_final), .rs2_data_in(ex_operand2_reg),
        .opcode_in(idex_opcode), .funct3_in(idex_funct3), .rd_addr_in(idex_rd_addr),
        .alu_result_out(exmem_alu_result_ff), .rs2_data_out(exmem_rs2_data_ff),
        .opcode_out(exmem_opcode_ff), .funct3_out(exmem_funct3_ff),
        .rd_addr_out(exmem_rd_addr_ff)
    );

    // ---------------- MEM stage ----------------
    logic [31:0] mem_read_data;
    mem_stage u_mem (
        .clk(clk),
        .opcode(exmem_opcode_ff), .funct3(exmem_funct3_ff),
        .alu_result(exmem_alu_result_ff), .rs2_data(exmem_rs2_data_ff),
        .mem_read_data(mem_read_data)
    );

    // ---------------- MEM/WB register ----------------
    mem_wb_reg u_memwb (
        .clk(clk), .rst(rst),
        .mem_read_data_in(mem_read_data), .alu_result_in(exmem_alu_result_ff),
        .opcode_in(exmem_opcode_ff), .rd_addr_in(exmem_rd_addr_ff),
        .mem_read_data_out(memwb_mem_data_ff), .alu_result_out(memwb_alu_result_ff),
        .opcode_out(memwb_opcode_ff), .rd_addr_out(memwb_rd_addr_ff)
    );

    // ---------------- WB stage ----------------
    wb_stage u_wb (
        .opcode(memwb_opcode_ff), .alu_result(memwb_alu_result_ff),
        .mem_read_data(memwb_mem_data_ff), .wb_data(wb_data)
    );
    assign wb_rd_addr = memwb_rd_addr_ff;
    assign wb_we      = memwb_regwrite;

    // ---------------- Debug outputs ----------------
    assign dbg_pc      = if_pc;
    assign dbg_stall   = stall;
    assign dbg_forward = (forward_a != 2'b00) || (forward_b != 2'b00);
    assign dbg_flush   = pc_redirect;
endmodule