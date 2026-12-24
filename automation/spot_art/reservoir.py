# 1번 저수지
import sys
from spot import *
SRC=(803,1959);W,H=270,660;WL=round(998*H/1959);HZ=round(714*H/1959);DROP=42   # DROP: 물속 바닥을 내린 칸 수
def source():
    im=Image.open(ART+'bg/reservoir_layers/base.png').convert('RGB');a=np.asarray(im).copy();b=a.copy()
    # 게임 셰이더가 지우던 앞기둥 자리를 그대로 굽는다
    X=(np.arange(803)+.5)/803*540;Y=(np.arange(1959)+.5)/1959*1320;xs=np.nonzero((X>=151)&(X<179))[0];ys=np.nonzero((Y>=545)&(Y<655))[0]
    for x in xs:b[ys,x]=a[ys,min(802,int((134+(X[x]-151)%14)/540*803))]
    return Image.fromarray(b)
def layers():
    im=source();sky=flood_sky(im,[(400,10),(20,300),(780,300)],2);return im,sky

from PIL import ImageDraw
def poly(pts):
    m=Image.new('L',SRC,0);ImageDraw.Draw(m).polygon(pts,fill=255);return np.asarray(m)>0
SKY=[[(0,'1b2a5c'),(.3,'3d4790'),(.55,'8a69ab'),(.76,'e58ea2'),(.9,'ffbf98'),(1,'ffdcae')],
     [(0,'1c74ec'),(.4,'3a97fb'),(.72,'74bffd'),(1,'c3eaff')],
     [(0,'2b2266'),(.3,'5d2c80'),(.55,'b2437c'),(.76,'ee7452'),(.9,'ffae5a'),(1,'ffd888')],
     [(0,'060e30'),(.35,'0c1c52'),(.7,'1a367e'),(1,'3560b0')]]
SEA=[[(0,'f3b4a8'),(.18,'c48fb4'),(.5,'6f77b8'),(1,'3a5aa4')],[(0,'6fbcff'),(.12,'2f97fb'),(.5,'1585f5'),(1,'0a74e8')],
     [(0,'ffb469'),(.16,'e07a62'),(.45,'9a4c83'),(1,'4a3580')],[(0,'3a62ae'),(.2,'1f4488'),(.6,'14316e'),(1,'0f285e')]]
DEEP=[[(0,'5d8cc4'),(.1,'3f6fb0'),(.35,'2c5096'),(.7,'1d3470'),(1,'142650')],[(0,'12b4dc'),(.1,'069fda'),(.35,'0277cf'),(.7,'0552ae'),(1,'053a86')],
      [(0,'9a6aa4'),(.1,'6f4c96'),(.35,'463a86'),(.7,'2b2864'),(1,'1b1b48')],[(0,'235a9c'),(.1,'1a4a8a'),(.35,'11366e'),(.7,'0b2450'),(1,'07183a')]]
