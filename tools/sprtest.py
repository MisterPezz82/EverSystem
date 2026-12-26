# Makes private/roms/sprN.sms: still pictures with crowded random sprites, for checking the eight-sprite limit
import random
for n,r1 in ((1,0xe0),(2,0xe2)):
    random.seed(n)
    vram=bytearray(16384)
    for t in range(256):
        for b in range(32): vram[t*32+b]=random.randrange(256)|(0x11*(b%2)) if t else 0
    nsp=52
    for i in range(nsp): vram[0x3f00+i]=random.choice([20,24,30,60,61,66,100,140,143,180,186,250]); vram[0x3f80+i*2]=random.randrange(8,248); vram[0x3f81+i*2]=random.randrange(1,255)
    vram[0x3f00+nsp]=0xd0
    regs=[0x26,r1,0xff,0xff,0xff,0xff,0xfb,0,0,0,0xff]
    code=bytes.fromhex('f3')
    for i,v in enumerate(regs): code+=bytes([0x3e,v if i!=1 else 0x80|(r1&2),0xd3,0xbf,0x3e,0x80|i,0xd3,0xbf])
    code+=bytes.fromhex('3e00d3bf3e40d3bf 210040 010040'.replace(' ',''))      # to vram 0 from 4000, 4000h bytes
    L=len(code); code+=bytes.fromhex('7e23d3be0b78b120f7'.replace(' ',''))   # ld a,(hl);inc hl;out(be),a;dec bc;ld a,b;or c;jr nz
    code=code[:-1]+bytes([256-(len(code)-L)])
    code+=bytes.fromhex('3e00d3bf3ec0d3bf 210002 0620'.replace(' ','')); L=len(code)
    code+=bytes.fromhex('7e23d3be000010f8'); code=code[:-1]+bytes([256-(len(code)-L)])
    code+=bytes([0x3e,r1,0xd3,0xbf,0x3e,0x81,0xd3,0xbf,0x18,0xfe])
    rom=bytearray(32768); rom[:len(code)]=code; rom[0x200:0x220]=bytes((i*5+1)&63 for i in range(32)); rom[0x4000:0x8000]=vram; open(f'private/roms/spr{n}.sms','wb').write(rom)
