# fmcmp.py name [obj suffix]: our FM samples against MAME's, 1000 at a time, each at the best shift of a few samples
import sys,wave,numpy as np
n=sys.argv[1]; s=sys.argv[2] if len(sys.argv)>2 else ''; R=int(sys.argv[3]) if len(sys.argv)>3 else 12
w=wave.open(f'build/fm/{n}-mame.wav'); m=np.frombuffer(w.readframes(w.getnframes()),np.int16).reshape(-1,w.getnchannels())[:,0]/14.2222
o=np.fromfile(f'build/fm/{n}{s}.raw',np.int16).reshape(-1,2)[:,0].astype(float); L=min(len(o),len(m))-R-1000; res=[]
for i in range(R,L,1000):
    a=o[i:i+1000]
    if a.std()<1 and m[i:i+1000].std()<1: continue
    e=[np.abs(m[i+k:i+k+1000]-a).max() for k in range(-R,R+1)]; k=int(np.argmin(e)); res.append((i,k-R,e[k],np.abs(a).max()))
bad=[r for r in res if r[2]>3]
print(n,len(res),'stretches,',len(res)-len(bad),'within 3 of 255; worst',round(max(r[2] for r in res),1)); print(' '.join(f'{r[0]}:{r[1]:+d}:{r[2]:.0f}/{r[3]:.0f}' for r in bad[:45]))
