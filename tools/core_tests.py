"""Generate and run self-checking full-core tests with Icarus Verilog.
Usage: python3 core_tests.py <repo_dir>   (prints a PASS/FAIL line per test)"""
import os, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(__file__))
from rvasm import assemble

M32 = 0xFFFFFFFF
TESTS = {
    "demo_program": ("""
        addi x1, x0, 5
        addi x2, x0, 7
        add  x3, x1, x2      # forwarding EX/MEM + MEM/WB
        mul  x4, x3, x2      # M extension
        sub  x5, x4, x1
        sw   x5, 0(x0)
        lw   x6, 0(x0)
        add  x7, x6, x6      # load-use stall
        addi x8, x0, 1
        addi x9, x0, 5
    loop:
        mul  x8, x8, x9      # 5! = 120
        addi x9, x9, -1
        bne  x9, x0, loop    # taken branch -> flush
        addi x10, x0, 1      # done flag
    halt:
        jal  x0, halt
    """, {1: 5, 2: 7, 3: 12, 4: 84, 5: 79, 6: 79, 7: 158, 8: 120, 9: 0, 10: 1}),
    "load_use_stall": ("""
        addi x1, x0, 64
        addi x2, x0, 33
        sw   x2, 4(x1)
        lw   x3, 4(x1)       # base register x1 != x3
        add  x4, x3, x3      # must stall one cycle
        lw   x5, 4(x1)
        addi x6, x5, 1       # stall on I-type consumer
    """, {3: 33, 4: 66, 5: 33, 6: 34}),
    "regfile_distance3": ("""
        addi x1, x0, 10
        nop
        nop
        add  x2, x1, x1      # x1 written back in the same cycle it is read
    """, {1: 10, 2: 20}),
    "addi_large_imm": ("""
        addi x1, x0, 32      # imm bits [31:25] = 0000001 (looks like MUL)
        addi x2, x0, 1025    # imm bits [31:25] = 0100000 (looks like SUB)
        xori x3, x0, 40
        slli x4, x1, 2
        srai x5, x0, 3
    """, {1: 32, 2: 1025, 3: 40, 4: 128, 5: 0}),
    "branches_jumps": ("""
        addi x1, x0, 5
        addi x2, x0, 5
        beq  x1, x2, t1
        addi x3, x0, 99
    t1: addi x5, x0, 7
        jal  x6, t2
        addi x7, x0, 99
    t2: addi x8, x0, 9
        addi x11, x0, -3
        blt  x11, x1, t3     # signed: taken
        addi x12, x0, 99
    t3: bltu x11, x1, t4     # unsigned: 0xFFFFFFFD > 5, not taken
        addi x13, x0, 1
    t4: auipc x14, 1
        lui  x15, 0x12345
        jalr x16, 80(x0)     # jump to address 80
        addi x17, x0, 99
        addi x17, x0, 99
        addi x17, x0, 99
        addi x18, x0, 2      # address 76 - skipped
        addi x19, x0, 3      # address 80 - target
    """, {3: 0, 5: 7, 6: 24, 7: 0, 8: 9, 12: 0, 13: 1, 14: 52 + 4096, 15: 0x12345000,
          16: 64, 17: 0, 18: 0, 19: 3}),
    "muldiv": ("""
        addi x1, x0, -20
        addi x2, x0, 6
        mul  x3, x1, x2
        div  x4, x1, x2
        rem  x5, x1, x2
        divu x6, x2, x2
        div  x7, x1, x0      # divide by zero -> -1
        rem  x8, x1, x0      # remainder by zero -> dividend
        mulh   x9, x1, x2    # high word, signed x signed
        mulhu  x10, x1, x2   # high word, unsigned x unsigned
        mulhsu x11, x1, x2   # high word, signed x unsigned
        remu   x12, x1, x2
        divu   x13, x1, x2
    """, {9: M32, 10: 5, 11: M32, 12: (0xFFFFFFEC % 6), 13: (0xFFFFFFEC // 6), 3: (-120) & M32, 4: (-3) & M32, 5: (-2) & M32, 6: 1, 7: M32, 8: (-20) & M32}),
    "byte_half_loads": ("""
        addi x1, x0, -128
        sb   x1, 8(x0)
        lb   x2, 8(x0)
        lbu  x3, 8(x0)
        lui  x4, 0x8
        addi x4, x4, 1       # 0x8001
        sh   x4, 12(x0)
        lh   x5, 12(x0)
        lhu  x6, 12(x0)
    """, {2: (-128) & M32, 3: 128, 5: 0xFFFF8001, 6: 0x8001}),
}

TB = """module core_auto_tb;
    logic clk = 0, rst;
    core_top dut (.clk(clk), .rst(rst));
    always #5 clk = ~clk;
    integer errors = 0;
    task chk(input integer r, input [31:0] exp);
        if (dut.u_id.regfile[r] !== exp) begin
            errors = errors + 1;
            $display("    x%0d expected 0x%08h got 0x%08h", r, exp, dut.u_id.regfile[r]);
        end
    endtask
    initial begin
        rst = 1;
        #1;
        for (int i = 0; i < 64; i++) dut.u_if.instr_mem[i] = 32'h00000013;
%PROG%
        #11 rst = 0;
        repeat (%CYCLES%) @(posedge clk);
        #1;
%CHECKS%
        if (errors == 0) $display("PASS"); else $display("FAIL (%0d wrong)", errors);
        $finish;
    end
endmodule
"""


def run(repo, name, src, exp, cycles=200):
    words = assemble(src.strip().splitlines() + ["__end: jal x0, __end"])
    prog = "\n".join(f"        dut.u_if.instr_mem[{i}] = 32'h{w:08x}; // {t}" for i, (w, t) in enumerate(words))
    # registers that should stay untouched are 0 only if never written; initialise all to 0 for checking
    init = "\n".join(f"        dut.u_id.regfile[{r}] = 0;" for r in range(1, 32))
    checks = "\n".join(f"        chk({r}, 32'h{v & M32:08x});" for r, v in exp.items())
    tb = TB.replace("%PROG%", prog + "\n" + init).replace("%CYCLES%", str(cycles)).replace("%CHECKS%", checks)
    d = os.path.join(tempfile.gettempdir(), "coretests"); os.makedirs(d, exist_ok=True)
    tbf = os.path.join(d, name + "_tb.sv"); exe = os.path.join(d, name)
    open(tbf, "w").write(tb)
    core = os.path.join(repo, "rtl", "core")
    rtl = [os.path.join(core, f) for f in sorted(os.listdir(core)) if f.endswith(".sv")]
    c = subprocess.run(["iverilog", "-g2012", "-o", exe, *rtl, tbf], capture_output=True, text=True)
    errs = [l for l in c.stderr.splitlines() if "sorry" not in l]
    if c.returncode:
        return name, "COMPILE ERROR\n" + "\n".join(errs)
    r = subprocess.run(["vvp", exe], capture_output=True, text=True).stdout
    return name, "\n".join(l for l in r.splitlines() if "finish" not in l)


if __name__ == "__main__":
    repo = sys.argv[1]
    only = sys.argv[2:] or TESTS
    for n in only:
        name, res = run(repo, n, *TESTS[n])
        print(f"{name:20s} {res}")
