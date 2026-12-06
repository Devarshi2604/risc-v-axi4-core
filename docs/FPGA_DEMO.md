# Hardware demo on the Nexys 4 DDR

## Files that go on the board

| File | What it is |
|---|---|
| `rtl/core/*.sv` (10 files) | The processor (all stages, pipeline registers, hazard unit, `core_top.sv`) |
| `rtl/fpga/fpga_top.sv` | Board wrapper: slow/step clock, button debounce, 7-segment driver, LEDs |
| `constraints/nexys4ddr.xdc` | Pin numbers for the Nexys 4 DDR |

Do **not** add anything from `tb/` to the Vivado design sources (those are testbenches).

## Vivado steps (about 15 minutes, most of it waiting)

1. **Create Project** → Next → name it `riscv_demo` → **RTL Project** (leave "Do not specify sources" unticked) → Next.
2. **Add Sources** → *Add Files* → select all 10 files in `rtl\core\` and `rtl\fpga\fpga_top.sv`. Make sure *Copy sources into project* is **unticked**, so edits stay in your repo. Next.
3. **Add Constraints** → *Add Files* → `constraints\nexys4ddr.xdc` → Next.
4. **Default Part** → *Parts* tab → search **`xc7a100tcsg324-1`** → select it → Next → Finish.
   (Or use the *Boards* tab and pick *Nexys4 DDR*, if the Digilent board files are installed.)
5. In the *Sources* window, right-click **fpga_top** → **Set as Top** (it should be shown in bold).
6. Left panel → **Generate Bitstream** → Yes to run synthesis and implementation. Wait 5–10 minutes.
7. When it finishes, pick **Open Hardware Manager** → *Open Target* → *Auto Connect* (board plugged in by USB and switched ON).
8. **Program Device** → the `.bit` file is filled in automatically → **Program**.
9. Press the red **CPU RESET** button once.

**For the poster:** after step 6, open *Reports → Report Utilization* and *Report Timing Summary*, and take a screenshot of each.
Note the LUT and flip-flop counts. Timing will say some paths are *unconstrained*. That's expected, because the core deliberately runs on a slow demo clock.

## Board controls

| Control | Function |
|---|---|
| **CPU RESET** (red) | Restart the program from address 0 |
| **BTNC** (centre) | Step: one clock cycle per press |
| **SW15** up | Auto-run, about 3 instructions per second |
| **SW15 + SW14** up | Fast run: the program finishes instantly |
| **SW4–SW0** | Register number to show (binary, e.g. `00111` = x7) |
| **SW5** up | Show the PC instead of a register |
| 7-segment | Selected value in hex (8 digits) |
| LED7–LED0 | Instruction number (PC ÷ 4) |
| LED8 | Blinks on every core clock |
| LED13 | Branch/jump taken (pipeline flushed) |
| LED14 | Forwarding in use |
| LED15 | Load-use stall |

## The demo program (already inside `if_stage.sv`)

| Addr | Instruction | Result | Shows |
|---|---|---|---|
| 0 | `addi x1, x0, 5` | x1 = 5 | |
| 4 | `addi x2, x0, 7` | x2 = 7 | |
| 8 | `add x3, x1, x2` | x3 = 0x0C | forwarding (LED14) |
| 12 | `mul x4, x3, x2` | x4 = 0x54 | M extension + forwarding |
| 16 | `sub x5, x4, x1` | x5 = 0x4F | |
| 20 | `sw x5, 0(x0)` | mem[0] = 0x4F | store |
| 24 | `lw x6, 0(x0)` | x6 = 0x4F | load |
| 28 | `add x7, x6, x6` | x7 = 0x9E | **load-use stall (LED15)** |
| 32 | `addi x8, x0, 1` | | |
| 36 | `addi x9, x0, 5` | | |
| 40 | `loop: mul x8, x8, x9` | | |
| 44 | `addi x9, x9, -1` | | |
| 48 | `bne x9, x0, loop` | x8 = **0x78 (5! = 120)** | branch flush (LED13) |
| 52 | `addi x10, x0, 1` | x10 = 1 | "done" flag |
| 56 | `jal x0, 56` | — | halt (jumps to itself) |

At the halt the PC LEDs flicker between 14, 15 and 16, and LED13 stays on. This is correct: the jump keeps fetching ahead and flushing.

## 60-second demo script

1. "This is my 5-stage pipelined RISC-V processor, designed in SystemVerilog, running on a Xilinx Artix-7 FPGA."
2. Press **RESET**. Set SW4–0 to `00011` (x3). Press **BTNC** slowly and watch the PC LEDs count. When x3 shows `0000000C`, say: *"ADD needed x1 and x2 before they were written back. The forwarding unit passed them straight from the pipeline; that's LED14."*
3. Keep stepping to the `lw`/`add` pair and point at **LED15**: *"The add needs data the load hasn't read yet. Forwarding can't help, so the hazard unit freezes the pipeline for one cycle."* Show x7 = `0000009E`.
4. Flip **SW15** up (auto-run). The loop computes 5 factorial. *"Every time the branch is taken, the two wrongly fetched instructions are flushed; that's LED13."* Set SW to `01000` (x8) and show `00000078` = 120.
5. Close: *"Each module was tested on its own, then the full core with 7 self-checking programs. Those tests caught 5 real bugs, which I fixed before putting it on the board."*

## If something goes wrong

| Symptom | Fix |
|---|---|
| Display shows all `0` or random values | Press **CPU RESET**, then step again. |
| Nothing happens on BTNC | SW15 must be **down** for step mode. |
| "fpga_top not found" / wrong top | Sources → right-click `fpga_top` → *Set as Top*. |
| Error about a missing `core_top` port | Make sure the **updated** `core_top.sv` / `id_stage.sv` from this folder are the ones added. |
| Hardware Manager finds no device | Board power switch ON, use the USB port labelled PROG/UART, try another cable. |
| Board completely fails | Run the simulation backup (below) and show the output. |

## Backup: show it in simulation (laptop, no board)

```powershell
$rtl = Get-ChildItem rtl\core\*.sv | ForEach-Object { $_.FullName }
iverilog -g2012 -o core_sim $rtl tb\core_top_tb.sv
vvp core_sim
```
This prints every register write-back of the demo program in order. To run the full regression (needs Python):
```powershell
python tools\core_tests.py .
```
