from pathlib import Path
import random
import subprocess
import tempfile
from assemble import assemble, write_hex
from build import ROOT, build
from simulator import Session, compile_sim
import shutil

RESULTS=ROOT/"results"

def find(text, pattern):
    return next((i for i in range(18) if text[i:i+3]==pattern),0xffff)

def fixtures():
    pattern=b"ABC"
    cases=[(b"ABC"+b"0"*17,pattern),(b"0"*17+b"ABC",pattern),
           (b"A"*20,pattern),(b"ABCABC"+b"0"*14,pattern)]
    rng=random.Random(14)
    for i in range(100):
        text=bytearray(rng.randrange(256) for _ in range(20))
        pattern=bytes(rng.randrange(256) for _ in range(3))
        if i%2:
            index=rng.randrange(18)
            text[index:index+3]=pattern
        cases.append((bytes(text),pattern))
    return cases

def batch(top, trace=None, mode=None):
    with tempfile.TemporaryDirectory(prefix="vs_test_") as name:
        work=Path(name)
        build(work)
        cases=fixtures()
        if top=="search_tb":
            data=[str(len(cases))]+[" ".join(f"{n:04x}" for n in [find(t,p),*t,*p]) for t,p in cases]
            (work/"search_cases.txt").write_text("\n".join(data),encoding="ascii")
        elif top=="pipeline_tb":
            write_hex(work/"pipeline.hex",assemble("""
                LDI r1, 0x30
                JMP alias
            loop:
                ADD r3, r3, r2
                SUB r4, r4, r2
                BNE r4, r0, loop
                STORE r3, r1, 0
                LOAD r5, r1, 0
                ADD r5, r5, r5
                BEQ r0, r0, branch
            alias:
                LDI r2, 1
                LDI r3, 0
                LDI r4, 7
                JMP loop
                STORE r5, r1, 1
            branch:
                STORE r5, r1, 0
                STORE r5, r1, 0
                HALT
            """))
        cmd=compile_sim(work,top,mode)
        log=subprocess.check_output(cmd+(["+trace"] if trace else []),cwd=work,text=True)
        if trace:
            shutil.copy2(work/"search.vcd",trace)
        assert "PASS" in log, log
        return "\n".join(line for line in log.splitlines() if "$finish" not in line)

def verify_rpn():
    count=0
    with Session("rpn",RESULTS/"rpn.vcd") as sim:
        stack=[]
        def check(event,status,aux):
            nonlocal count
            row=sim.step(192,event)
            assert (row["status"],row["aux"],row["ready"],row["fault"])==(status&65535,aux,True,False),row
            count+=1
        check(-1,0,0)
        check(32768,0,257)
        for event in [7,3,32769,2,32768,32766,32768]:
            if event<32768:
                stack.append(event if event<16384 else event-32768)
            else:
                right=stack.pop()
                left=stack.pop()
                stack.append(left+right if event==32768 else left-right)
            check(event,stack[-1],len(stack))
        check(32770,0,0)
        for i in range(16):
            check(i,i,i+1)
        check(123,15,258)
        check(32770,0,0)
        check(16383,16383,1)
        check(16383,16383,2)
        check(32768,32766,1)
        check(2,2,2)
        check(32768,2,259)
        check(32769,32764,1)
        check(32771,32764,260)
    return count

def verify_pet():
    with Session("pet",RESULTS/"pet.vcd") as sim:
        init=sim.step(192)
        assert init["status"]==0x666 and int(init["pixels"],16)
        for button,expected in [(1,0x66f),(2,0x6ff),(3,0xfff)]:
            row=sim.step(192,button)
            assert row["status"]==expected and row["ready"]
        assert row["pixels"]!=init["pixels"]
        row=sim.step(8192)
        assert row["status"]==0xeee,row
    with Session("pet") as sim:
        row=sim.step(32*8192+192)
        assert row["status"]==0 and not row["fault"],row
        row=sim.step(192,2)
        assert row["status"]==0x0f0,row

def verify_assembler():
    assert assemble("entry: LDI r1,-1\nMOV r2,r1\nBEQ r2,r1,entry")[0:3]==[0x101fff,0x012100,0x142100]
    for line in ["LOAD r1,r2,8","JMP missing","LDI r16,0",".word __import__('os')","x: NOP\nx: HALT"]:
        try:
            assemble(line)
        except ValueError:
            continue
        raise AssertionError(f"Invalid source accepted: {line}")

if __name__=="__main__":
    RESULTS.mkdir(exist_ok=True)
    words=build()
    verify_assembler()
    logs=[f"PASS assembler: {words} manual words identical, invalid operands rejected",
          batch("alu_tb"),batch("pipeline_tb"),batch("search_tb",RESULTS/"search.vcd")]
    compiled=batch("search_tb",mode="search_asm")
    logs.append("Compiled ROM: "+compiled.splitlines()[-1])
    logs.append(f"PASS RPN: {verify_rpn()} snapshots incl. underflow, overflow and clear")
    verify_pet()
    logs.append("PASS Pet: 3 actions, timer, animation, saturation and 32 sustained timer ticks")
    result="\n".join(logs)+"\n"
    (RESULTS/"verification.txt").write_text(result,encoding="utf-8")
    print(result,end="")
