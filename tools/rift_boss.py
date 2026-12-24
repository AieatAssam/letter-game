# Cuts Rift out of art/raw/rift_boss.png: the paper body, the storm inside it, and the ROW table for rift.gdshader
import sys; sys.path.insert(0,'tools')
import numpy as np, scipy.ndimage as nd
from PIL import Image
from cut import key
r=key('art/raw/rift_boss.png').astype(np.float32)/255; c=r[...,:3]; a=r[...,3]; H,W=a.shape
lab,n=nd.label(a>.3); s=nd.sum(a>.3,lab,range(1,n+1)); a=a*nd.binary_dilation(lab==1+np.argmax(s),iterations=2)
mx=c.max(2); mn=c.min(2); sat=(mx-mn)/np.maximum(mx,.01); lum=c.mean(2); pur=(np.minimum(c[...,0],c[...,2])-c[...,1])
st=(((sat>.36)&(pur>.12))|((lum<.36)&(pur>.05)))&(a>.6); st=nd.binary_opening(st,iterations=2); st=nd.binary_closing(st,iterations=6); 
lab,n=nd.label(st); s=nd.sum(st,lab,range(1,n+1)); st=lab==1+np.argmax(s); st=nd.binary_fill_holes(st)
i=nd.distance_transform_edt(~nd.binary_erosion(st,iterations=4),return_distances=False,return_indices=True); storm=c[i[0],i[1]]; sm=nd.gaussian_filter(storm,(9,9,0)); storm=np.where(st[...,None],storm,sm)
mask=nd.gaussian_filter(st.astype(np.float32),1.6); S=1024
q=lambda x: Image.fromarray((x.clip(0,1)*255+.5).astype(np.uint8)).resize((S,S),Image.LANCZOS)
def out(rgb,al,p): o=q(rgb).convert('RGBA'); o.putalpha(q(al)); o.save(p)
out(c,a,'game/assets/rift/boss.png'); out(storm,np.maximum(mask,1/255.),'game/assets/rift/storm.png')
row=[]
for k in range(17):
    y=min(H-1,int(k/16*H)); xs=np.where(st[y])[0]
    if len(xs)==0: row.append((.49,.49)); continue
    l,n=nd.label(st[y]); j=min(range(1,n+1),key=lambda j:abs(np.where(l==j)[0].mean()/W-.49)); x=np.where(l==j)[0]; row.append((x[0]/W,x[-1]/W))
print(','.join('vec2(%.3f,%.3f)'%t for t in row))
