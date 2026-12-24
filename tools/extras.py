"""extras.py world : hats, capes, girl's hair, wolf stages (capes sit close together so cut without joining)"""
import sys; sys.path.insert(0,'tools'); import cut, os
w=sys.argv[1]
for sheet,out,names in [('hero_extras','hero',['head_girl','hat_explorer','hat_flower','hat_crown','hat_fox','cape_star','cape_patch','cape_leaf']),
                        ('wolf_extras','wolf',['head_pup','tail_pup','body_guard','head_storm','body_storm','tail_storm'])]:
    r=cut.key(f'art/raw/{sheet}_{w}.png')
    for j in (3,2,1,0):
        l,p=cut.parts(r,.004,j) if j else cut.parts(r,.004,1)
        if len(p)==len(names): break
    print(sheet,len(p),[t[1][1].start for t in p])
    if len(p)!=len(names): continue
    for t,n in zip(p,names):
        c,b=cut.crop(r,l,t); c.save(f'game/assets/{w}/{out}/{n}.png'); print(n,c.size,b)
