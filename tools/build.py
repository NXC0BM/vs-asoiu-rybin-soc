from pathlib import Path
from assemble import assemble, write_hex
ROOT=Path(__file__).resolve().parents[1]
FIRMWARE=ROOT/"firmware"

def build(directory=FIRMWARE):
    directory.mkdir(parents=True,exist_ok=True)
    words=[]
    for line in (FIRMWARE/"search_manual.lst").read_text(encoding="ascii").splitlines():
        content=line.split(";")[0].split()
        if content:
            address,word=map(lambda x:int(x,16),content)
            if address!=len(words):
                raise ValueError("Non-contiguous manual ROM listing")
            words.append(word)
    assert words==assemble((FIRMWARE/"search.asm").read_text()), "Assembler differs from the manual ROM"
    write_hex(directory/"search_manual.hex",words)
    write_hex(directory/"search_asm.hex",assemble((FIRMWARE/"search.asm").read_text()))
    for name in ("rpn","pet"):
        write_hex(directory/f"{name}.hex",assemble((FIRMWARE/f"{name}.asm").read_text()))
    ram=[0]*256
    ram[:20]=list(b"0123456ABC0123ABCXYZ")
    ram[32:35]=list(b"ABC")
    write_hex(directory/"search_data.hex",ram,width=4,fill=0)
    return len(words)

if __name__=="__main__":
    print(f"PASS: {build()} manual instructions match assembler word for word")
