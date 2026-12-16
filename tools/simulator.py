"""Compile and drive an Icarus simulation using a small line protocol."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
from build import ROOT, build

def executable(name):
    env=name.upper()
    path=os.environ.get(env) or shutil.which(name)
    if not path and os.name=="nt":
        candidate=ROOT/"runtime"/"iverilog"/"bin"/f"{name}.exe"
        if candidate.is_file():
            path=candidate
    if not path:
        raise RuntimeError(f"Install Icarus Verilog or set {env}.")
    return str(Path(path).resolve())

def compile_sim(directory, top, mode=None):
    iv=executable("iverilog")
    ivlib=os.environ.get("IVERILOG_LIB")
    if os.name=="nt" and not ivlib:
        adjacent=Path(iv).parent.parent/"lib"/"ivl"
        if adjacent.is_dir():
            ivlib=str(adjacent)
    src=directory/"rtl"
    shutil.copytree(ROOT/"rtl",src,dirs_exist_ok=True)
    tb=directory/f"{top}.v"
    shutil.copy2(ROOT/"tests"/f"{top}.v",tb)
    command=[iv]+(["-B",ivlib] if ivlib else [])
    command+=["-g2005","-Wall","-Wno-timescale","-Irtl","-s",top,"-o","sim.vvp"]
    if mode:
        if mode not in {"pet","rpn","search_manual","search_asm"}:
            raise ValueError("Unknown firmware")
        command += [f'-P{top}.ROM_FILE="{mode}.hex"']
    command += sorted(str(p.relative_to(directory)) for p in src.glob("*.v"))+[tb.name]
    subprocess.run(command,cwd=directory,check=True)
    return [executable("vvp"),"sim.vvp"]

class Session:
    def __init__(self, mode, trace=None):
        self.temp=tempfile.TemporaryDirectory(prefix="vs_soc_")
        self.cwd=Path(self.temp.name)
        self.trace=trace
        self.proc=None
        try:
            build(self.cwd)
            command=compile_sim(self.cwd,"bridge_tb",mode)
            self.proc=subprocess.Popen(command+(["+trace"] if trace else []),cwd=self.cwd,
                stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True,bufsize=1)
            for line in self.proc.stdout:
                if line.strip()=="READY":
                    return
            raise RuntimeError("The simulation exited before reaching READY")
        except Exception:
            self.close()
            raise

    def step(self, cycles=256, event=-1):
        self.proc.stdin.write(f"{cycles} {event}\n")
        self.proc.stdin.flush()
        for line in self.proc.stdout:
            if line.startswith("STATE "):
                stat,aux,pixels,pc,elapsed,halt,fault,ready=line.split()[1:]
                return dict(status=int(stat,16),aux=int(aux,16),pixels=pixels,pc=int(pc,16),
                    cycles=int(elapsed),halted=bool(int(halt)),fault=bool(int(fault)),ready=bool(int(ready)))
        raise RuntimeError("The simulation ended unexpectedly")

    def close(self):
        if self.proc:
            try:
                if self.proc.poll() is None:
                    self.proc.stdin.write("-1 -1\n")
                    self.proc.stdin.flush()
                    self.proc.wait(timeout=2)
            except (OSError,subprocess.TimeoutExpired):
                self.proc.kill()
                self.proc.wait()
            self.proc.stdin.close()
            self.proc.stdout.close()
            self.proc=None
        if self.trace and (self.cwd/"trace.vcd").is_file():
            shutil.copy2(self.cwd/"trace.vcd",self.trace)
        self.temp.cleanup()

    def __enter__(self):
        return self

    def __exit__(self,*args):
        self.close()

