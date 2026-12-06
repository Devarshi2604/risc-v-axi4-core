# Microarchitecture Spec — RV32IM Instruction Subset

## Instruction Formats Reference
- R-type: funct7 | rs2 | rs1 | funct3 | rd | opcode
- I-type: imm[11:0] | rs1 | funct3 | rd | opcode
- S-type: imm[11:5] | rs2 | rs1 | funct3 | imm[4:0] | opcode
- B-type: (branch) similar to S-type with different immediate encoding
- U-type: imm[31:12] | rd | opcode
- J-type: (jump) imm encoded non-contiguously | rd | opcode

## RV32I — Integer Register-Immediate Instructions (Section 2.4.1)

| Instruction | Format | opcode  | funct3 | funct7   | Description |
|---|---|---|---|---|---|
| ADDI  | I | 0010011 | 000 | —        | rd = rs1 + immediate |
| SLTI  | I | 0010011 | 010 | —        | rd = (rs1 < immediate) ? 1 : 0 (signed) |
| SLTIU | I | 0010011 | 011 | —        | rd = (rs1 < immediate) ? 1 : 0 (unsigned) |
| ANDI  | I | 0010011 | 111 | —        | rd = rs1 & immediate |
| ORI   | I | 0010011 | 110 | —        | rd = rs1 \| immediate |
| XORI  | I | 0010011 | 100 | —        | rd = rs1 ^ immediate |
| SLLI  | I | 0010011 | 001 | 0000000 | rd = rs1 << shamt (logical left shift) |
| SRLI  | I | 0010011 | 101 | 0000000 | rd = rs1 >> shamt (logical right shift) |
| SRAI  | I | 0010011 | 101 | 0100000 | rd = rs1 >> shamt (arithmetic, sign-preserving) |

## RV32I — Upper Immediate Instructions

| Instruction | Format | opcode  | funct3 | funct7 | Description |
|---|---|---|---|---|---|
| LUI   | U | 0110111 | — | — | rd = immediate << 12 (load upper 20 bits) |
| AUIPC | U | 0010111 | — | — | rd = pc + (immediate << 12) |

## RV32I — Integer Register-Register Instructions (Section 2.4.2)

| Instruction | Format | opcode  | funct3 | funct7   | Description |
|---|---|---|---|---|---|
| ADD  | R | 0110011 | 000 | 0000000 | rd = rs1 + rs2 |
| SUB  | R | 0110011 | 000 | 0100000 | rd = rs1 - rs2 |
| SLL  | R | 0110011 | 001 | 0000000 | rd = rs1 << (rs2 lower 5 bits) |
| SLT  | R | 0110011 | 010 | 0000000 | rd = (rs1 < rs2) ? 1 : 0 (signed) |
| SLTU | R | 0110011 | 011 | 0000000 | rd = (rs1 < rs2) ? 1 : 0 (unsigned) |
| XOR  | R | 0110011 | 100 | 0000000 | rd = rs1 ^ rs2 |
| SRL  | R | 0110011 | 101 | 0000000 | rd = rs1 >> (rs2 lower 5 bits), logical |
| SRA  | R | 0110011 | 101 | 0100000 | rd = rs1 >> (rs2 lower 5 bits), arithmetic |
| OR   | R | 0110011 | 110 | 0000000 | rd = rs1 \| rs2 |
| AND  | R | 0110011 | 111 | 0000000 | rd = rs1 & rs2 |

## Pseudo-instruction

| Instruction | Format | opcode  | funct3 | funct7 | Description |
|---|---|---|---|---|---|
| NOP  | I | 0010011 | 000 | — | Does nothing (literally ADDI x0, x0, 0) |

## RV32I — Control Transfer Instructions (Section 2.5)

### Unconditional Jumps

| Instruction | Format | opcode  | funct3 | funct7 | Description |
|---|---|---|---|---|---|
| JAL   | J | 1101111 | — | — | rd = pc + 4; pc = pc + offset (jump and link) |
| JALR  | I | 1100111 | 000 | — | rd = pc + 4; pc = (rs1 + immediate) with LSB cleared |

### Conditional Branches

| Instruction | Format | opcode  | funct3 | funct7 | Description |
|---|---|---|---|---|---|
| BEQ   | B | 1100011 | 000 | — | branch if rs1 == rs2 |
| BNE   | B | 1100011 | 001 | — | branch if rs1 != rs2 |
| BLT   | B | 1100011 | 100 | — | branch if rs1 < rs2 (signed) |
| BGE   | B | 1100011 | 101 | — | branch if rs1 >= rs2 (signed) |
| BLTU  | B | 1100011 | 110 | — | branch if rs1 < rs2 (unsigned) |
| BGEU  | B | 1100011 | 111 | — | branch if rs1 >= rs2 (unsigned) |

## RV32I — Load and Store Instructions (Section 2.6)

### Loads (I-type — read from memory into a register)

