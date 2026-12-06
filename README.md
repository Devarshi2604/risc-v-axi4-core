# AXI4-Lite Integrated RV32IM RISC-V Core

**Student:** Devarshi Dave — 5th Semester, Electronics & VLSI Design
**Course:** B.Tech. EVD Individual Project (ED301)

## This Semester's Scope (Sem 5 / IP1)
- 5-stage RV32IM pipeline (RTL): all 37 RV32I + 8 M-extension instructions
- Hazard handling: forwarding, load-use stall, branch/jump flush
- AXI4-Lite read path: fetch master + ROM slave, verified standalone (full integration next)
- Hardware demo on the Digilent Nexys 4 DDR (see `docs/FPGA_DEMO.md`)

**Planned for IP2/IP3:** full AXI4-Lite integration, UVM verification, synthesis/STA, SCOAP analysis.

## Toolchain
- Editing: VS Code. Simulation: Icarus Verilog (Xcelium for UVM later)
- FPGA: Vivado, Nexys 4 DDR (XC7A100T)

## How to test
- Full-core regression (7 programs): `python tools/core_tests.py .`
- Single module: `iverilog -g2012 -o sim rtl/core/<module>.sv tb/<module>_tb.sv` then `vvp sim`
- What changed and why: `docs/CHANGES.md`

## Folder Structure
- `rtl/core/` — pipeline stage RTL
- `rtl/axi4lite/` — AXI4-Lite bus interface RTL
- `tb/` — testbenches
- `rtl/fpga/` — Nexys 4 DDR board wrapper
- `constraints/` — Vivado pin constraints
- `tools/` — mini assembler + full-core regression
- `docs/` — specifications, FPGA demo guide, change log
