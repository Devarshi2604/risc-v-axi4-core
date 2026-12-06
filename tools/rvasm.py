"""Tiny RV32IM assembler for test programs (subset used in tests/demo).
Usage as module: assemble(lines) -> list of (word, text)."""
import re

R = {f"x{i}": i for i in range(32)}
OPS_R = {  # name: (funct7, funct3)
    "add": (0x00, 0), "sub": (0x20, 0), "sll": (0x00, 1), "slt": (0x00, 2), "sltu": (0x00, 3),
    "xor": (0x00, 4), "srl": (0x00, 5), "sra": (0x20, 5), "or": (0x00, 6), "and": (0x00, 7),
    "mul": (0x01, 0), "mulh": (0x01, 1), "mulhsu": (0x01, 2), "mulhu": (0x01, 3),
    "div": (0x01, 4), "divu": (0x01, 5), "rem": (0x01, 6), "remu": (0x01, 7)}
OPS_I = {"addi": 0, "slti": 2, "sltiu": 3, "xori": 4, "ori": 6, "andi": 7}
OPS_SH = {"slli": (0x00, 1), "srli": (0x00, 5), "srai": (0x20, 5)}
OPS_L = {"lb": 0, "lh": 1, "lw": 2, "lbu": 4, "lhu": 5}
OPS_S = {"sb": 0, "sh": 1, "sw": 2}
OPS_B = {"beq": 0, "bne": 1, "blt": 4, "bge": 5, "bltu": 6, "bgeu": 7}


def _imm(s, labels, pc):
    s = s.strip()
    if s in labels:
        return labels[s] - pc
    return int(s, 0)


def assemble(lines):
    prog, labels, pc = [], {}, 0
    for ln in lines:
        ln = ln.split("#")[0].strip()
        if not ln:
            continue
        if ":" in ln:
            lab, ln = ln.split(":", 1)
            labels[lab.strip()] = pc
            ln = ln.strip()
            if not ln:
                continue
        prog.append((pc, ln))
        pc += 4
    out = []
    for pc, ln in prog:
        op, *rest = ln.replace(",", " ").split()
        a = rest
        if op == "nop":
            w = 0x13
        elif op in OPS_R:
            f7, f3 = OPS_R[op]
            w = (f7 << 25) | (R[a[2]] << 20) | (R[a[1]] << 15) | (f3 << 12) | (R[a[0]] << 7) | 0x33
        elif op in OPS_I:
            i = _imm(a[2], labels, pc) & 0xFFF
            w = (i << 20) | (R[a[1]] << 15) | (OPS_I[op] << 12) | (R[a[0]] << 7) | 0x13
        elif op in OPS_SH:
            f7, f3 = OPS_SH[op]
            w = (f7 << 25) | ((int(a[2], 0) & 31) << 20) | (R[a[1]] << 15) | (f3 << 12) | (R[a[0]] << 7) | 0x13
        elif op in OPS_L or op in OPS_S or op == "jalr":
            m = re.match(r"(-?\w+)\((x\d+)\)", a[1])
            i, rs1 = int(m.group(1), 0), R[m.group(2)]
            if op in OPS_L:
                w = ((i & 0xFFF) << 20) | (rs1 << 15) | (OPS_L[op] << 12) | (R[a[0]] << 7) | 0x03
            elif op == "jalr":
                w = ((i & 0xFFF) << 20) | (rs1 << 15) | (0 << 12) | (R[a[0]] << 7) | 0x67
            else:
                i &= 0xFFF
                w = ((i >> 5) << 25) | (R[a[0]] << 20) | (rs1 << 15) | (OPS_S[op] << 12) | ((i & 31) << 7) | 0x23
        elif op in OPS_B:
            i = _imm(a[2], labels, pc) & 0x1FFF
            w = (((i >> 12) & 1) << 31) | (((i >> 5) & 0x3F) << 25) | (R[a[1]] << 20) | (R[a[0]] << 15) | \
                (OPS_B[op] << 12) | (((i >> 1) & 0xF) << 8) | (((i >> 11) & 1) << 7) | 0x63
        elif op == "jal":
            i = _imm(a[1], labels, pc) & 0x1FFFFF
            w = (((i >> 20) & 1) << 31) | (((i >> 1) & 0x3FF) << 21) | (((i >> 11) & 1) << 20) | \
                (((i >> 12) & 0xFF) << 12) | (R[a[0]] << 7) | 0x6F
        elif op in ("lui", "auipc"):
            w = ((int(a[1], 0) & 0xFFFFF) << 12) | (R[a[0]] << 7) | (0x37 if op == "lui" else 0x17)
        else:
            raise ValueError(ln)
        out.append((w, ln))
    return out


if __name__ == "__main__":
    # sanity check against encodings used in the student's own test program
    for ln, exp in [("addi x1, x0, 5", 0x00500093), ("beq x1, x2, 12", 0x00208663), ("jal x6, 8", 0x0080036F),
                    ("addi x3, x0, 99", 0x06300193)]:
        w = assemble([ln])[0][0]
        print(f"{ln:22s} {w:08x} {'OK' if w == exp else 'MISMATCH ' + hex(exp)}")
