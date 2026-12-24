"""Paper-craft UI pieces, cut from the same handmade paper as the Paper World."""
import numpy as np, math
from PIL import Image, ImageDraw, ImageFilter, ImageChops
from scipy import ndimage as nd
O='game/assets/ui/'; S=4
fib=np.asarray(Image.open('art/raw/paper_path.png').convert('L').crop((60,60,1190,1190))).astype(np.float32)
fib=fib-nd.gaussian_filter(fib,22); fib=np.clip(fib/ (fib.std()*3),-1,1)
def paper(w,h,col,k=.07,off=0):
    f=np.tile(fib,(h//1130+2,w//1130+2))[off:off+h,off:off+w]; c=np.array(col,np.float32)
    return np.clip(c[None,None]*(1+k*f[...,None]),0,255)
def poly_mask(w,h,pts):
    im=Image.new('L',(w*S//2,h*S//2)); ImageDraw.Draw(im).polygon([(x*S/2,y*S/2) for x,y in pts],fill=255); return np.asarray(im.resize((w,h),Image.LANCZOS)).astype(np.float32)/255
def comp(size,layers,shadow=(0,7,7,.33)):
    """layers: list of (mask, rgb array)"""
    w,h=size; rgb=np.zeros((h,w,3),np.float32); a=np.zeros((h,w),np.float32)
    for m,c in layers:
        rgb=rgb*(1-m[...,None])+c*m[...,None]; a=a+(1-a)*m
    dx,dy,bl,op=shadow
    sh=nd.gaussian_filter(nd.shift(a,(dy,dx)),bl)*op; A=a+(1-a)*sh
    sc=np.array([70,42,30],np.float32); RGB=(rgb*a[...,None]+sc*(sh*(1-a))[...,None])/np.maximum(A,1e-4)[...,None] if True else rgb
    # rgb above is already premultiplied by coverage of first layer, so un-premultiply
    RGB=np.where(a[...,None]>.999,rgb,RGB)
    return Image.fromarray(np.dstack([np.clip(RGB,0,255),A*255]).astype(np.uint8))
def premul(layers):
    return layers
def cham(x0,y0,x1,y1,c): return [(x0+c,y0),(x1-c,y0),(x1,y0+c),(x1,y1-c),(x1-c,y1),(x0+c,y1),(x0,y1-c),(x0,y0+c)]
L=np.array([-.45,-.9])
def bevel(w,h,outer,inner,col,depth=.2,off=0):
    """facets between two polygons with the same vertex count, shaded by the way they face"""
    out=[]; n=len(outer); cx=sum(p[0] for p in outer)/n; cy=sum(p[1] for p in outer)/n
    out.append((poly_mask(w,h,outer),paper(w,h,col,off=off)))
    for i in range(n):
        q=[outer[i],outer[(i+1)%n],inner[(i+1)%n],inner[i]]; m=np.mean(q,0)-[cx,cy]
        e=np.array(outer[(i+1)%n],float)-outer[i]; nn=np.array([e[1],-e[0]]); nn/=np.linalg.norm(nn)+1e-6
        if nn@m<0: nn=-nn
        k=1+depth*(nn@L); out.append((poly_mask(w,h,q),paper(w,h,np.array(col)*k,off=off+37*i)))
    out.append((poly_mask(w,h,inner),paper(w,h,np.minimum(np.array(col)*1.03,255),off=off+5)))
    return out
def facet(w,h,pts,c,col,depth=.2,edge=None,spread=1.):
    out=[]; 
    if edge is not None: out.append((nd.gaussian_filter(nd.maximum_filter(poly_mask(w,h,pts),9),.8),paper(w,h,edge)))
    n=len(pts)
    out.append((poly_mask(w,h,pts),paper(w,h,col)))
    for i in range(n):
        q=[pts[i],pts[(i+1)%n],c]; m=np.mean(q,0)-np.array(c); m=m/(np.linalg.norm(m)+1e-6)
        k=1+depth*spread*(m@L)+.05*((i%2)*2-1); out.append((poly_mask(w,h,q),paper(w,h,np.clip(np.array(col)*k,0,255),off=29*i)))
    return out
CREAM=(250,234,200); GOLD=(246,190,62); LIL=(205,190,232); TEAL=(52,140,142); CORAL=(222,86,70); BROWN=(84,54,40); RED=(214,58,48); GREY=(196,186,176)
def save(n,im): im.save(O+n+'.png')
for n,c in [('tile',CREAM),('tile_gold',GOLD),('tile_lilac',LIL),('tile_grey',(226,220,212))]:
    w=h=232; save(n,comp((w,h),bevel(w,h,cham(14,10,218,214,30),cham(30,26,202,198,22),c,.17)))
for n,c in [('btn_gold',GOLD),('btn_teal',TEAL),('btn_coral',CORAL),('btn_cream',CREAM),('btn_brown',(140,98,70))]:
    w,h=420,190; save(n,comp((w,h),bevel(w,h,cham(12,10,408,168,34),cham(26,24,394,154,26),c,.2),(0,9,8,.36)))
def torn(x0,y0,x1,y1,amp,seed,step=7):
    r=np.random.default_rng(seed); P=[]
    def side(a,b,nrm):
        n=max(2,int(np.hypot(*(np.subtract(b,a)))/step)); j=r.normal(0,1,n); j=nd.gaussian_filter1d(j,1.1)*amp+nd.gaussian_filter1d(r.normal(0,1,n),6)*amp*2
        for i in range(n): k=i/n; P.append((a[0]+(b[0]-a[0])*k+nrm[0]*j[i],a[1]+(b[1]-a[1])*k+nrm[1]*j[i]))
    side((x0,y0),(x1,y0),(0,1)); side((x1,y0),(x1,y1),(1,0)); side((x1,y1),(x0,y1),(0,1)); side((x0,y1),(x0,y0),(1,0)); return P
w,h=640,640
a=poly_mask(w,h,torn(22,20,618,612,4,1)); b=poly_mask(w,h,torn(30,27,610,604,4,2)); g=poly_mask(w,h,cham(54,52,586,580,26))-poly_mask(w,h,cham(58,56,582,576,24.5))
save('panel',comp((w,h),[(a,paper(w,h,(255,250,238),.05)),(b,paper(w,h,(251,238,210),.06)),(np.clip(g,0,1)*.75,paper(w,h,(214,164,80)))],(0,10,10,.38)))
a=poly_mask(w,h,torn(22,20,618,612,4,3)); b=poly_mask(w,h,torn(30,27,610,604,4,4))
save('panel_dark',comp((w,h),[(a,paper(w,h,(236,226,238),.05)),(b,paper(w,h,(66,50,92),.1))],(0,10,10,.38)))
# ribbon: tails, folds, front
w,h=900,190; lay=[]
for s in (0,1):
    f=(lambda p:[(w-x,y) if s else (x,y) for x,y in p])
    lay+= [(poly_mask(w,h,f([(14,48),(150,48),(150,170),(14,170),(58,109)])),paper(w,h,np.array(CORAL)*(.80 if s else .86))),(poly_mask(w,h,f([(96,148),(150,170),(150,140)])),paper(w,h,np.array(CORAL)*.55))]
lay+= [(poly_mask(w,h,[(96,20),(804,20),(804,148),(96,148)]),paper(w,h,CORAL)),(poly_mask(w,h,[(96,20),(804,20),(804,30),(96,30)]),paper(w,h,np.array(CORAL)*1.14)),(poly_mask(w,h,[(96,138),(804,138),(804,148),(96,148)]),paper(w,h,np.array(CORAL)*.84))]
save('ribbon',comp((w,h),lay,(0,8,7,.33)))
def ngon(n,cx,cy,r,rot=0): return [(cx+r*math.cos(rot+2*math.pi*i/n),cy+r*math.sin(rot+2*math.pi*i/n)) for i in range(n)]
W=224; c=(112,106)
def paw(cx,cy,s,col):
    out=[]
    for x,y,rx,ry in [(0,.28,.36,.30),(-.46,-.10,.15,.2),(-.17,-.36,.15,.21),(.17,-.36,.15,.21),(.46,-.10,.15,.2)]:
        out.append((poly_mask(W,W,[(cx+s*(x+rx*math.cos(k)),cy+s*(y+ry*math.sin(k))) for k in np.linspace(0,2*math.pi,24,endpoint=False)]),paper(W,W,col)))
    return out
co=bevel(W,W,ngon(10,*c,94,.31),ngon(10,*c,70,.31),GOLD,.26); save('coin',comp((W,W),co+paw(112,108,62,(196,128,28))))
hp=[(112,66),(136,34),(172,24),(204,48),(206,88),(186,126),(112,196),(38,126),(18,88),(20,48),(52,24),(88,34)]
save('heart',comp((W,W),facet(W,W,hp,(112,100),RED,.22,(255,240,222)))); save('heart_off',comp((W,W),facet(W,W,hp,(112,100),GREY,.08,(250,244,234))))
st=[p for i in range(5) for p in (ngon(5,*c,96,-math.pi/2)[i],ngon(5,*c,44,-math.pi/2+math.pi/5)[i])]
save('star',comp((W,W),facet(W,W,st,c,GOLD,.24,(255,246,222))))
ar=[(112,14),(200,104),(150,104),(150,198),(74,198),(74,104),(24,104)]
save('arrow',comp((W,W),facet(W,W,ar,(112,110),GOLD,.24,(255,250,236)))); save('arrow_done',comp((W,W),facet(W,W,ar,(112,110),(96,176,120),.2,(255,250,236))))
save('round',comp((W,W),bevel(W,W,ngon(12,*c,98,.26),ngon(12,*c,84,.26),CREAM,.2)))
save('round_gold',comp((W,W),bevel(W,W,ngon(12,*c,98,.26),ngon(12,*c,84,.26),GOLD,.2)))
# icons
def icon(n,polys,cut=()):
    m=np.zeros((W,W),np.float32)
    for p in polys: m=np.maximum(m,poly_mask(W,W,p))
    for p in cut: m=m*(1-poly_mask(W,W,p))
    e=nd.gaussian_filter(nd.maximum_filter(m,7),1.)
    save('i_'+n,comp((W,W),[(e,paper(W,W,(255,246,226))),(m,paper(W,W,BROWN,.12))],(0,3,3,.25)))
C=lambda cx,cy,r,n=28:ngon(n,cx,cy,r)
icon('pause',[[(66,50),(98,50),(98,174),(66,174)],[(126,50),(158,50),(158,174),(126,174)]])
icon('play',[[(72,42),(182,112),(72,182)]]); icon('back',[[(50,112),(122,46),(122,88),(178,88),(178,136),(122,136),(122,178)]])
gear=[p for i in range(8) for p in [(112+r*math.cos(2*math.pi*(i+o)/8),112+r*math.sin(2*math.pi*(i+o)/8)) for r,o in ((56,-.27),(78,-.17),(78,.17),(56,.27))]]
icon('gear',[gear],[C(112,112,26)]); icon('home',[[(112,38),(192,112),(168,112),(168,184),(56,184),(56,112),(32,112)]],[[(96,184),(96,134),(128,134),(128,184)]])
pw=[[(112+78*(x+rx*math.cos(k)),108+78*(y+ry*math.sin(k))) for k in np.linspace(0,2*math.pi,24,endpoint=False)] for x,y,rx,ry in [(0,.34,.44,.38),(-.62,-.10,.2,.27),(-.24,-.5,.2,.28),(.24,-.5,.2,.28),(.62,-.10,.2,.27)]]
icon('paw',pw); icon('cape',[[(84,40),(140,40),(150,70),(188,176),(150,168),(130,188),(110,170),(84,188),(64,170),(36,178),(74,70)]],[[(92,50),(132,50),(112,78)]])
icon('book',[[(28,58),(70,50),(106,64),(106,178),(70,164),(28,172)],[(118,64),(154,50),(196,58),(196,172),(154,164),(118,178)]])
icon('howl',[[(52,30),(86,66),(112,60),(138,66),(172,30),(180,92),(196,124),(160,150),(136,186),(112,196),(88,186),(64,150),(28,124),(44,92)]],[[(66,58),(80,76),(62,86)],[(158,58),(144,76),(162,86)],[(66,108),(96,116),(90,128),(72,122)],[(158,108),(128,116),(134,128),(152,122)],[(98,160),(126,160),(112,176)]])
icon('shuffle',[[(30,66),(80,66),(142,142),(160,142),(160,122),(200,154),(160,188),(160,168),(128,168),(68,92),(30,92)],[(30,142),(68,142),(82,126),(98,146),(80,168),(30,168)],[(112,90),(128,66),(160,66),(160,46),(200,80),(160,112),(160,92),(142,92),(128,110)]])
icon('sound',[[(34,88),(68,88),(110,50),(110,174),(68,136),(34,136)],[(128+40*math.cos(k),112+44*math.sin(k)) for k in np.linspace(-1.1,1.1,16)]+[(128+26*math.cos(k),112+28*math.sin(k)) for k in np.linspace(1.1,-1.1,16)],[(128+68*math.cos(k),112+76*math.sin(k)) for k in np.linspace(-1.1,1.1,16)]+[(128+54*math.cos(k),112+60*math.sin(k)) for k in np.linspace(1.1,-1.1,16)]])
icon('lock',[[(54,100),(170,100),(170,186),(54,186)],[(70,104),(70,72)]+[(112+42*math.cos(k),72+36*math.sin(k)) for k in np.linspace(math.pi,2*math.pi,18)]+[(154,104),(134,104),(134,74)]+[(112+22*math.cos(k),74+18*math.sin(k)) for k in np.linspace(0,-math.pi,14)]+[(90,104)]],[C(112,138,12)])
icon('check',[[(40,116),(66,90),(98,124),(160,52),(188,78),(100,174)]]); icon('cross',[[(56,78),(78,56),(112,90),(146,56),(168,78),(134,112),(168,146),(146,168),(112,134),(78,168),(56,146),(90,112)]])
icon('up',[[(112,36),(184,112),(136,112),(136,184),(88,184),(88,112),(40,112)]]); icon('music',[[(84,52),(170,36),(170,150),(152,150),(152,72),(102,82),(102,168),(84,168)],C(80,166,24),C(148,150,24)]); icon('voice',[[(40,56),(184,56),(184,144),(112,144),(74,184),(78,144),(40,144)]],[C(80,100,9),C(112,100,9),C(144,100,9)])
