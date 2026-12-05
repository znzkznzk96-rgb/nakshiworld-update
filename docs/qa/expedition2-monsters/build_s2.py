import sys
from PIL import Image, ImageChops
import numpy as np
SRC={'n%02d'%i:'anim' for i in range(1,19)}
for k in ('n06','n09','n18'): SRC[k]='anim2'
def load(d,k): return [Image.open(f'{d}/{k}_{i:02d}.png').convert('RGBA') for i in range(9)]
def flash(im,a):
    arr=np.array(im).astype(float); m=arr[...,3]>0
    arr[...,:3][m]=arr[...,:3][m]*(1-a)+255*a
    return Image.fromarray(arr.astype('uint8'),'RGBA')
def squash(im,sy,sx=1.0,alpha=1.0,dx=0):
    w,h=im.size; bb=im.getbbox() or (0,0,w,h)
    cut=im.crop(bb); nw=max(1,round(cut.width*sx)); nh=max(1,round(cut.height*sy))
    cut=cut.resize((nw,nh),Image.NEAREST)
    if alpha<1:
        a=np.array(cut); a[...,3]=(a[...,3]*alpha).astype('uint8'); cut=Image.fromarray(a,'RGBA')
    out=Image.new('RGBA',(w,h),(0,0,0,0))
    cx=(bb[0]+bb[2])//2+dx; x=cx-nw//2; y=bb[3]-nh
    out.alpha_composite(cut,(max(0,min(w-nw,x)),max(0,y)))
    return out
def shift(im,dx):
    out=Image.new('RGBA',im.size,(0,0,0,0)); out.alpha_composite(im,(dx,0)) if dx>=0 else out.alpha_composite(im.crop((-dx,0,im.width,im.height)),(0,0)); return out
def diff(a,b):
    return int(np.abs(np.array(a).astype(int)-np.array(b).astype(int)).sum())
def normal(k):
    fr=load(SRC[k],k); idle=fr[0]
    p=max(range(1,9),key=lambda i:diff(fr[i],idle))
    w=fr[max(1,round(p*.4))]; j=fr[max(1,round(p*.75))]; a=fr[p]
    hit=shift(flash(idle,.55),-3)
    d1=squash(flash(idle,.4),.88,1.05); d2=squash(idle,.6,1.15,.7)
    return [idle,w,j,a,hit,d1,d2],p
def boss(k):
    fr=load('anim3',k); idle=fr[0]; n=128
    import math
    row_idle=[squash(idle,1+.012*math.sin(i/6*2*math.pi),1-.006*math.sin(i/6*2*math.pi)) for i in range(6)]
    row_att=[fr[i] for i in (0,2,4,5,6,8)]
    row_hit=[shift(flash(idle,a),dx) for a,dx in ((.7,-3),(.55,-4),(.4,-3),(.25,-2),(.1,-1),(0,0))]
    row_dead=[squash(flash(idle,a),s,1+(1-s)*.3,al) for a,s,al in ((.5,.97,1),(.3,.9,1),(.15,.8,.95),(0,.7,.9),(0,.6,.85),(0,.5,.8))]
    sheet=Image.new('RGBA',(n*6,n*4),(0,0,0,0))
    for r,row in enumerate((row_idle,row_att,row_hit,row_dead)):
        for c,f in enumerate(row): sheet.paste(f,(c*n,r*n))
    return sheet
out='/home/claude/mon2/s2out'
picks={}
for i in range(1,19):
    k='n%02d'%i; ps,p=normal(k); picks[k]=p
    bb=ps[0].getbbox();cx=(bb[0]+bb[2])/2;by=bb[3];F=0.7
    for j,f in enumerate(ps):
        g=f.resize((round(128*F),round(128*F)),Image.NEAREST);o=Image.new('RGBA',(128,128),(0,0,0,0))
        o.alpha_composite(g,(round(cx-cx*F),round(by-by*F)));o.save(f'{out}/s2_normal{i:02d}_{j}.png')
for k in ('3R','5R','7R','10R'): boss('b'+k).save(f'{out}/s2_boss{k}.png')
print(picks)
# review sheet
c=Image.new('RGB',(7*100,18*100),(24,30,44))
for i in range(1,19):
    for j in range(7):
        f=Image.open(f'{out}/s2_normal{i:02d}_{j}.png').resize((96,96),Image.NEAREST); c.paste(f,(j*100,(i-1)*100),f)
c.save('/tmp/s2_normals.png')
