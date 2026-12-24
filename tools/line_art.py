# posts and lines that hold the hanging obstacles, one set per world
import numpy as np, scipy.ndimage as nd
from PIL import Image
rng=np.random.default_rng(3)
def tone(c,k): return np.clip(np.array(c)*k,0,255)
W={'paper':((158,104,66),(226,180,110)),'ink':((62,60,84),(120,112,120)),'thread':((150,92,58),(206,70,66)),'glass':((196,132,60),(224,170,80)),'rift':((186,178,192),(150,142,158))}
for w,(post,line) in W.items():
    h,b=900,90; y,x=np.mgrid[0:h,0:b]; edge=16+4*np.sin(y/61.)+3*np.sin(y/23.+1); al=((x>edge)&(x<b-edge)&(y>14)&(y<h-13)).astype(float)
    u=(x-edge)/(b-2*edge); gr=nd.gaussian_filter(rng.standard_normal((h,b)),(26,1.3)); gr/=gr.std(); sh=1.14-.42*u+.05*gr
    facet=np.where((x-edge)<(b-2*edge)*(.42+.08*np.sin(y/90.)),1.10,.88); sh*=facet
    if w=='thread': sh*=np.where(((y+x*.8)//26)%2==0,1.0,.80)
    if w=='glass': sh*=np.where((y//150)%2==0,1.05,.93)
    c=np.array(post)[None,None]*sh[...,None]; ins=nd.binary_erosion(al>0,iterations=4); c=np.where(ins[...,None],c,np.array(post)*.42)
    Image.fromarray(np.dstack([c.clip(0,255),nd.gaussian_filter(al,.8)*255]).astype(np.uint8)).save(f'game/assets/{w}/post.png')
    h,b=40,512; y,x=np.mgrid[0:h,0:b]; tw=.5+.5*np.sin((x+y*1.6)*2*np.pi/32); d=abs(y-19.5); r=13; al=np.clip(r-d+.5,0,1); sh=(.62+.45*tw)*(1.12-.35*(y/h)); c=np.array(line)[None,None]*sh[...,None]; c=np.where((d>r-3)[...,None],np.array(line)*.45,c)
    Image.fromarray(np.dstack([c.clip(0,255),al*255]).astype(np.uint8)).save(f'game/assets/{w}/line.png')
