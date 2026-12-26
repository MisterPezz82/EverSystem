# cmp.py name [out.png] : matches each of our pictures with the nearest of MAME's (same scene, any nearby frame) and counts wrong dots
import sys,glob,os,re
import numpy as np
from PIL import Image
n=sys.argv[1]; step=int(os.environ.get('STEP','1')); first=int(os.environ.get('FIRST','1')); win=int(os.environ.get('WIN','14'))
q=lambda a:np.digitize(a.astype(int),[40,128,200]).astype(np.int8)
diff=lambda A,R:(int((A!=R).any(2).sum()),{})
seen={}
ref={}
for f in sorted(glob.glob(f'build/ref/{n}/*/*.png')):
    ref[(int(os.path.basename(f)[:-4])+first)*step]=f
def load(f,h):
    a=np.asarray(Image.open(f).convert('RGB'))
    if a.shape[0]!=h or a.shape[1]!=256: y=(a.shape[0]-h)//2; x=2; y0=int(os.environ.get('Y0',y)); x0=int(os.environ.get('X0',x)); a=a[y0:y0+h,x0:x0+256]
    return a
ours=sorted(glob.glob(f'build/o/{n}-*.ppm'),key=lambda f:int(re.findall(r'-(\d+)\.',f)[0])); pairs=[]; cache={}
for f in ours:
    k=int(re.findall(r'-(\d+)\.',f)[0]); a=np.asarray(Image.open(f)); A=q(a); best=(10**9,None)
    for m in range(k-win,k+win+1):
        if m in ref:
            if m not in cache: cache[m]=q(load(ref[m],A.shape[0]))
            if cache[m].shape!=A.shape: continue
            d,_=diff(A,cache[m]); best=min(best,(d,m)) if best[1] is not None else (d,m)
    print(k,'MAME',best[1],'wrong',best[0],end=' | '); pairs.append((k,best,a))
    if best[1]:
        for u,v in diff(A,cache[best[1]])[1].items(): seen.setdefault(u,{}).setdefault(v,[]).append(k)
print()
for u,v in seen.items():
    if len(v)>1: print('MAME colour %06x is ours'%u,{'%06x'%x:y[:4] for x,y in v.items()})
if len(sys.argv)>2:
    ims=[]
    for k,b,a in pairs:
        h=a.shape[0]; r=load(ref[b[1]],h) if b[1] else a*0; ims.append(np.concatenate([a,np.full((h,4,3),255,np.uint8),r],1))
    ims=ims[:12]; w=max(i.shape[1] for i in ims)+8; H=max(i.shape[0] for i in ims)+8; o=Image.new('RGB',(w*3,H*((len(ims)+2)//3)),(90,90,90))
    for i,x in enumerate(ims): o.paste(Image.fromarray(x),(i%3*w,i//3*H))
    o.save(sys.argv[2])
