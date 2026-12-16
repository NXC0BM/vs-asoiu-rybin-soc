"""Reproduce the FPGA resource and timing estimate for the pet firmware."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import sys
import os
from build import ROOT, build

def run(tool, options, directory, output):
    env_name=tool.upper().replace("-","_")
    exe=os.environ.get(env_name) or shutil.which(tool)
    if exe:
        command=[exe]
    else:
        package="yowasp_yosys" if tool=="yosys" else "yowasp_nextpnr_ice40"
        function="_run_yosys_argv" if tool=="yosys" else "_run_nextpnr_ice40_argv"
        command=[sys.executable,"-c",f"from {package} import {function}; {function}()"]
    with output.open("w",encoding="utf-8") as log:
        subprocess.run(command+options,cwd=directory,stdout=log,stderr=subprocess.STDOUT,check=True)

if __name__=="__main__":
    with tempfile.TemporaryDirectory(prefix="vs_synth_") as name:
        work=Path(name)
        build(work)
        shutil.copytree(ROOT/"rtl",work/"rtl")
        # Default test ROM name is the top-level parameter. Map it to the pet ROM.
        shutil.copy2(work/"pet.hex",work/"search_manual.hex")
        results=ROOT/"results"
        sources=" ".join("rtl/"+p.name for p in sorted((work/"rtl").glob("*.v")))
        script=f"read_verilog -Irtl {sources}; synth_ice40 -top soc_top -json soc.json; stat"
        run("yosys",["-p",script],work,results/"yosys.log")
        run("nextpnr-ice40",["--hx8k","--package","ct256","--json","soc.json","--asc","soc.asc",
            "--freq","12","--pcf-allow-unconstrained","--report","timing.json"],work,results/"nextpnr.log")
        shutil.copy2(work/"timing.json",results/"timing.json")
        print("PASS FPGA synthesis and place-and-route (iCE40 HX8K CT256)")
