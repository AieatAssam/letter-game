import numpy as np,subprocess,sys,glob
for n in 'title woods glass blank finale ending'.split():
    b=subprocess.run(['ffmpeg','-v','error','-i',f'game/audio/music/{n}.ogg','-f','f32le','-ac','1','-ar','22050','-'],capture_output=True).stdout
    x=np.frombuffer(b,np.float32); db=lambda y:20*np.log10(np.sqrt((y**2).mean())+1e-9)
    s=np.array([db(x[i:i+22050]) for i in range(0,len(x)-22050,22050)])
    j=np.abs(np.diff(x)); 
    print(n,'1s level min/med/max',s.min().round(1),np.median(s).round(1),s.max().round(1),'quiet secs',int((s<np.median(s)-12).sum()),'| seam step',round(abs(x[0]-x[-1]),4),'typical max step',round(np.quantile(j,.999),4),'| last 1s/first 1s',db(x[-22050:]).round(1),db(x[:22050]).round(1))
