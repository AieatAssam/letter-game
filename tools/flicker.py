"""flicker.py files... : for consecutive frames, find blocks that jump and jump back (A,B,A): real motion does not, flicker does"""
import sys, numpy as np; from PIL import Image
fs=sys.argv[1:]; im=[np.asarray(Image.open(f).convert('L').resize((295,639) if Image.open(f).size[0]<Image.open(f).size[1] else (640,480),Image.BOX)).astype(np.float32) for f in fs]
worst=[]
for i in range(1,len(im)-1):
    a,b,c=im[i-1],im[i],im[i+1]; f=np.minimum(np.abs(b-a),np.abs(b-c))-np.abs(a-c); f=np.clip(f,0,None)
    H,W=f.shape; g=f[:H//12*12,:W//12*12].reshape(H//12,12,W//12,12).mean((1,3)); k=np.unravel_index(g.argmax(),g.shape); worst.append((round(float(g.max()),1),i,k[1]*12+6,k[0]*12+6)); 
    d=np.abs(b-a).mean(); 
worst.sort(reverse=True); print('mean step',round(float(np.mean([np.abs(im[i+1]-im[i]).mean() for i in range(len(im)-1)])),2),'worst (score,frame,x,y of a 295-wide or 640-wide image)',worst[:5])
