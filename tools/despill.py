"""despill.py files... : leftover key colour inside a cut-out becomes see-through, and pale pink rims lose their tint"""
import sys, numpy as np; from PIL import Image
for f in sys.argv[1:]:
    a=np.asarray(Image.open(f).convert('RGBA')).astype(np.float32); r,g,b,al=[a[...,i] for i in range(4)]
    m=np.minimum(r,b)-g; bal=np.abs(r-b)<70
    k=np.where(bal,np.clip((m-28)/70,0,1),0); n=int(((k>.2)&(al>90)).sum())
    if n==0: continue
    al2=al*(1-np.clip(k*1.6,0,1)); r2=np.where(k>0,np.minimum(r,g+28),r); b2=np.where(k>0,np.minimum(b,g+28),b)
    Image.fromarray(np.dstack([r2,g,b2,al2]).clip(0,255).astype(np.uint8)).save(f); print(f.split('/')[-1],n)
