"""boxes.py world : pieces that touch, or creatures with loose bits around them, are cut by region instead"""
import sys; sys.path.insert(0,'tools'); import cut, numpy as np
from PIL import Image
from scipy import ndimage as nd
w=sys.argv[1]
def trim(r,x0,y0,x1,y1,out,keep=.0):
    c=r[max(0,y0):y1,max(0,x0):x1].copy(); a=c[...,3]>90
    if keep:   # drop slivers of the neighbour: small parts that touch the side of the box
        l,n=nd.label(a)
        for i,s in enumerate(nd.find_objects(l),1):
            m=(l[s]==i).sum()
            if m<keep*a.sum() and (s[1].start<=1 or s[1].stop>=a.shape[1]-1): c[l==i]=0
        a=c[...,3]>90
    ys=np.nonzero(a.any(1))[0]; xs=np.nonzero(a.any(0))[0]; c=c[max(0,ys[0]-5):ys[-1]+6,max(0,xs[0]-5):xs[-1]+6]
    Image.fromarray(c).save(out); print(out.split('/')[-1],c.shape[:2])
r=cut.key(f'art/raw/{w}_creatures.png'); H,W=r.shape[:2]
if w!='paper':
    a=r[...,3]>90; cols=a.sum(0); rows=a.sum(1); my=int(W*.38)+int(np.argmin(nd.uniform_filter1d(cols[int(W*.38):int(W*.62)].astype(float),9))); 
    mz=int(H*.38)+int(np.argmin(nd.uniform_filter1d(rows[int(H*.38):int(H*.62)].astype(float),9)))
    for k,(x0,y0,x1,y1) in enumerate([(0,0,my,mz),(my,0,W,mz),(0,mz,my,H),(my,mz,W,H)]): trim(r,x0,y0,x1,y1,f'game/assets/{w}/cr_{k}.png')
if len(sys.argv)>2:
    r=cut.key(f'art/raw/hero_extras_{w}.png'); a=r[...,3]>90; cs=a[540:1130].sum(0).astype(float); s1=315+int(np.argmin(cs[315:355])); s2=640+int(np.argmin(cs[640:685])); o=f'game/assets/{w}/hero/'
    trim(r,0,540,s1,1140,o+'cape_star.png',.05); trim(r,s1,540,s2,1140,o+'cape_patch.png',.05); trim(r,s2,540,984,1140,o+'cape_leaf.png',.05); trim(r,985,540,1254,900,o+'hat_fox.png',.05)
    for n,(x0,x1) in {'head_girl':(0,310),'hat_explorer':(310,655),'hat_flower':(655,985),'hat_crown':(985,1254)}.items(): trim(r,x0,60,x1,535,o+n+'.png',.05)
