"""Make a separate EverSystem file from a standard, linear SG-1000 dump."""
from pathlib import Path
import argparse
p=argparse.ArgumentParser(description=__doc__)
p.add_argument("game", type=Path)
p.add_argument("output",type=Path,nargs="?")
a=p.parse_args()
data=a.game.read_bytes()
if not 0<len(data)<=49152: p.error("requires a 1-48 KiB linear cartridge")
dest=a.output or a.game.with_suffix(".smg")
with dest.open("xb") as f:
    f.write(data.ljust(65520,b"\xff")+b"EVERSYSTEM-SG100")
