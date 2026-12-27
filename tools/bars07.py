"""Generate an original SMS test ROM for the EverSystem cartridge and simulator."""
from pathlib import Path
import sys
rom=bytearray([0xf3,0x31,0xf0,0xdf])
def out(port,val):
    rom.extend([0x3e,val,0xd3,port])
def command(n):
    out(0xbf,n&255)
    out(0xbf,n>>8)
def data(seq):
    for byte in seq: out(0xbe,byte)
def reg(n,value): command(0x8000+n*256+value)
reg(0,4)
reg(1,0x80)
reg(2,0x0e)
reg(5,0x7e)
reg(7,9)
reg(8,0)
reg(9,0)
command(0x7f00)
data([0xd0])
command(0xc000)
# Black, white, yellow, cyan, green, magenta, red, blue, black and the teal border.
pal=[0,63,15,60,12,51,3,48,0,41,1,2,3,21,42,63]
data(pal+pal)
command(0x4000)
for i in range(16):
    data([255 if i&(1<<p) else 0 for p in range(4)]*8)
command(0x7800)
for y in range(24):
    for x in range(32):
        tile=x//4+1 if y<20 else [0,13,14,15][x//8]
        data([tile,8 if 10<=y<20 else 0])
reg(1,0xc0)
rom.extend([0x18,0xfe])
assert len(rom)<32768
Path(sys.argv[1]).write_bytes(rom.ljust(32768,b'\xff'))
