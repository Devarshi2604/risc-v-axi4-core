// ex_stage.sv — Execute Stage
// Decodes which ALU operation to perform, selects operand B (register or immediate),
// and computes the result. Also evaluates branch conditions.

module ex_stage (
    input  logic [6:0]  opcode,
    input  logic [2:0]  funct3,
    input  logic [6:0]  funct7,
    input  logic [31:0] rs1_data,
    input  logic [31:0] rs2_data,
    input  logic [31:0] imm,

    output logic [31:0] alu_result,
    output logic        branch_taken   // 1 if a branch instruction's condition is true
);

    // ---- Operand B Mux ----
    // R-type and branches compare two REGISTERS, so operand B = rs2_data.
    // Everything else that reaches EX (I-type math, loads, stores) uses the immediate.
    logic [31:0] operand_b;
    logic is_rtype_or_branch;

    assign is_rtype_or_branch = (opcode == 7'b0110011) || (opcode == 7'b1100011);
    assign operand_b = is_rtype_or_branch ? rs2_data : imm;

    // ---- ALU Operation Decode ----
    // Combine opcode+funct3+funct7 into one internal code that always_comb below understands.
    // We only need to distinguish operations that share opcode 0110011 or 0010011,
    // since those are the only groups where funct3 (and sometimes funct7) matters.
    logic is_op_or_opimm;      // true for R-type (0110011) OR I-type math (0010011)
    logic is_alt;              // true when funct7 = 0100000 (SUB/SRA) OR shift-immediate's top bit pattern matches
    logic is_muldiv;           // true when funct7 = 0000001 (M-extension)

    assign is_op_or_opimm = (opcode == 7'b0110011) || (opcode == 7'b0010011);
    // FIX: funct7 only exists for R-type. For I-type (ADDI etc.) those bits are part of
    // the immediate, so "ADDI x1,x0,32" was being executed as MUL and "ADDI ...,1025" as SUB.
    // The only I-type that uses funct7 is SRAI (funct3 = 101).
    assign is_alt         = (funct7 == 7'b0100000) &&
                            ((opcode == 7'b0110011) || (funct3 == 3'b101));
    assign is_muldiv      = (funct7 == 7'b0000001) && (opcode == 7'b0110011);

    // FIX: signed division in separate signed variables. Inside "cond ? 32'hFFFFFFFF : a/b"
    // Verilog treats the whole expression as unsigned, so DIV/REM gave unsigned results.
    logic signed [31:0] s_a, s_b, s_quot, s_rem;
    logic signed [63:0] p_ss, p_su;
    logic        [63:0] p_uu;
    assign s_a    = rs1_data;
    assign s_b    = rs2_data;
    assign s_quot = s_a / s_b;
    assign s_rem  = s_a % s_b;
    assign p_ss   = $signed({{32{rs1_data[31]}}, rs1_data}) * $signed({{32{rs2_data[31]}}, rs2_data});
    assign p_su   = $signed({{32{rs1_data[31]}}, rs1_data}) * $signed({32'b0, rs2_data});
    assign p_uu   = {32'b0, rs1_data} * {32'b0, rs2_data};

    always_comb begin
        alu_result = 32'd0; // safe default

        if (is_muldiv) begin
            // M-extension: only valid when opcode is R-type (0110011)
            case (funct3)
                3'b000: alu_result = rs1_data * rs2_data;                                    // MUL (lower 32 bits)
                3'b001: alu_result = p_ss[63:32];                                            // MULH
                3'b010: alu_result = p_su[63:32];                                            // MULHSU
                3'b011: alu_result = p_uu[63:32];                                            // MULHU
                3'b100: alu_result = (rs2_data == 0) ? 32'hFFFFFFFF :                        // DIV
                                     (rs1_data == 32'h80000000 && rs2_data == 32'hFFFFFFFF) ? rs1_data : s_quot;
                3'b101: alu_result = (rs2_data == 0) ? 32'hFFFFFFFF : rs1_data / rs2_data;   // DIVU
                3'b110: alu_result = (rs2_data == 0) ? rs1_data :                            // REM
                                     (rs1_data == 32'h80000000 && rs2_data == 32'hFFFFFFFF) ? 32'd0 : s_rem;
                3'b111: alu_result = (rs2_data == 0) ? rs1_data : rs1_data % rs2_data;       // REMU
                default: alu_result = 32'd0;
            endcase
        end
        else if (is_op_or_opimm) begin
            case (funct3)
                3'b000: alu_result = is_alt ? (rs1_data - operand_b) : (rs1_data + operand_b); // SUB : ADD/ADDI
                3'b001: alu_result = rs1_data << operand_b[4:0];                                // SLL/SLLI
                3'b010: alu_result = ($signed(rs1_data) < $signed(operand_b)) ? 32'd1 : 32'd0;  // SLT/SLTI
                3'b011: alu_result = (rs1_data < operand_b) ? 32'd1 : 32'd0;                    // SLTU/SLTIU
                3'b100: alu_result = rs1_data ^ operand_b;                                      // XOR/XORI
                3'b101: alu_result = is_alt ? ($signed(rs1_data) >>> operand_b[4:0])            // SRA/SRAI
                                             : (rs1_data >> operand_b[4:0]);                    // SRL/SRLI
                3'b110: alu_result = rs1_data | operand_b;                                      // OR/ORI
                3'b111: alu_result = rs1_data & operand_b;                                      // AND/ANDI
            endcase
        end
        else begin
            // LOAD, STORE, JALR, AUIPC, LUI, JAL all just need an ADD for address/value calc
            alu_result = rs1_data + operand_b;
        end
    end

    // ---- Branch Condition Evaluation ----
    always_comb begin
        branch_taken = 1'b0;
        if (opcode == 7'b1100011) begin // BRANCH opcode
            case (funct3)
                3'b000: branch_taken = (rs1_data == rs2_data);                        // BEQ
                3'b001: branch_taken = (rs1_data != rs2_data);                        // BNE
                3'b100: branch_taken = ($signed(rs1_data) <  $signed(rs2_data));      // BLT
                3'b101: branch_taken = ($signed(rs1_data) >= $signed(rs2_data));      // BGE
                3'b110: branch_taken = (rs1_data <  rs2_data);                        // BLTU
                3'b111: branch_taken = (rs1_data >= rs2_data);                        // BGEU
                default: branch_taken = 1'b0;
            endcase
        end
    end

endmodule