# Makes private/roms/fmN.sms: Z80 programs that play fixed register writes, for comparing the FM chip with MAME's.
import random
def rom(name,script):
    code=bytes.fromhex('f331f0df3e01d3f2214000')
    #  0b: ld a,(hl);inc hl;cp ff;jr z,$;cp 80;jr z,delay;out(f0),a;nop*4;ld a,(hl);inc hl;out(f1),a;ld b,10;djnz $;jr loop
    code+=bytes.fromhex('7e23feff28fefe802810 d3f000000000 7e23d3f1060a10fe18e6'.replace(' ',''))
    #  delay: ld c,(hl);inc hl; l1: ld b,0;djnz $;dec c;jr nz,l1;jr loop
    code+=bytes.fromhex('4e23060010fe0d20f918db')
    b=bytearray(32768); b[:len(code)]=code; assert len(code)<=0x40; t=bytearray()
    for x in script:
        if x[0]=='w':
            n=x[1]
            while n>0: t+=bytes([0x80,min(n,255)]); n-=255
        else: t+=bytes(x)
    t+=b'\xff'; b[0x40:0x40+len(t)]=t; open(f'private/roms/{name}.sms','wb').write(b); print(name,len(t),code.hex())
def note(ch,inst,vol,block,f,on=1,sus=0): return [(0x10+ch,f&255),(0x30+ch,inst<<4|vol),(0x20+ch,sus<<5|on<<4|block<<1|f>>8)]
clear=[(r,0) for r in list(range(8))+[14]+list(range(0x10,0x19))+list(range(0x20,0x29))+list(range(0x30,0x39))]
s=clear[:]
for i in range(1,16): s+=note(0,i,0,4,0x120+i*7)+[('w',160),(0x20,4<<1|1),('w',60)]
rom('fma',s)
random.seed(5); s=clear[:]
for i in range(26):                             # made-up instruments
    s+=[(r,random.randrange(256)) for r in range(8)]+[(0,random.choice([0x21,0x61,0xa1,0xe2,0x31])),(1,random.choice([0x21,0x61,0xa1,0xf1])),(3,random.randrange(256)),(5,0xf0|random.randrange(16))]
    s+=note(0,0,random.randrange(6),random.randrange(1,8),random.randrange(0x80,0x200),1,random.randrange(2))+[('w',90),(0x20,8),('w',40)]
rom('fmb',s)
s=clear[:]+[(0x16,0x20),(0x17,0x50),(0x18,0xc0),(0x26,5),(0x27,5),(0x28,1),(0x36,0),(0x37,0),(0x38,0),(14,0x20)]
for bit in (16,8,4,2,1,31): s+=[(14,0x20|bit),('w',200),(14,0x20),('w',40)]
rom('fmc',s)
s=clear[:]
for ch in range(9): s+=note(ch,ch+1,2,3+ch%3,0x100+ch*13)+[('w',60)]
s+=[('w',250)]; rom('fmd',s)
s=clear[:]
U=lambda *b:list(enumerate(b))
for b in ([0x21,0x21,0x3f,0x00,0xf0,0xf0,0x0f,0x0f],[0x21,0x21,0x1e,0x00,0xf0,0xf0,0x0f,0x0f],[0x21,0x21,0x1e,0x07,0xf0,0xf0,0x0f,0x0f],[0x21,0x21,0x1e,0x10,0xf0,0xf0,0x0f,0x0f],
          [0x61,0x61,0x1e,0x00,0xf0,0xf0,0x0f,0x0f],[0x71,0x61,0x1e,0x17,0xd0,0x78,0x0f,0x1f],[0x33,0xa1,0x4e,0x9d,0x94,0xc6,0x3f,0x2f],[0xe2,0x74,0x12,0x05,0x75,0xb3,0x8f,0x6f]):
    s+=U(*b)+note(0,0,0,4,0x127)+[('w',90),(0x20,8),('w',120)]
rom('fme',s)
