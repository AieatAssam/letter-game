#!/bin/zsh
# crop.sh out x y w h cols files...
cd ${0:A:h}/..; tools/py.sh - "$@" <<'P'
import sys; from PIL import Image
o,x,y,w,h,c=sys.argv[1],*map(int,sys.argv[2:7]); fs=sys.argv[7:]; r=-(-len(fs)//c); im=Image.new('RGB',(c*w,r*h))
for i,f in enumerate(fs): im.paste(Image.open(f).convert('RGB').crop((x,y,x+w,y+h)),(i%c*w,i//c*h))
im.save(o,quality=92)
P
