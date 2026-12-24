import numpy as np, scipy.ndimage as nd
from PIL import Image
im=np.asarray(Image.open('art/raw/rift_boss.png').convert('RGB')).astype(np.float32)/255
r,g,b=im[...,0],im[...,1],im[...,2]
ex=g-np.maximum(r,b)                       # how green
a=1-np.clip((ex-.04)/.50,0,1); a[ex<.04]=1
lab,n=nd.label(a>.3); s=nd.sum(a>.3,lab,range(1,n+1)); a*=nd.binary_dilation(lab==1+np.argmax(s),iterations=2)
c=im.copy(); m=np.maximum(r,b); c[...,1]=np.minimum(g,m)              # despill
solid=nd.binary_erosion((a>.96)&(ex<.02)); i=nd.distance_transform_edt(~solid,return_distances=False,return_indices=True); near=c[i[0],i[1]]
c=np.where(solid[...,None],c,near)
sat=(c.max(2)-c.min(2))/np.maximum(c.max(2),.01); lum=c.mean(2)
st=((sat>.33)|((lum<.42)&(sat>.2)))&(a>.5); st=nd.binary_opening(st,iterations=2); st=nd.binary_closing(st,iterations=7)
st=nd.binary_fill_holes(st); lab,n=nd.label(st); s=nd.sum(st,lab,range(1,n+1)); st=np.isin(lab,1+np.where(s>1500)[0])
i=nd.distance_transform_edt(~nd.binary_erosion(st,iterations=5),return_distances=False,return_indices=True); storm=c[i[0],i[1]]; sm=nd.gaussian_filter(storm,(9,9,0)); storm=np.where(st[...,None],storm,sm)
mask=nd.gaussian_filter(st.astype(np.float32),1.6)
H,W=a.shape; S=1024
q=lambda x: Image.fromarray((x.clip(0,1)*255+.5).astype(np.uint8)).resize((S,S),Image.LANCZOS)
def out(rgb,al,p): o=q(rgb).convert('RGBA'); o.putalpha(q(al)); o.save(p)     # colour and alpha apart, so hidden pixels keep their colour
out(c,a,'game/assets/rift/boss.png'); out(storm,np.maximum(mask,1/255.),'game/assets/rift/storm.png')
row=[]
for k in range(17):
    y=min(H-1,int(k/16*H)); xs=np.where(st[y])[0]
    if len(xs)==0: row.append((.47,.47)); continue
    l,n=nd.label(st[y]); mid=[(abs((np.where(l==j)[0].mean())/W-.47),j) for j in range(1,n+1)]; x=np.where(l==min(mid)[1])[0]; row.append((x[0]/W,x[-1]/W))
print(','.join('vec2(%.3f,%.3f)'%t for t in row))
t=np.full((S,S*2,3),(200,190,215),np.uint8); A=np.asarray(Image.open('game/assets/rift/boss.png')).astype(float); t[:,:S]=(A[...,:3]*A[...,3:]/255+t[:,:S]*(1-A[...,3:]/255)); B=np.asarray(Image.open('game/assets/rift/storm.png')); t[:,S:]=np.where(B[...,3:]>127,B[...,:3],B[...,:3]//2); Image.fromarray(t).save('art/tmp/s.jpg')
