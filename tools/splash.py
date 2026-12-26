#!/usr/bin/env python3
"""Draws EverSystem's loading screen (256x224) and the logo of its menu, in the style of EverGear's and EverBoy's.
usage: splash.py host/splash.h [preview.png]"""
import sys
# Colours as in EverGear. When packed, the screen's 0 becomes 3, so that the logo hides a game behind the menu, and
# light yellow becomes 15, so that the font can use this palette too.
PAL='001 112 123 236 357 577 777 077 047 704 725 740 760 775 315 213'.split()
new={0:3,13:15,15:0}                                               # 0 stays see-through for sprites
free=[n for n in range(1,16) if n not in (3,15)]
for c in range(1,15):
    if c not in new: new[c]=free.pop(0)
W,H=256,224
pic=[bytearray(W) for _ in range(H)]
def box(x,y,w,h,c,p=None):
    p=pic if p is None else p
    for line in p[y:y+h]: line[x:x+w]=bytes([c])*w
def star(x,y,c):
    box(x+3,y,1,7,c);box(x,y+3,7,1,c);box(x+2,y+2,3,3,c);box(x+3,y+3,1,1,6)
for tx,ty in ((2,2),(29,3),(6,1),(24,1),(1,15),(30,14),(2,19),(29,20),(1,25),(30,25)): star(tx*8,ty*8,4 if (tx+ty)%2 else 10)
for tx,ty in ((4,4),(10,2),(21,2),(27,5),(1,8),(30,8),(3,17),(28,16),(3,22),(28,23),(12,26),(20,26)): box(tx*8+2,ty*8+2,2,2,3)
def slab(x,y,w,h,c,cut,p=None):
    for r in range(h):
        k=min(r,h-1-r); i=cut[k] if k<len(cut) else 0
        box(x+i,y+r,w-2*i,1,c,p)
# ---- the console, with a game in its slot and a pad either side
slab(108,4,40,24,3,[2,1]); slab(109,5,38,22,5,[1]); box(110,6,36,1,6); slab(113,9,30,14,1,[1]); box(114,10,28,3,9); box(114,13,28,2,11); box(114,15,28,2,12)
box(117,18,14,1,8); box(117,20,9,1,3); star(133,14,13)
slab(66,20,124,16,3,[4,3,2,1]); slab(67,21,122,15,5,[3,2,1]); box(72,22,112,1,6)         # the deck
box(100,24,56,4,3); box(102,24,52,3,1)                                                   # the slot
for i in range(5): box(74+i*4,25,2,7,4);box(164+i*4,25,2,7,4)                            # vents
slab(60,30,136,38,3,[5,3,2,1,1]); slab(61,31,134,36,5,[4,2,1,1]); slab(62,32,132,34,4,[3,2,1])
box(66,33,124,1,6); box(64,60,128,2,3); box(67,62,122,3,3); box(62,57,132,2,9); box(62,57,132,1,10)   # a red band, low on the front
slab(98,34,60,22,3,[2,1]); slab(99,35,58,20,1,[1]); box(101,37,54,16,0); box(101,37,54,2,2)          # the face
for x in (114,138): box(x,40,4,7,7);box(x+1,40,2,1,5);box(x,40,2,2,6);box(x+1,46,2,1,8)
for x in (107,144): box(x,48,5,2,10)
box(122,48,2,2,6);box(132,48,2,2,6);box(124,50,8,2,6)
for x in (68,80): slab(x,42,10,9,1,[1]); box(x+2,44,6,2,3); box(x+3,47,4,2,3)             # pad sockets
for i,c in enumerate((9,7,8)): box(164+i*5,38,3,3,c)
slab(163,44,20,8,3,[1]); slab(164,45,18,6,11,[1]); box(165,45,16,1,13)                     # the pause button
def pad(x,y):
    slab(x,y,36,20,3,[2,1]); slab(x+1,y+1,34,18,5,[1]); slab(x+2,y+2,32,16,4,[1]); box(x+4,y+2,28,1,6)
    slab(x+4,y+5,11,11,1,[1]); box(x+8,y+6,3,9,3); box(x+5,y+9,9,3,3); box(x+9,y+10,1,1,6)
    for bx,c in ((18,9),(26,11)): slab(x+bx,y+8,6,6,1,[1]); slab(x+bx,y+7,6,6,c,[1]); box(x+bx+1,y+8,2,1,13)
