"""Beat-matched loops (name the tracks) and narration cut into lines ("voice", or "voice new")."""
import numpy as np, subprocess, wave, os, io, sys
from scipy import signal
A='art/tmp/audio/'; R=44100
def load(p,r=R):
    b=subprocess.run(['ffmpeg','-v','error','-i',p,'-f','f32le','-ac','2','-ar',str(r),'-'],capture_output=True).stdout
    return np.frombuffer(b,np.float32).reshape(-1,2).copy()
def ogg(x,out,q=4):
    pk=np.abs(x).max(); x=x*min(1,.94/pk)
    subprocess.run(['oggenc','-Q','-q',str(q),'-o',out,'-'],input=wav(x),check=True)
def wav(x):
    b=io.BytesIO(); w=wave.open(b,'wb'); w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(R); w.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes()); w.close(); return b.getvalue()
def level(x,rms): return x*(rms/np.sqrt((x**2).mean()))
def env(x):
    m=x.mean(1); f,t,S=signal.stft(m,R,nperseg=1024,noverlap=1024-441); S=np.log1p(40*np.abs(S))[2:200]; S=S[:196].reshape(49,4,-1).mean(1); return np.maximum(np.diff(S,axis=1),0),S
for n in [a for a in sys.argv[1:] if a in ('bright','mystery','boss','title','woods','glass','blank','finale','ending')]:
    x=load(A+n+'.mp3'); e=np.sqrt((x**2).mean(1)); on=np.nonzero(np.convolve(e,np.ones(400)/400,'same')>.01)[0]; x=x[on[0]:on[-1]]
    F,S=env(x); T=F.shape[1]; w=500; h0=200   # 5 s window that starts 2 s in
    best=(-9,0)
    H=F[:,h0:h0+w]; H=(H-H.mean())/H.std(); HS=S[:,h0:h0+w]; HS=(HS-HS.mean())/HS.std()
    for s in range(int(T*.72),T-w-260):
        a=F[:,s:s+w]; a=(a-a.mean())/a.std(); b=S[:,s:s+w]; b=(b-b.mean())/b.std()
        c=(a*H).mean()+.6*(b*HS).mean()
        if c>best[0]: best=(c,s)
    L=(best[1]-h0)*441; s0=h0*441; X=int(.35*R)
    k=np.linspace(0,np.pi/2,X)[:,None]
    y=x[s0:s0+L].copy(); y[:X]=x[s0:s0+X]*np.sin(k)+x[s0+L:s0+L+X]*np.cos(k)
    ogg(level(y,.11),f'game/audio/music/{n}.ogg'); print(n,'loop',round(L/R,2),'s match',round(float(best[0]),2))
cuts={'intro':[('intro0',0,7.1),('intro1',8.7,14.9),('intro2',16.1,22.4),('intro3',23.6,26.2),('intro4',27.2,34.08)],
'worlds':[('w_paper',0,4.1),('w_ink',5.3,8.9),('w_thread',9.5,12.5),('w_glass',13.1,16.3),('w_rift',16.8,21.52)],
'end':[('end0',0,4.3),('end1',5.6,9.8),('end2',10.7,15.1),('name',15.9,19.0),('lose',19.9,22.56)],
'freed':[('f_paper',0,4.8),('f_ink',6.3,11.0),('f_thread',12.45,16.9),('f_glass',17.9,22.64)],
'bosses':[('b_paper',0,4.7),('b_ink',6.35,10.8),('b_thread',11.9,17.2),('b_glass',18.3,24.3),('b_rift',25.3,28.8)]}
if 'voice' in sys.argv:
  for f,L in cuts.items():
      if 'new' in sys.argv and f not in ('end','freed'): continue
      x=load(A+f+'.mp3').mean(1,keepdims=True)
      for n,a,b in L:
          y=x[int(a*R):int(b*R)].copy(); q=int(.03*R); y[:q]*=np.linspace(0,1,q)[:,None]; y[-q:]*=np.linspace(1,0,q)[:,None]; ogg(level(y,.10),f'game/audio/voice/{n}.ogg',5)
  
