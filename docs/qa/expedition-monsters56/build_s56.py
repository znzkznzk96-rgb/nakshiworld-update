# 5·6장 적: 기본 그림 1장에서 7포즈(일반)·6x4 시트(보스)를 만든다(걷기 없음, 공격은 앞으로 찌르기).
import sys
from PIL import Image
src=open('/home/claude/nakshiworld-update/docs/qa/expedition2-monsters/build_s2.py').read()
ns={}
exec(src.split("out='/home/claude/mon2")[0],ns)
flash,squash,shift=ns['flash'],ns['squash'],ns['shift']
BASE='/home/claude/nakshiworld-update/docs/qa/expedition-monsters56';OUT='/home/claude/nakshiworld-update/game/art/expedition'
def big(k,ch):
    f=Image.open(f'{BASE}/base{ch}/{k}.png').convert('RGBA')
    return f.resize((128,128),Image.NEAREST) if f.width<128 else f
def lunge(idle,dx,sy=1.0,sx=1.0):
    return shift(squash(idle,sy,sx),dx)
def normal(idle):
    w=lunge(idle,3,.96,1.03); j=lunge(idle,-5,1.03,.98); a=lunge(idle,-11,1.0,1.04)
    hit=shift(flash(idle,.55),-3)
    d1=squash(flash(idle,.4),.88,1.05); d2=squash(idle,.6,1.15,.7)
    return [idle,w,j,a,hit,d1,d2]
def boss(idle):
    import math
    n=128
    row_idle=[squash(idle,1+.012*math.sin(i/6*2*math.pi),1-.006*math.sin(i/6*2*math.pi)) for i in range(6)]
    row_att=[shift(idle,d) for d in (0,4,-3,-10,-6,0)]
    row_hit=[shift(flash(idle,a),dx) for a,dx in ((.7,-3),(.55,-4),(.4,-3),(.25,-2),(.1,-1),(0,0))]
    row_dead=[squash(flash(idle,a),s,1+(1-s)*.3,al) for a,s,al in ((.5,.97,1),(.3,.9,1),(.15,.8,.95),(0,.7,.9),(0,.6,.85),(0,.5,.8))]
    sheet=Image.new('RGBA',(n*6,n*4),(0,0,0,0))
    for r,row in enumerate((row_idle,row_att,row_hit,row_dead)):
        for c,f in enumerate(row): sheet.paste(f,(c*n,r*n))
    return sheet
for ch in (5,6):
    for i in range(1,12):
        idle=big('n%02d'%i,ch);ps=normal(idle)
        bb=ps[0].getbbox();cx=(bb[0]+bb[2])/2;by=bb[3];F=0.7
        for j,f in enumerate(ps):
            g=f.resize((round(128*F),round(128*F)),Image.NEAREST);o=Image.new('RGBA',(128,128),(0,0,0,0))
            o.alpha_composite(g,(round(cx-cx*F),round(by-by*F)));o.save(f'{OUT}/s{ch}_normal{i:02d}_{j}.png')
    for k in ('3R','5R','7R','10R'): boss(big('b'+k,ch)).save(f'{OUT}/s{ch}_boss{k}.png')
print('ok')