def lead(pts):
    for (a,b),(c,d) in zip(pts,pts[1:]): box(min(a,c),min(b,d),abs(a-c)+2,abs(b-d)+2,14)
lead([(34,48),(34,40),(50,40),(50,46),(60,46)]); lead([(221,48),(221,40),(205,40),(205,46),(195,46)])
pad(16,48); pad(204,48)
# ---- the name, slanted, with an extruded edge
G={'E':[31,16,16,30,16,16,31],'V':[17,17,17,17,17,10,4],'R':[30,17,17,30,20,18,17],'S':[15,16,16,14,1,1,30],'Y':[17,17,10,4,4,4,4],
 'T':[31,4,4,4,4,4,4],'M':[17,27,21,21,17,17,17],'P':[30,17,17,30,16,16,16],'D':[30,17,17,17,17,17,30],'B':[30,17,17,30,17,17,30],
 'O':[14,17,17,17,17,17,14],'F':[31,16,16,30,16,16,16],'N':[17,25,25,21,19,19,17]}
def name(p,left,top):
    for d in (3,2,1,0):
        for j,ch in enumerate('EVERSYSTEM'):
            for y in range(28):
                if d: c=14 if j<4 else 9
                elif j<4: c=6 if y<12 else 5 if y<16 else 7 if y<24 else 4
                else: c=13 if y<4 else 12 if y<15 else 11 if y<24 else 10
                for x in range(5):
                    if G[ch][y//4]&(16>>x): box(left+j*24+(27-y)//4+x*4,top+y+d,5,1,c,p)
LOGO=9
name(pic,5,LOGO*8)
# ---- the track, the egg and the boost button
def chip(c,d,e):
    q=[bytearray(8) for _ in range(8)]; box(0,1,7,6,d,q);box(1,1,5,1,c,q);box(1,2,5,4,e,q); return q
EMPTY,LIT=chip(3,2,1),chip(6,8,7)
BAR,BARX,BARN=15,4,24
box(BARX*8,BAR*8-16,BARN*8,24,0)
for x in range(BARX,BARX+BARN):
    for r in range(8): pic[BAR*8+r][x*8:x*8+8]=EMPTY[r]
def egg(lean,crack=0):
    q=[bytearray(16) for _ in range(16)]
    for y in range(16):
        for x in range(16):
            u=x-7.5-lean*(7.5-y)*.28; v=y-8.6
            r=(5.6 if v>0 else 5.6+v*.16); s=6.6 if v>0 else 8.4
            e=(u/r)**2+(v/s)**2
            if e<=1: q[y][x]=3 if e>.80 else 13 if (u+1.5)**2+(v+2)**2<16 else 5 if u+v>4 else 6
    for x,y,c in ((5,6,10),(10,8,7),(6,11,12),(9,4,7),(10,12,10),(8,9,12)):
        X=int(x+lean*(7.5-y)*.28+.5)
        for a in (0,1):
            if q[y][X+a] not in (0,3): q[y][X+a]=c
    if crack:
        for x in range(16):
            y=8+(x%4 if x%4<3 else 1)
            if q[y][x]: q[y][x]=0
            if crack>1 and q[y-1][x] and y>1: q[y-1][x]=12
    return q
EGGS=[egg(0),egg(1),egg(-1),egg(0,1),egg(0,2)]
BW,BX,BY=26,3,17
def boost(on):
    w=BW*8; q=[bytearray(w) for _ in range(24)]
    edge,fill,top,low=(12,9,13,11) if on else (4,2,5,3)
    for y in range(1,23):
        k=min(y-1,22-y); i=[4,2,1,1][k] if k<4 else 0
        box(i,y,w-2*i,1,edge,q)
        if 2<y<21: box(max(2,i+1),y,w-2*max(2,i+1),1,fill,q)
    box(6,2,w-12,1,top,q); box(6,21,w-12,1,low,q)
    for y in range(16):
        r=[3,5,6,7,7,8,8,8,8,8,8,7,7,6,5,3][y]; box(13-r,4+y,2*r,1,6 if on else 3,q)
        if 0<y<15: box(13-r+1,4+y,2*r-2,1,1,q)
    def word(s,x,c,shade):
        for ch in s:
            for o in (1,0):
                for r in range(14):
                    for b in range(5):
                        if G[ch][r//2]&(16>>b): box(x+b*2+o,5+r+o,2,1,shade if o else c,q)
            x+=12
    for r in range(7):
        for b in range(5):
            if G['B'][r]&(16>>b): box(11+b,9+r,1,1,13 if on else 6,q)
    word('SPEED',26,6 if on else 5,1); word('BOOST',92,6 if on else 5,1); word('ON' if on else 'OFF',164,13 if on else 4,1)
    return q
BOOST=[boost(0),boost(1)]
# the menu's pointer: a small egg
POINT=[bytearray(8) for _ in range(8)]
for y,(a,b) in enumerate(((3,5),(2,6),(2,6),(1,7),(1,7),(1,7),(2,6),(9,9))):
    if a<9: box(a,y,b-a,1,6,POINT)
for x,y,c in ((3,1,13),(2,2,13),(4,2,10),(2,4,7),(5,4,12),(3,5,10),(5,5,5),(4,6,5)): POINT[y][x]=c
# ---- pack
tiles=[];index={}
def add(t,see=False):
    t=tuple(bytes((0 if see and v==0 else new[v]) for v in r) for r in t)
    if t not in index or see:
        n=len(tiles); tiles.append(t)
        if see: return n
        h=tuple(r[::-1] for r in t)
        for f,v in ((0x1800,h[::-1]),(0x1000,t[::-1]),(0x800,h),(0,t)): index[v]=f|n
    return index[t]
def cut(p,x,y): return [p[y+r][x:x+8] for r in range(8)]
add([bytes(8)]*8)
cells=[add(cut(pic,x*8,y*8)) for y in range(28) for x in range(32)]
lit=add(LIT); point=add(POINT)
bc=[add(cut(q,x*8,y*8)) for q in BOOST for y in range(3) for x in range(BW)]
save=[bytes(r) for r in pic]
EYES=[(c,r) for r in (5,) for c in range(14,18)]
for x in (114,138): box(x,40,4,7,0);box(x,43,4,2,7)
wink=[add(cut(pic,c*8,r*8)) for c,r in EYES]
base=len(tiles)
for q in EGGS:
    for x in (0,8):
        for y in (0,8): add(cut(q,x,y),True)
runs=[]
for v in cells:
    if runs and runs[-1][1]==v: runs[-1][0]+=1
    else: runs.append([1,v])
md=lambda s:int(s[2])<<9|int(s[1])<<5|int(s[0])<<1
line=[0]*16
for c in range(15): line[new[c]]=md(PAL[c])
arr=lambda t,n,d:'static const %s %s[]={%s};\n'%(t,n,','.join(map(str,d)))
with open(sys.argv[1],'w',newline='\n') as f:
    f.write('/* Made by tools/splash.py. */\n'+arr('u16','splash_pal',line)
        +'static const u32 splash_tiles[]={%s};\n'%','.join('0x'+''.join('%x'%v for v in r) for t in tiles for r in t)
        +arr('u16','splash_map',[v for r in runs for v in r]+[0])+arr('u16','boost_cells',bc)+arr('u16','wink_cells',wink)
        +arr('u16','open_cells',[cells[r*32+c] for c,r in EYES])+arr('u16','logo_cells',cells[LOGO*32:(LOGO+4)*32])
        +''.join('#define %s %d\n'%k for k in dict(SPLASH_TILES=len(tiles),EGG_TILE=base,LIT_CELL=lit,POINT_CELL=point,LOGO_ROW=LOGO,
            BAR_ROW=BAR,BAR_X=BARX,BAR_N=BARN,BOOST_X=BX,BOOST_ROW=BY,BOOST_W=BW,EYE_X=EYES[0][0],EYE_ROW=5,EYE_N=len(EYES)).items()))
print('splash tiles',len(tiles),'bytes',len(tiles)*32+len(runs)*4)
if len(sys.argv)>2:
    from PIL import Image
    p=[bytearray(r) for r in save]
    for x in range(BARX,BARX+11):
        for r in range(8): p[BAR*8+r][x*8:x*8+8]=LIT[r]
    for y in range(16):
        for x in range(16):
            if EGGS[1][y][x]: p[BAR*8-15+y][118+x]=EGGS[1][y][x]
    for y in range(24): p[BY*8+y][BX*8:(BX+BW)*8]=BOOST[1][y]
    im=Image.new('RGB',(W,H)); im.putdata([tuple(int(c)*36 for c in PAL[v]) for r in p for v in r]); im.resize((W*4,H*4),0).save(sys.argv[2])
