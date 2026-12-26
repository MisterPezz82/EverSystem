# fmspec.py name [suffix]: strengths of the tones in each stretch, ours against MAME's, whatever their timing
import sys,wave,numpy as np
n=sys.argv[1]; s=sys.argv[2] if len(sys.argv)>2 else ''; B=int(sys.argv[3]) if len(sys.argv)>3 else 1
w=wave.open(f'build/fm/{n}-mame.wav'); m=np.frombuffer(w.readframes(w.getnframes()),np.int16).reshape(-1,w.getnchannels())[:,0]/14.2222
o=np.fromfile(f'build/fm/{n}{s}.raw',np.int16).reshape(-1,2)[:,0].astype(float); L=4096; out=[]
for i in range(0,min(len(o),len(m))-L,L//2):
    f=lambda x:np.abs(np.fft.rfft((x-x.mean())*np.hanning(L)))
    a,b=f(o[i:i+L]),f(m[i:i+L])
    if B>1: a,b=[np.sqrt((x[:2048].reshape(-1,B)**2).sum(1)) for x in (a,b)]
    # loudest within 2 bins, so a slightly different moment of vibrato doesn't count
    if B==1: a,b=[np.max([np.roll(x,k) for k in (-2,-1,0,1,2)],0) for x in (a,b)]
    if b.max()<2000 and a.max()<2000: continue
    k=b>b.max()/50; out.append((i,np.abs(20*np.log10((a[k]+1)/(b[k]+1))).max()))
d=np.array([x[1] for x in out]); print(n,len(d),'stretches; tones within 34 dB of the loudest differ by: median worst %.2f dB, 90%% under %.2f, most %.2f'%(np.median(d),np.percentile(d,90),d.max()), 'worst at',[(x[0],round(x[1],1)) for x in sorted(out,key=lambda x:-x[1])[:6]])
