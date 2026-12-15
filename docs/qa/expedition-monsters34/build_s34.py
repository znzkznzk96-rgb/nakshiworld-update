import sys,math
sys.path.insert(0,'/home/claude/mon3')
from PIL import Image
import numpy as np
src=open('/home/claude/nakshiworld-update/docs/qa/expedition2-monsters/build_s2.py').read()
ns={}
exec(src.split("out='/home/claude/mon2")[0].replace("SRC={'n%02d'%i:'anim' for i in range(1,19)}","SRC={}").replace("for k in ('n06','n09','n18'): SRC[k]='anim2'",""),ns)
ns['load']=lambda d,k:[Image.open(f'{d}/{k}_{i:02d}.png').convert('RGBA') for i in range(9)]
out='/home/claude/nakshiworld-update/game/art/expedition'
for ch in (3,4):
    d=f'/home/claude/mon3/anim{ch}'
    for i in range(1,12):
        k='n%02d'%i;ns['SRC'][k]=d
        ps,p=ns['normal'](k)
        bb=ps[0].getbbox();cx=(bb[0]+bb[2])/2;by=bb[3];F=0.7
        for j,f in enumerate(ps):
            g=f.resize((round(128*F),round(128*F)),Image.NEAREST);o=Image.new('RGBA',(128,128),(0,0,0,0))
            o.alpha_composite(g,(round(cx-cx*F),round(by-by*F)));o.save(f'{out}/s{ch}_normal{i:02d}_{j}.png')
    src_b=ns['boss'].__code__
    for k in ('3R','5R','7R','10R'):
        ns['boss'].__globals__['load']=lambda _d,kk,d=d:[Image.open(f'{d}/{kk}_{i:02d}.png').convert('RGBA') for i in range(9)]
        ns['boss']('b'+k).save(f'{out}/s{ch}_boss{k}.png')
print('ok')