| Instruction | Format | opcode  | funct3 | funct7 | Description |
|---|---|---|---|---|---|
| LB   | I | 0000011 | 000 | — | rd = sign-extended 8-bit value from memory[rs1 + offset] |
| LH   | I | 0000011 | 001 | — | rd = sign-extended 16-bit value from memory[rs1 + offset] |
| LW   | I | 0000011 | 010 | — | rd = 32-bit value from memory[rs1 + offset] |
| LBU  | I | 0000011 | 100 | — | rd = zero-extended 8-bit value from memory[rs1 + offset] |
| LHU  | I | 0000011 | 101 | — | rd = zero-extended 16-bit value from memory[rs1 + offset] |

### Stores (S-type — write a register's value into memory)

| Instruction | Format | opcode  | funct3 | funct7 | Description |
|---|---|---|---|---|---|
| SB   | S | 0100011 | 000 | — | memory[rs1 + offset] = lowest 8 bits of rs2 |
| SH   | S | 0100011 | 001 | — | memory[rs1 + offset] = lowest 16 bits of rs2 |
| SW   | S | 0100011 | 010 | — | memory[rs1 + offset] = all 32 bits of rs2 |

## M Extension — Multiplication and Division (Chapter 12)

### Multiplication (Section 12.1)

| Instruction | Format | opcode  | funct3 | funct7  | Description |
|---|---|---|---|---|---|
| MUL    | R | 0110011 | 000 | 0000001 | rd = (rs1 × rs2), lower 32 bits |
| MULH   | R | 0110011 | 001 | 0000001 | rd = (rs1 × rs2), upper 32 bits, signed × signed |
| MULHSU | R | 0110011 | 010 | 0000001 | rd = (rs1 × rs2), upper 32 bits, signed × unsigned |
| MULHU  | R | 0110011 | 011 | 0000001 | rd = (rs1 × rs2), upper 32 bits, unsigned × unsigned |

### Division (Section 12.2)

| Instruction | Format | opcode  | funct3 | funct7  | Description |
|---|---|---|---|---|---|
| DIV    | R | 0110011 | 100 | 0000001 | rd = rs1 ÷ rs2 (signed) |
| DIVU   | R | 0110011 | 101 | 0000001 | rd = rs1 ÷ rs2 (unsigned) |
| REM    | R | 0110011 | 110 | 0000001 | rd = rs1 mod rs2 (signed remainder) |
| REMU   | R | 0110011 | 111 | 0000001 | rd = rs1 mod rs2 (unsigned remainder) |

## AXI4-Lite Interface Specification

### Channels

| Channel | Direction | Signals | Purpose |
|---|---|---|---|
| AW (Write Address) | Master → Slave | AWADDR[31:0], AWVALID, AWREADY | Write address |
| W (Write Data) | Master → Slave | WDATA[31:0], WSTRB[3:0], WVALID, WREADY | Write data + byte-enable strobes |
| B (Write Response) | Slave → Master | BRESP[1:0], BVALID, BREADY | Write acknowledgment |
| AR (Read Address) | Master → Slave | ARADDR[31:0], ARVALID, ARREADY | Read address |
| R (Read Data) | Slave → Master | RDATA[31:0], RRESP[1:0], RVALID, RREADY | Read data + status |

### Handshake Rule (applies to every channel)
A transfer occurs on a clock edge only when both VALID and READY are high simultaneously.
Once a sender asserts VALID, it must hold both VALID and the associated data/address steady
until READY is observed high — VALID must never be deasserted before the transfer completes.

### Our Core's Role
Our RISC-V core acts as the AXI4-Lite **Master** (it initiates reads/writes).
The memory model acts as the **Slave** (it responds to requests).

### Signal Details

**WSTRB (Write Strobes)** — a 4-bit signal, one bit per byte of WDATA (since WDATA is 32 bits = 4 bytes).
Each bit tells the slave whether to actually write that specific byte, or leave it unchanged.
Example: WSTRB = 4'b0001 means "only write byte 0 (the lowest byte), ignore the other 3."
This is what allows SB (store byte) and SH (store half-word) to work correctly even though
the bus always carries a full 32-bit word — the strobe tells memory which bytes actually matter.

**BRESP / RRESP (Response codes)** — 2-bit status codes returned by the slave, telling the
master whether the operation succeeded:

| Code | Meaning |
|---|---|
| 00 (OKAY) | Success |
| 01 (EXOKAY) | Exclusive access success (not used in this project) |
| 10 (SLVERR) | Slave error (the slave itself failed) |
| 11 (DECERR) | Decode error (address doesn't map to anything valid) |

For this project, we will primarily use OKAY (00) since our memory model is simple and
won't simulate real error conditions.

### Timing Diagram (described in words, since this is a text doc)

A single write transaction looks like this over time:
1. Master asserts AWVALID + AWADDR (address channel) and WVALID + WDATA + WSTRB (data channel) — these can happen in the same cycle or different cycles.
2. Master holds each channel's VALID + payload steady until that channel's READY is seen high.
3. Once both AW and W transfers complete, the slave asserts BVALID + BRESP to acknowledge.
4. Master asserts BREADY when it's ready to accept the response, completing the transaction.

A single read transaction is simpler — only 2 channels:
1. Master asserts ARVALID + ARADDR, holds until ARREADY is seen high.
2. Slave asserts RVALID + RDATA + RRESP, holds until RREADY is seen high from the master.
