"""All sound effects are synthesised here (ElevenLabs is kept for music and speech only)."""
import numpy as np, wave
from scipy import signal as S
R=44100; rng=np.random.default_rng(5); O='game/audio/sfx/'
def t(d): return np.arange(int(R*d))/R
def env(d,a=.004,r=None,p=4.):
    x=t(d); e=np.minimum(x/a,1)*np.exp(-p*x/d); f=int(.012*R); e[-f:]*=np.linspace(1,0,f); return e
def noise(d,lo,hi):
    n=rng.standard_normal(int(R*d)+2000); b=S.butter(2,[lo/(R/2),min(hi,20000)/(R/2)],'band',output='sos'); return S.sosfilt(b,n)[2000:]
def sweepnoise(d,f0,f1,q=2.):
    # moving band of noise, block filtered
    n=rng.standard_normal(int(R*d)); out=np.zeros_like(n); N=1024; w=np.hanning(N)
    for i in range(0,len(n)-N,N//2):
        k=i/len(n); f=f0*(f1/f0)**k; F=np.fft.rfft(n[i:i+N]*w); fr=np.fft.rfftfreq(N,1/R); out[i:i+N]+=np.fft.irfft(F*np.exp(-(np.log((fr+1)/f)*q)**2))
    return out/np.max(np.abs(out))
def bell(f,d,parts=((1,1),(2.01,.45),(3.02,.22),(4.6,.1)),p=5.):
    x=t(d); return sum(a*np.sin(2*np.pi*f*r*x)*np.exp(-p*(.6+.4*r)*x/d) for r,a in parts)*np.minimum(x/.003,1)
def pluck(f,d,b=.5):
    n=int(R/f); buf=rng.uniform(-1,1,n); buf=np.convolve(buf,np.ones(3)/3,'same'); out=np.zeros(int(R*d)); 
    for i in range(len(out)):
        out[i]=buf[i%n]; buf[i%n]=.996*(b*buf[i%n]+(1-b)*buf[(i+1)%n])
    return out*np.exp(-3*t(d)/d)
def thump(d,f0,f1,p=6): x=t(d); f=f1+(f0-f1)*np.exp(-x*22); return np.sin(2*np.pi*np.cumsum(f)/R)*np.exp(-p*x/d)
def mix(*a):
    n=max(int(o*R)+len(x) for o,x in a); y=np.zeros(n)
    for o,x in a: i=int(o*R); y[i:i+len(x)]+=x
    return y
def verb(x,d=.9,w=.18):
    ir=rng.standard_normal(int(R*d))*np.exp(-6*t(d)/d); b=S.butter(1,[300/(R/2),6000/(R/2)],'band',output='sos'); ir=S.sosfilt(b,ir); ir/=np.sqrt((ir**2).sum())
    return mix((0,x),(0.01,w*S.fftconvolve(x,ir)))
def save(n,x,g=.7):
    f=min(300,len(x)//4); x=x-x.mean(); x[-f:]*=np.linspace(1,0,f); x=x/np.max(np.abs(x))*g; w=wave.open(O+n+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
nt=lambda m: 440*2**((m-69)/12)
save('swipe',sweepnoise(.16,900,3200)*np.hanning(int(R*.16)),.32)
save('jump',mix((0,sweepnoise(.26,500,2400)*env(.26,.03)),(0,.35*np.sin(2*np.pi*np.cumsum(260+500*t(.2)/.2)/R)*env(.2))),.42)
save('land',mix((0,thump(.14,150,70)),(0,.35*noise(.09,900,4000)*env(.09))),.4)
save('slide',noise(.4,900,5200)*np.hanning(int(R*.4))**.7*(1+.4*np.sin(2*np.pi*38*t(.4))),.3)
for i in range(4): save(f'step{i}',mix((0,.6*thump(.06,120,80)),(0,noise(.07,1500+300*i,6000)*env(.07,.002,p=6))),.16)
save('coin',mix((0,bell(nt(88),.3)),(.055,bell(nt(93),.42))),.34)
for i,m in enumerate([76,79,84]): save(f'catch{i}',verb(mix((0,pluck(nt(m),.6)),(0,.5*bell(nt(m+12),.5)))),.55)
save('caught',verb(mix(*[(i*.07,bell(nt(m),.8)) for i,m in enumerate([72,76,79,84,88])],(0,.25*sweepnoise(.6,800,6000)*np.hanning(int(R*.6)))),1.2,.3),.6)
save('escape',mix((0,sweepnoise(.4,2500,500)*np.hanning(int(R*.4))),(0,.3*np.sin(2*np.pi*np.cumsum(620-300*t(.35)/.35)/R)*env(.35))),.36)
for i,m in enumerate([72,74,76,79,81,84,86,88,91]): save(f'tile{i}',mix((0,pluck(nt(m),.35)),(0,.4*noise(.03,2000,8000)*env(.03))),.42)
save('untile',mix((0,pluck(nt(67),.25)),(0,.3*noise(.04,1500,6000)*env(.04))),.32)
save('good',verb(mix((0,bell(nt(79),.5)),(.06,bell(nt(84),.6)))),.36)
save('throw',verb(mix((0,sweepnoise(.55,400,5000)*env(.55,.12,p=2)),*[(i*.05,.35*bell(nt(m),.5)) for i,m in enumerate([72,79,84,91])])),.55)
save('hit1',verb(mix((0,thump(.4,190,55)),(0,.5*noise(.25,400,5000)*env(.25))),.8,.2),.7)
save('hit2',verb(mix((0,thump(.5,210,48)),(0,.6*noise(.35,300,6000)*env(.35)),(.03,.4*bell(nt(76),.7))),1.,.25),.78)
save('hit4',verb(mix((0,thump(.7,240,42,5)),(0,.7*noise(.5,200,7000)*env(.5)),*[(.04+i*.05,.4*bell(nt(m),1.)) for i,m in enumerate([72,79,84,88])]),1.4,.3),.85)
save('nope',mix((0,.6*thump(.16,220,150)),(.12,.6*thump(.2,180,120))),.36)
save('hurt',mix((0,thump(.3,300,90)),(0,.6*sweepnoise(.3,3000,600)*env(.3))),.55)
save('smash',verb(mix((0,noise(.35,500,8000)*env(.35)),(0,thump(.25,160,60)),*[(.05*i+.03,.5*noise(.06,1500,9000)*env(.06)) for i in range(5)]),.7,.2),.65)
save('page',mix((0,sweepnoise(.5,1500,5200)*np.hanning(int(R*.5))),(.36,.5*noise(.12,600,3000)*env(.12))),.42)
save('tear',(noise(.7,1200,9000)*(rng.random(int(R*.7))>.35)*np.hanning(int(R*.7))**.5),.45)
save('button',mix((0,pluck(nt(72),.18)),(0,.5*noise(.03,1200,6000)*env(.03))),.36)
save('rub',noise(.14,700,3500)*np.hanning(int(R*.14)),.22)
save('buy',verb(mix(*[(i*.06,bell(nt(m),.6)) for i,m in enumerate([76,81,85,88,93])])),.5)
save('charge',np.sin(2*np.pi*np.cumsum(90+160*(t(1.1)/1.1)**2)/R)*np.hanning(int(R*1.1))*(.6+.4*np.sin(2*np.pi*14*t(1.1)))+.25*sweepnoise(1.1,300,2600)*np.hanning(int(R*1.1)),.5)
save('whoosh',sweepnoise(.5,350,1800)*np.hanning(int(R*.5)),.42)
x=t(1.9); f=250+190*np.clip(x/.45,0,1)**.7-70*np.clip((x-1.25)/.65,0,1); vib=1+.009*np.sin(2*np.pi*5.2*x)*np.clip(x-.5,0,1)
ph=2*np.pi*np.cumsum(f*vib)/R; h=(np.sin(ph)+.38*np.sin(2*ph)+.16*np.sin(3*ph)+.05*np.sin(4*ph)+.03*noise(1.9,500,2500)[:len(x)])*np.clip(x/.18,0,1)*np.clip((1.9-x)/.6,0,1)
save('howl',verb(h,1.8,.5),.6)
save('win',verb(mix(*[(o,bell(nt(m),1.2)+.4*np.pad(pluck(nt(m-12),1.),(0,int(R*1.2)-int(R*1.)))) for o,m in [(0,72),(.14,76),(.28,79),(.42,84),(.42,76),(.7,83),(.84,84),(.84,88),(.84,79)]]),1.8,.35),.6)
save('lose',verb(mix(*[(o,pluck(nt(m),1.)) for o,m in [(0,69),(.22,65),(.44,62),(.7,57)]]),1.3,.3),.5)
save('magic',verb(mix(*[(i*.045,.6*bell(nt(m),.9)) for i,m in enumerate([72,74,76,79,81,84,86,88,91,93,96])]),1.6,.4),.45)
save('thunder',verb(mix((0,noise(1.4,40,400)*env(1.4,.02,p=4)),(0,.4*noise(.3,400,4000)*env(.3))),1.6,.5),.6)