LINE=['ffe0d0','8ff2ff','ffd9a0','7fb4f0']
# 땅: (그늘빛, 밝은빛, 세기, 채도, 먼 산이 묻히는 하늘빛, 묻히는 정도)
FAR=[('5a5fa8','ffc0b0',.96,.75,'d99ab0',.34),('ffffff','fffdf0',1.05,1.12,'8fd0ff',.0),('5a3f90','ffa45e',1.02,.95,'d9685e',.26),('2f4c84','7ba2e0',.72,.75,'1c3c78',.30)]
NEAR=[('6a6cb0','ffd2bc',.92,.85),('ffffff','fffaf0',1.06,1.1),('6a4a94','ffb070',1.04,1.05),('3a559c','84a4e0',.72,.75)]
FLOOR=[('4a62a8','a8b4d8',.80,.7),('d8ecff','fffdf4',1.02,1.05),('5a4694','d08a90',.78,.8),('2a4c94','7aa6e0',.62,.7)]
def build(out):
    im,sky_s=layers();a=np.asarray(im).astype(int);Y,X=np.mgrid[0:1959,0:803]
    hut=poly([(0,508),(192,598),(190,622),(180,632),(182,702),(136,702),(132,640),(128,714),(128,716),(0,716)])
    wood=(Y>=714)&(Y<940)&(X<385)&((a[...,0]>a[...,2]*.92)|(a.sum(2)<130))&~((Y>905)&(a[...,2]>120))
    near_s=(hut&(Y<716))|wood;floor_s=(Y>1002)&~flood_sky(im,[(400,1100),(60,1200),(740,1200),(400,1500)],2)
    import cv2   # 오두막 외곽선 바깥에 남은 산·하늘 조각을 뺀다
    fr=(hut&(a.sum(2)>150)).astype(np.uint8);nl,lb=cv2.connectedComponents(fr,connectivity=4);ed=hut&~cv2.erode(hut.astype(np.uint8),np.ones((3,3),np.uint8)).astype(bool)&(X>0)
    for k in np.unique(lb[ed&(lb>0)]):near_s&=~((lb==k)&(a[...,2]>a[...,0]+12))
    sky=cover(sky_s,W,H);near=cover(near_s,W,H,.45);R=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None]
    qf,pf=redot(im,W,H,56,mask=(Y<716)&~sky_s&~near_s,dark=1.05);qn,pn=redot(im,W,H,44,mask=near_s,dark=1.5);qb,pb=redot(im,W,H,40,mask=floor_s&(Y>1250),dark=1.4)
    floor=cover(floor_s,W,H)&(R>420)
    # 앞기둥을 지운 자리에 남은 자국을 판자로 메운다
    for x in range(74,91):
        for y in range(262,322):
            sx=60+(x-74)%14;near[y,x]=near[y,sx] if 280<=y<300 else False;qn[y,x]=qn[y,sx]
    far=(R<HZ)&~sky&~near;sea=(R>=HZ)&(R<WL)&~near
    refl=np.asarray(im.resize((W,H),Image.BOX)).astype(float)@LW;base=np.median(refl[:,140:],1)[:,None]*np.ones((1,W));wide=near.copy()
    for _ in range(2):wide|=np.roll(wide,1,1)|np.roll(wide,-1,1)
    refl[wide]=base[wide];rel=np.clip((refl-base)/90,-.6,.5)*(1-.4*smooth(110,170,np.arange(W)))[None];rel[262:300,72:92]=0;rel[300:,74:91]=rel[300:,58:75]
    bay=bayer(H,W);outs=[]
    for t in range(4):
        rgb=np.zeros((H,W,3));v=R/(HZ-22);rgb[:]=bands(SKY[t],v,(20,16,20,16)[t],.4);hz=sky|far
        if t==NIGHT:stars(rgb,R<HZ,190,11)
        if t==DAWN:stars(rgb,R<95,46,12,fade=.6);glow(rgb,R<HZ,136,176,120,60,'fff0c0')
        if t==DUSK:glow(rgb,R<HZ,48,176,130,86,'ffe9a0',6)
        cc=[('ffd9d0','d79ab8','a878ae'),('ffffff','dff2ff','a9d6fb'),('ffcf86','e8745c','96447c'),('4a68a8','2c4680','1d3468')][t]
        for i,(cx,cy,w,h) in enumerate(((36,150,64,9),(110,161,52,6),(226,158,70,8),(168,140,40,5),(82,128,34,4))):cloud(rgb,R<HZ,cx,cy,w,h,cc,40+i,.9)
        skyimg=rgb.copy()
        # 먼 산과 마을
        s,l,e,sa,fog,fa=FAR[t];f=tone(pf,s,l,e,sa)[qf];depth=np.clip((HZ-R)/70,0,1)[...,None];f=mix(f,hx(fog),np.clip(fa*(.35+.9*depth),0,.8));rgb[far]=f[far]
        # 수면: 단으로 끊은 색 + 원래 그림의 물결·기둥 비침
        u=(R-HZ)/(WL-HZ);s0=bands(SEA[t],u,13,.5);s1=np.clip(s0*(1+np.round(rel*8)/8)[...,None],0,255);rgb[sea]=s1[sea]
        if t in(DAWN,DUSK):   # 해가 비친 길
            cx=(136,48)[t==DUSK];cx=max(cx,150 if t==DUSK else 0);g=np.random.default_rng(5+t)
            for y in range(HZ+1,WL-2):
                for _ in range(2):
                    k=(y-HZ)/(WL-HZ);wd=int(3+g.random()*(6+16*k));x=int(cx+g.normal(0,5+20*k)-wd/2);m=slice(max(0,x),min(W,x+wd))
                    if g.random()<.62-.3*k:ok=sea[y,m];rgb[y,m][ok]=mix(rgb[y,m][ok],hx(('ffe6cf','ffd98a')[t==DUSK]),.62-.3*k)
        s,l,e,sa=NEAR[t];nr=tone(pn,s,l,e,sa);warm=tone(pn,'b06a3a','ffdf9c',1.12,1.1);full=nr[qn]
        if t!=DAY:   # 매달린 등불: 도트로 끊긴 세 단계 불빛
            d=np.hypot((C-54)/62,(R-232)/50);k=np.clip((1.12-d)*3.2,0,3);k=np.floor(k+bay*.8)/3*(1,0,.75,1)[t]*(.55 if t==DAWN else 1);full=mix(full,warm[qn],np.clip(k,0,1)[...,None]);rgb[far]=mix(rgb,hx('ffb45a'),(np.clip(k,0,1)*.0)[...,None])[far]
        rgb[near]=full[near]
        # 물속
        dv=(R-WL)/(H-WL-6);dv=dv+.035*((C-135)/135)**2;w=bands(DEEP[t],dv,17,.45);under=R>=WL;rgb[under]=w[under]
        s,l,e,sa=FLOOR[t];fl=tone(pb,s,l,e,sa)[qb];sh=np.zeros((H,W),bool);sh[DROP:]=floor[:-DROP];fs=np.zeros_like(rgb);fs[DROP:]=fl[:-DROP]
        far_k=np.clip((585-R)/110,0,1);fs=mix(fs,w,np.floor((far_k*.62+.10)*6+bay*.6)[...,None]/6*.95);rgb[sh]=fs[sh]
        rgb[WL]=hx(LINE[t]);rgb[WL+1]=mix(rgb[WL+1],hx(LINE[t]),.35)
        save(skyimg,np.ones((H,W),bool),f'{out}/0_sky_{t}.png');save(rgb,~sky,f'{out}/0_land_{t}.png');outs.append(np.where(sky[...,None],skyimg,rgb))
    return outs
def sheet(outs,path,s=2):
    h,w=outs[0].shape[:2];o=Image.new('RGB',(4*(w*s+6),h*s))
    for i,a in enumerate(outs):o.paste(Image.fromarray(np.clip(a,0,255).astype('uint8')).resize((w*s,h*s),0),(i*(w*s+6),0))
    o.save(path)
if __name__=='__main__':sheet(build(sys.argv[1]),sys.argv[1]+'/0.png')
