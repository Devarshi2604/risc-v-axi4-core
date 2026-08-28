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
    assign is_alt         = (funct7 == 7'b0100000);
    assign is_muldiv      = (funct7 == 7'b0000001);

    always_comb begin
        alu_result = 32'd0; // safe default

        if (is_muldiv) begin
            // M-extension: only valid when opcode is R-type (0110011)
            case (funct3)
                3'b000: alu_result = rs1_data * operand_b;                                   // MUL (lower 32 bits)
                3'b100: alu_result = (operand_b == 0) ? 32'hFFFFFFFF : $signed(rs1_data) / $signed(operand_b); // DIV
                3'b101: alu_result = (operand_b == 0) ? 32'hFFFFFFFF : rs1_data / operand_b;  // DIVU
                3'b110: alu_result = (operand_b == 0) ? rs1_data : ($signed(rs1_data) % $signed(operand_b)); // REM
                3'b111: alu_result = (operand_b == 0) ? rs1_data : (rs1_data % operand_b);    // REMU
                default: alu_result = 32'd0; // MULH/MULHSU/MULHU intentionally deferred - rarely used, add later if needed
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