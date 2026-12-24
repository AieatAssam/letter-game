"""contact sheet: sheet.py out.jpg cols cellw img..."""
import sys
from PIL import Image
o,c,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); f=sys.argv[4:]
ims=[]
for p in f:
    i=Image.open(p).convert('RGBA'); i=i.resize((w,max(1,int(i.height*w/i.width)))); b=Image.new('RGBA',i.size,(120,125,130,255)); b.alpha_composite(i); ims.append(b.convert('RGB'))
rows=[ims[k:k+c] for k in range(0,len(ims),c)]; H=sum(max(i.height for i in r) for r in rows)
s=Image.new('RGB',(c*w,H)); y=0
for r in rows:
    for k,i in enumerate(r): s.paste(i,(k*w,y))
    y+=max(i.height for i in r)
s.save(o,quality=88)
