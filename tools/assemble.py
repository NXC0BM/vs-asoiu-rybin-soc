"""Two-pass assembler for the 24-bit course CPU. No evaluation of Python code."""
import argparse
import ast
import operator
import re
from pathlib import Path

ALU = dict(ADD=1, SUB=2, AND=3, OR=4, XOR=5, NOT=6, SHL=7, SHR=8, SLT=9, STAT_DECAY=23)
SYM = r"[A-Za-z_][A-Za-z_0-9]*"
BINARY = {ast.Add: operator.add, ast.Sub: operator.sub, ast.BitOr: operator.or_, ast.BitAnd: operator.and_}
UNARY = {ast.UAdd: operator.pos, ast.USub: operator.neg, ast.Invert: operator.invert}

def expression(raw, symbols):
    def visit(node):
        if isinstance(node, ast.Constant) and type(node.value) is int:
            return node.value
        if isinstance(node, ast.Name):
            return symbols[node.id]
        if isinstance(node, ast.BinOp) and type(node.op) in BINARY:
            return BINARY[type(node.op)](visit(node.left), visit(node.right))
        if isinstance(node, ast.UnaryOp) and type(node.op) in UNARY:
            return UNARY[type(node.op)](visit(node.operand))
        raise ValueError(f"unsupported expression: {raw}")
    return visit(ast.parse(raw, mode="eval").body)

def bounded(value, lo, hi, name):
    if not lo <= value <= hi:
        raise ValueError(f"{name} must be in [{lo}, {hi}]: {value}")
    return value

def register(raw):
    if not re.fullmatch(r"[rR](?:[0-9]|1[0-5])", raw):
        raise ValueError(f"invalid register: {raw}")
    return int(raw[1:])

def assemble(source):
    symbols, pending = {}, []
    for lineno, line in enumerate(source.splitlines(), 1):
        line = line.split(";", 1)[0].split("#", 1)[0].strip()
        if not line:
            continue
        try:
            if ":" in line:
                label, line = (s.strip() for s in line.split(":", 1))
                if not re.fullmatch(SYM, label) or label in symbols:
                    raise ValueError(f"invalid or duplicate label: {label}")
                symbols[label] = len(pending)
            if not line:
                continue
            fields = line.split(maxsplit=1)
            op = fields[0].upper()
            args = [x.strip() for x in fields[1].split(",")] if len(fields) == 2 else []
            if op == ".EQU":
                name, value = args
                if not re.fullmatch(SYM, name) or name in symbols:
                    raise ValueError(f"invalid or duplicate constant: {name}")
                symbols[name] = expression(value, symbols)
            else:
                pending.append((lineno, op, args))
        except (ValueError, KeyError, SyntaxError) as exc:
            raise ValueError(f"line {lineno}: {exc}") from exc
    if len(pending) > 256:
        raise ValueError("ROM capacity is 256 instructions")
    result = []
    for lineno, op, args in pending:
        try:
            def value(raw, lo, hi):
                return bounded(expression(raw, symbols), lo, hi, raw)
            if op in ALU:
                rd, ra = map(register, args[:2])
                if op == "NOT":
                    if len(args) != 2:
                        raise ValueError("NOT takes two operands")
                    rb = 0
                else:
                    _, _, raw = args
                    rb = register(raw)
                word = ALU[op]<<16 | rd<<12 | ra<<8 | rb<<4
            elif op == "MOV":
                rd, ra = map(register, args)
                word = 1<<16 | rd<<12 | ra<<8
            elif op == "LDI":
                rd, imm = args
                word = 16<<16 | register(rd)<<12 | (value(imm, -2048, 2047)&0xfff)
            elif op in ("LOAD", "STORE"):
                reg, base, offset = args
                r, a = register(reg), register(base)
                word = (17 if op=="LOAD" else 18)<<16 | a<<8 | (r<<12 if op=="LOAD" else r<<4) | (value(offset,-8,7)&15)
            elif op in ("BEQ", "BNE"):
                ra, rb, label = args
                word = (20 if op=="BEQ" else 21)<<16 | register(ra)<<12 | register(rb)<<8 | value(label,0,255)
            elif op in ("JMP", ".WORD"):
                (arg,) = args
                word = 19<<16 | value(arg,0,255) if op=="JMP" else value(arg,0,0xffffff)
            elif op in ("NOP","HALT") and not args:
                word = (0 if op=="NOP" else 22)<<16
            else:
                raise ValueError(f"invalid instruction or operands: {op}")
            result.append(word)
        except (ValueError, KeyError, SyntaxError, IndexError) as exc:
            raise ValueError(f"line {lineno}: {exc}") from exc
    return result

def write_hex(path, words, width=6, fill=0x160000):
    if len(words)>256:
        raise ValueError("memory capacity is 256 words")
    path.write_text("".join(f"{word:0{width}x}\n" for word in list(words)+[fill]*(256-len(words))), encoding="ascii")

if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source",type=Path)
    parser.add_argument("output",type=Path)
    args=parser.parse_args()
    try:
        write_hex(args.output,assemble(args.source.read_text(encoding="utf-8-sig")))
    except (ValueError,OSError) as exc:
        parser.exit(1,f"{exc}\n")
