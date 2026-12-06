# Changes made before the hardware demo (6 Dec 2026)

A new full-core regression (`tools/core_tests.py`) runs 7 self-checking programs on `core_top`.
On the original code **5 of 7 failed**. Each failure traced to one of the bugs below.
After the fixes, **all 7 pass**, along with every unit testbench.

## Bugs found and fixed

### 1. Load-use stall compared the wrong register (`hazard_unit.sv`, `core_top.sv`)
- **Was:** stall if the load's **rs1** (its base address register) matched the next instruction's sources.
- **Should be:** stall if the load's **rd** (the register it is loading *into*) matches.
- **Effect:** `lw x6,0(x0)` followed by `add x7,x6,x6` did not stall, so x7 got the wrong value.
  It could also stall for no reason when the base register happened to match.
- **Fix:** new `id_ex_rd` input on the hazard unit, with `rd != x0` also checked. Added Test 6 (no false stall) to `hazard_unit_tb.sv`.

### 2. Register file read/write in the same cycle (`id_stage.sv`)
- When an instruction in WB writes a register in the same cycle that a later instruction in ID reads it
  (3 instructions apart), ID read the **old** value. Forwarding can't cover this, because by the next cycle the producer has left the pipeline.
- **Fix:** write-through bypass: if `wb_we && wb_rd == rs1/rs2`, ID uses `wb_data` directly.

### 3. I-type instructions decoded as MUL/SUB (`ex_stage.sv`)
- `funct7` only exists in R-type. For I-type, those bits are part of the immediate.
- `addi x1, x0, 32` has immediate bits `0000001…`, so it was executed as **MUL**.
  `addi x2, x0, 1025` looked like `0100000…`, so it was executed as **SUB**.
- **Fix:** `is_muldiv` requires opcode `0110011`. `is_alt` (SUB/SRA) requires R-type, or SRAI (`funct3 = 101`).

### 4. Signed DIV/REM gave unsigned results (`ex_stage.sv`)
- In `cond ? 32'hFFFFFFFF : $signed(a)/$signed(b)`, Verilog treats the whole expression as
  unsigned because one branch is unsigned, so `-20 / 6` gave `0x2AAAAAA7` instead of `-3`.
- **Fix:** compute the quotient and remainder in separate `logic signed` variables. Also handles the overflow case
  (`-2^31 / -1`) as the RISC-V spec requires.
- **Also added:** MULH, MULHSU, MULHU (previously returned 0), so all 8 M-extension instructions now work.

### 5. ID/EX register: async reset mixed with sync flush (`id_ex_reg.sv`)
- `always_ff @(posedge clk or posedge rst) if (rst || flush)` simulates correctly, but synthesis
  can't build it (flush would act as an asynchronous clear). Yosys refused to synthesize it.
- **Fix:** separate `if (rst) … else if (flush) …` branches with the same values.

## Additions
- `core_top.sv`: debug outputs (`dbg_reg_addr/data`, `dbg_pc`, `dbg_stall`, `dbg_forward`, `dbg_flush`) for the board.
  `id_stage.sv`: debug read port for the register file.
- `if_stage.sv`: instruction memory now holds the demo program (see `docs/FPGA_DEMO.md`).
- `rtl/fpga/fpga_top.sv`: Nexys 4 DDR wrapper. `constraints/nexys4ddr.xdc`: pin constraints.
- `tb/fpga_top_tb.sv`: board-level test (step mode, run mode, reads the 7-segment display for x0–x10).
- `tools/rvasm.py`: tiny RV32IM assembler. `tools/core_tests.py`: full-core self-checking regression.
- `tb/core_top_tb.sv`: runs 80 cycles so the whole demo program completes.

## Verification status
| Test | Result |
|---|---|
| Unit testbenches (IF, ID, EX, MEM, hazard ×6, 4 pipeline regs) | all pass |
| Full-core regression: demo, load-use, distance-3, large immediates, branches/jumps, mul/div, byte/half loads | **7 / 7 pass** |
| AXI4-Lite fetch master + ROM slave (5 reads, handshake monitor) | 0 protocol violations, 0 data errors |
| Board top (`fpga_top_tb.sv`) | all pass |
| Yosys synthesis for Xilinx 7-series | clean (~9.9k LUTs, ~2.5k FFs, 15 DSP estimate) |
