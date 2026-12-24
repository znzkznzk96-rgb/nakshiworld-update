# 6번 우주 바다
import sys,cv2
from spot import *
SRC=(802,1961);W,H=308,752;WL=429;HZ=321;PX=W/802
def sprite(name,tones,out,key,n=26,dark=1.35,scale=PX,light=None):
    b=Image.open(ART+f'bg/{name}.png').convert('RGBA');w,h=round(b.width*scale),round(b.height*scale);al=np.asarray(b)[...,3]>128;bg=Image.new('RGBA',b.size,(24,10,60,255));bg.alpha_composite(b);q,p=redot(bg,w,h,n,mask=al,dark=dark);m=cover(al,w,h)
    for t in range(4):save(tone(p,*tones[t])[q],m,f'{out}/5_{key}_{t}.png')
    print(name,b.size,(w,h))
def main(out):
    im=Image.open(ART+'bg/space_base.png').convert('RGB');a=np.asarray(im).astype(int);Y,X=np.mgrid[0:1961,0:802]
    L=a@LW;rowbg=np.median(L[:,20:110],1)[:,None];disc=np.hypot(X-494,Y-742)<232.5;th=np.deg2rad(71.64);u=(X-462.4)*np.cos(th)+(Y-686.7)*np.sin(th);v=-(X-462.4)*np.sin(th)+(Y-686.7)*np.cos(th);el=np.hypot(u/61.8,v/375.2);ring=(el<1)&(el>.735)   # 고리는 타원 띠
    pl_s=(disc|ring)&(Y<836);rock_s=(Y>795)&(Y<905)&(X>540)&(a[...,0]>a[...,1]+18)&(L<150)&((Y>=836)|(L<rowbg*.9))
    rock_s=cv2.morphologyEx(rock_s.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5),np.uint8));n,lb,st,_=cv2.connectedComponentsWithStats(rock_s);rock_s=np.isin(lb,[k for k in range(1,n) if st[k,4]>120])
    R=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None];rock=cover(rock_s,W,H,.45);planet=cover(pl_s,W,H,.4)&(R<HZ)&~rock;sky=(R<HZ)&~planet&~rock;sea=(R>=HZ)&(R<WL)&~rock
    qp,pp=redot(im,W,H,48,mask=pl_s,dark=1.);qr,pr=redot(im,W,H,18,mask=rock_s,dark=1.3)
    S=dict(i=5,W=W,H=H,WL=WL,HZ=HZ,sky=sky,sky_h=HZ,sea=sea)
    S['SKY']=[[(0,'0c1440'),(.35,'27336e'),(.62,'4f5aa4'),(.84,'a98ac8'),(1,'ffc6c8')],[(0,'0a2a86'),(.35,'1450c0'),(.65,'2c86ea'),(.86,'6cc4ff'),(1,'c0f4ff')],
              [(0,'1a0c46'),(.32,'4a1670'),(.6,'a02c82'),(.82,'f0607a'),(1,'ffb870')],[(0,'03041a'),(.4,'0a0a38'),(.72,'1a1562'),(.92,'3c1f92'),(1,'7a34c0')]]
    S['SEA']=[[(0,'ffc8c4'),(.12,'b79ac8'),(.45,'6480b8'),(1,'3a5c9c')],[(0,'b0f4ff'),(.12,'4cc0f6'),(.45,'1a8ce4'),(1,'0c68c8')],[(0,'ffb070'),(.14,'e2627e'),(.45,'8c3a86'),(1,'502872')],[(0,'6a3cb4'),(.14,'3038a0'),(.45,'16308a'),(1,'0c2068')]]
    S['DEEP']=[[(0,'4e74b0'),(.12,'3a5c9a'),(.42,'28427c'),(.75,'1a2c5c'),(1,'101d42')],[(0,'128ce0'),(.12,'0a72cc'),(.42,'0850a4'),(.75,'063476'),(1,'04204e')],[(0,'6c3486'),(.12,'522a74'),(.42,'3a1e5a'),(.75,'261440'),(1,'180d2c')],[(0,'12308a'),(.12,'0c2472'),(.42,'081752'),(.75,'050e36'),(1,'030822')]]
    pt=[('8a90d0','ffe0dc',1.02,.72),('a0e0ff','ffffff',1.12,.86),('d060a0','ffd08a',1.08,.95),('b0a0ff','ffffff',.98,1.05)]
    rt=[('8088c0','ffd0d0',1.05,.7),('a0c0ff','ffffff',1.25,.8),('a04a80','ffa878',1.08,.9),('7a70e0','c0a0ff',.92,1.)]
    fogm=smooth(HZ-46,HZ,R)*.9
    S['land']=[dict(q=qp,p=pp,m=planet,tone=pt,fog=fogm,fogcol=['f4b4c4','a4ecff','ff8a78','5a2cae'],fogk=(.62,.5,.45,.35)),dict(q=qr,p=pr,m=rock,tone=rt)]
    def on_sky(t,rgb,c):
        m=c['R']<HZ+1;stars(rgb,m,(150,70,190,420)[t],131+t,('7a88e0','b8d0ff','ffffff','ffd0f4'),fade=(.7,.55,.8,1.)[t])
        glow(rgb,m,190,285,(122,130,126,118)[t],(118,126,122,114)[t],('ffe0f0','d8fbff','ffb0a0','6a7cff')[t],5)
        if t==NIGHT:   # 밤에만 흐르는 오로라 띠
            for k,(y0,col) in enumerate(((150,'38e0c0'),(186,'8a5cff'))):
                yy=y0+14*np.sin(c['C']*.035+k)+7*np.sin(c['C']*.09+k*2);d=(c['R']-yy)/34;f=np.where(d>0,np.clip(1-d*2.4,0,1),np.clip(1+d*.9,0,1))*(.55+.45*np.sin(c['C']*.31+k)*np.sin(c['C']*.13));ks=np.floor(np.clip(f,0,1)*4+c['bay']*.8)/4;rgb[:]=np.where((m&(ks>0))[...,None],mix(rgb,hx(col),ks[...,None]*.42),rgb)
    S['on_sky']=on_sky
    def on_sea(t,rgb,c):
        g=np.random.default_rng(150+t)
        for _ in range(150):
            y=int(HZ+2+(WL-HZ-4)*g.random()**.9);u=(y-HZ)/(WL-HZ);w=int(4+g.random()*(5+20*u));x=int(g.random()*W);s=slice(x,min(W,x+w));ok=sea[y,s];rgb[y,s][ok]=mix(rgb[y,s][ok],hx(('ffe0dc','d0fbff','ffb48c','6a78e8')[t]),.20*(1-u*.4))
        glitter(rgb,sea,190,HZ,WL,('ffe8e4','ecffff','ffd090','b080ff')[t],160+t,2,(18,22),.55)
    S['on_sea']=on_sea
    sprite('space_platform',[('7078b8','ffd4d4',.95,.75),('d8e4ff','ffffff',1.06,.9),('8a3c80','ffb07c',1.0,.95),('6a64c8','b8a0ff',.80,1.)],out,'plat')
    sprite('space_rock_refl',rt,out,'refl',n=16,dark=1.)
    sprite('space_moon',[('b0b0e0','ffe8e8',1,.8),('d8e8ff','ffffff',1.05,.8),('d090b0','ffe0b0',1,.9),('ffffff','ffffff',1,1)],out,'moon',n=12,dark=1.,scale=.3)
    return compose(S,out)
if __name__=='__main__':sheet(main(sys.argv[1]),sys.argv[1]+'/5.png')