if "boxtune" not in sys.argv: sys.exit()   # the first title tune, before the recorded one
# title: a waltz for music box over soft strings, 88 bpm, 24 bars, loops exactly
bpm=92; bt=60/bpm; bars=24; N=int(bars*3*bt*R); out=np.zeros((N,2)); rv=np.zeros((N,2))
def nf(m): return 440*2**((m-69)/12)
def add(t,y,g,pan,wet=.35):
    i=(int(t*R)+np.arange(len(y)))%N; s=np.stack([y*np.cos(pan),y*np.sin(pan)],1)*1.3*g; np.add.at(out,i,s); np.add.at(rv,i,s*wet)
def box(m,d=2.8):
    t=np.arange(int(d*R))/R; f=nf(m); y=sum(a*np.exp(-t*k)*np.sin(2*np.pi*f*r*t) for r,a,k in [(1,1,2.3),(2.0,.28,3.6),(3.01,.22,6),(5.41,.13,11),(8.9,.05,22)]); return y*np.minimum(1,t/.002)*np.minimum(1,(d-t)/.2)
def pad(m,d):
    t=np.arange(int(d*R))/R; f=nf(m); y=sum(np.sin(2*np.pi*f*h*(1+dt)*t+h)/h**1.8 for h in range(1,7) for dt in (-.0021,.0013,.0027)); a=np.minimum(1,t/.7)*np.minimum(1,(d-t)/.9); return y*a/3*(1+.05*np.sin(2*np.pi*4.6*t))
def harp(m,d=1.9):
    t=np.arange(int(d*R))/R; f=nf(m); return sum(np.exp(-t*(1.8+h*.9))*np.sin(2*np.pi*f*h*t)/h**1.5 for h in range(1,8))*np.minimum(1,t/.004)*np.minimum(1,(d-t)/.2)
ch={'D':(50,[62,66,69]),'A':(45,[61,64,69]),'Bm':(47,[62,66,71]),'G':(43,[62,67,71]),'Em':(52,[59,64,67]),'F#m':(54,[61,66,69]),'A7':(45,[61,67,69]),'Gm':(43,[62,67,70])}
prog='D A Bm G D Em A7 A7 D A Bm F#m G Em A7 D G D Em Bm G Gm D A7'.split()
mel=[(78,1),(81,1),(86,1),(85,2),(81,1),(83,1),(86,1),(90,1),(88,3),(90,1.5),(88,.5),(86,1),(83,2),(86,1),(85,1),(83,1),(81,1),(79,3),
(78,1),(81,1),(86,1),(85,2),(88,1),(90,1),(86,1),(83,1),(81,3),(83,1),(86,1),(91,1),(90,1),(88,1),(83,1),(85,1),(88,1),(85,1),(86,3),
(91,2),(90,1),(90,1.5),(88,.5),(86,1),(88,2),(86,1),(83,3),(83,1),(86,1),(91,1),(94,2),(91,1),(90,1.5),(88,.5),(86,1),(85,2),(81,1)]
rng=np.random.default_rng(3); t=0
for m,d in mel: add(t*bt+rng.normal(0,.006),box(m),.17*(1.1 if t%3==0 else .92),.7+.02*(m-84),.5); t+=d
print('melody beats',t,'of',bars*3)
for b,c in enumerate(prog):
    r,v=ch[c]; T=b*3*bt
    add(T,harp(r),.13,.75)
    for i,m in enumerate([v[0],v[1],v[2],v[1]+12,v[2],v[1]]): add(T+i*bt/2+rng.normal(0,.005),harp(m),.045+.012*(i==2),.55+.09*i)
    k=.4+.6*min(1,b/8)
    for m in v: add(T-.25,pad(m-0,3*bt+.75),.020*k,.55+.1*(m%4))
    add(T-.25,pad(r+0,3*bt+.75),.030*k,.78)
ir=rng.normal(0,1,(int(2.6*R),2))*np.exp(-np.arange(int(2.6*R))/R*2.4)[:,None]; ir=signal.lfilter([.25],[1,-.75],ir,axis=0); ir/=np.sqrt((ir**2).sum(0))
Rv=np.fft.irfft(np.fft.rfft(rv,axis=0)*np.fft.rfft(np.vstack([ir,np.zeros((N-len(ir),2))]),axis=0),N,axis=0)
ogg(level(out+.55*Rv,.085),'game/audio/music/title.ogg',5)
