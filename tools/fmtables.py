# Writes rtl/fm_tables.svh: the chip's log-sine and power tables, from their formulas, and its fixed instruments.
from math import log2,sin,pi
real="""00 00 00 00 00 00 00 00|71 61 1e 17 d0 78 00 17|13 41 1a 0d d8 f7 23 13|13 01 99 00 f2 c4 11 23|31 61 0e 07 a8 64 70 27|32 21 1e 06 e0 76 00 28|31 22 16 05 e0 71 00 18|21 61 1d 07 82 81 10 07
23 21 2d 14 a2 72 00 07|61 61 1b 06 64 65 10 17|41 61 0b 18 85 f7 71 07|13 01 83 11 fa e4 10 04|17 c1 24 07 f8 f8 22 12|61 50 0c 05 c2 f5 20 42|01 01 55 03 c9 95 03 02|61 41 89 03 f1 e4 40 13
01 01 18 0f df f8 6a 6d|01 01 00 00 c8 d8 a7 48|05 01 00 00 f8 aa 59 55"""
o=["// Made by tools/fmtables.py"]
def table(name,s):
    o.append(f"function [63:0] {name}(input [4:0] n); case(n)")
    for i,l in enumerate(s.replace('\n','|').split('|')): o.append(f"    {i}:{name}=64'h{l.replace(' ','')};")
    o.append("    default:"+name+"=0; endcase endfunction")
table('patch',real)
o.append("function [11:0] logsin(input [7:0] n); case(n)")
for i in range(256): o.append(f"    {i}:logsin={round(-log2(sin((i+.5)*pi/512))*256)};")
o.append("    endcase endfunction\nfunction [9:0] power(input [7:0] n); case(n)")
for i in range(256): o.append(f"    {i}:power={round((2**((255-i)/256)-1)*1024)};")
o.append("    endcase endfunction")
open('rtl/fm_tables.svh','w',newline='\n').write('\n'.join(o)+'\n')
import sys
if len(sys.argv)>1: open(sys.argv[1],'wb').write(bytes.fromhex(real.replace('|',' ').replace('\n',' '))[8:])  # for MAME, which wants it as a file
