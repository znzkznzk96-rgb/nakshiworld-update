#!/usr/bin/env python3
"""5번 낚시터의 두 구역 배경. 정전 구역은 밤 사무실의 불을 끈 그림과 랜턴이 비칠 때의 그림 두 장, 해구는 벽과 바닥이 뜯겨 나간 사무실과 절벽이다.
사용: python3 automation/deep_art/scene.py <사무실 배경이 든 game 폴더>   → game/art/deep/{dark,lit,trench}.png (413×1005, 원래 배경과 같은 칸)"""
import os,sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
SRC=os.path.join(sys.argv[1] if len(sys.argv)>1 else os.path.join(os.path.dirname(__file__),'..','..','game'),'art','bg','spots');OUT=os.path.join(os.path.dirname(__file__),'..','..','game','art','deep');os.makedirs(OUT,exist_ok=True)
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16+1/32
W,H,SEA=413,1005,574;yy,xx=np.mgrid[0:H,0:W].astype(float);D=np.tile(B4,(H//4+1,W//4+1))[:H,:W]
land=lambda i:np.array(Image.open(os.path.join(SRC,'4_land_%d.png'%i)).convert('RGB')).astype(float)
def noise(s,seed,h=H,w=W):
    r=np.random.default_rng(seed).random((int(h/s)+4,int(w/s)+4));return nd.zoom(r,(h/(r.shape[0]-1),w/(r.shape[1]-1)),order=3)[:h,:w]
def ramp(l,cols):
    c=np.array([[int(q[i:i+2],16) for i in(0,2,4)] for q in cols],float);return c[np.clip(np.floor(l*(len(c)-1)+D*.9),0,len(c)-1).astype(int)]
def save(a,name,n):
    im=Image.fromarray(np.clip(a,0,255).astype(np.uint8));im=im.quantize(n,method=Image.MEDIANCUT,dither=0,kmeans=2) if n else im;im.save(os.path.join(OUT,name+'.png'));print(name,im.size)
night,day=land(3),land(1);lum=lambda a:a@np.array([.3,.59,.11])
# ── 정전: 푸르스름한 어둠에 윤곽만 남는다. 비상구 등과 그 둘레만 초록으로 산다
L=lum(night);edge=np.clip((L-nd.gaussian_filter(L,2.2))/40,-.4,1);k=np.clip(L/255*.56+edge*.22,0,1);dark=ramp(k,['02040a','050a15','0a1424','101e33','182a42','243a52']);dark[SEA+2:]=night[SEA+2:]*np.array([.34,.42,.52])
SIGN=(slice(296,310),slice(153,184));HUNG=(slice(331,345),slice(262,293))      # 문 위의 등은 게임 글판에 가려서, 천장 줄에 매단 등을 하나 더 단다
for x in(267,287):dark[232:331,x]=(30,44,62)
dark[329:347,260:295]=(6,10,14);dark[HUNG]=day[SIGN];d=np.hypot((xx-277),(yy-338)*1.1);g=np.exp(-(d/34)**2)*.8+np.exp(-(d/78)**2)*.25;g=np.floor(g*7+D)/7;m=yy<SEA;out=~np.zeros((H,W),bool);out[HUNG]=False
dark=np.where((m&out)[...,None],dark+g[...,None]*(np.array([10,90,52])+night*np.array([.10,.62,.36])),dark)
for x0,x1 in((213,240),(249,276),(321,348),(369,395)):      # 꺼진 모니터 가운데 하나만 희미하게 살아 있다
    if x0==249:s=(slice(414,432),slice(x0,x1));dark[s]=dark[s]*.4+day[s]*np.array([.25,.55,.45])
save(dark,'dark',0)
# ── 랜턴이 비칠 때: 밤 그림을 누런 빛으로
lit=day*np.array([.86,.70,.44])*.92;lit[SEA:]=night[SEA:];save(lit,'lit',96)
# ── 해구
rock=['03090f','071722','0c2632','143a45','24565c','418079','78ad94']
def cliff(base,far,seed,shade,step,y0=0):
    """옆에서 내려오는 바위벽: 층마다 들쭉날쭉한 턱, 윗면은 밝고 밑은 어둡다. base(y)=벽 두께"""
    nn=noise(34,seed);n2=noise(20,seed+1);n3=noise(8,seed+2);n4=noise(3.2,seed+3);row=(yy+nn*44)/step;f=row%1;j=np.sin(np.floor(row)*12.9+seed)*43758.5;j=j-np.floor(j);rim=base+24*(j-.5)+20*(nn-.5);d=rim-far;hgt=np.clip(d,0,24)*.9+n3*8+n4*2.4+n2*13;gy,gx=np.gradient(nd.gaussian_filter(hgt,.7));return d,.40-gy*.34,gx,f,n2,shade
t=trench=np.zeros((H,W,3));v=np.clip((yy-SEA)/(H-SEA),0,1);sky=np.array([9,46,56.])*(1-np.clip(v*1.2,0,1)[...,None]**.75)+np.array([1,4,12.])*np.clip(v*1.2,0,1)[...,None]**.75;trench[:]=sky
sh=np.exp(-((xx-250)/70)**2)*np.clip(1-v*1.5,0,1)**1.6;sh=np.floor(sh*6+D)/6;trench+=sh[...,None]*np.array([12,34,32])
def walls(img,deep,top):
    for wd,shade,seed,step in((92,.46,5,26),(60,.76,9,24),(34,1.05,13,22)):
        for side in(0,1):
            dist=xx if side==0 else W-1-xx;w=wd*(1.12-.55*deep)+(26 if side==0 and wd<90 else 0)*np.clip(1-deep*2.6,0,1);d,l,gx,f,n2,s=cliff(w,dist,seed+side*31,shade,step);l=(l-.06+(gx if side else -gx)*.10+.36*np.exp(-f*7)-.34*(f>.9))*(1-deep*.80)*s;q=(d>0)&top;img[q]=ramp(np.clip(l,0,1),rock)[q];moss=q&(f<.10)&(n2>.52)&(deep<.6);img[moss]=img[moss]*.4+np.array([40,150,116])*.6*(1-deep[moss])[:,None]
walls(trench,v,yy>=SEA)
rg=np.random.default_rng(4)
for x,y,s in((262,655,1.),(150,742,.85),(300,836,.72),(208,905,.55)):      # 가라앉는 책상들
    an=rg.uniform(-.7,.7);u=((xx-x)*np.cos(an)+(yy-y)*np.sin(an))/s;w=(-(xx-x)*np.sin(an)+(yy-y)*np.cos(an))/s;top=(np.abs(u)<31)&(np.abs(w)<2.6);dr=(u>7)&(u<28)&(w>2)&(w<17);q=top|((np.abs(np.abs(u)-26)<1.9)&(w>0)&(w<25))|dr;fog=1-(y-SEA)/(H-SEA)*.8;trench[q]=trench[q]*.5+np.array([46,62,54])*.62*fog;e=top&(w<-1);trench[e]=trench[e]*.4+np.array([126,160,132])*.6*fog;e=dr&(np.abs((w-2)%7)<1);trench[e]*=.6
# 물 위: 밤 사무실을 어둡게 깔고, 창이 있던 오른쪽 벽을 뜯어낸다. 뚫린 곳에는 바닷물이 벽처럼 서 있다
up=np.where((yy<SEA)[...,None],ramp(np.clip(L/255*.62+edge*.22,0,1),['04070d','0a121b','131f2a','20303a','33474c','4d645f','6f8878']),0);up=up*.72+night*np.array([.30,.36,.36])
e1,e2,e3=noise(38,21),noise(12,22),noise(4,23);hx=(xx-318)/122;hy=(yy-318)/(150+0*yy);hole=(np.abs(hx)**2.4+np.abs(hy)**2.8+ (e1-.5)*.95+(e2-.5)*.42+(e3-.5)*.14)<1;hole|=(xx>300)&(yy>120)&(yy<430)&((xx-300)/60+(e1-.5)*2+(e2-.5)>.9);hole&=(yy<470)&(yy>70)
far=np.clip((yy-90)/380,0,1);deepsea=np.array([10,54,66.])*(1-far[...,None])+np.array([2,14,26.])*far[...,None];gl=np.exp(-(((xx-330)/90)**2+((yy-190)/110)**2));gl=np.floor(gl*6+D)/6;deepsea+=gl[...,None]*np.array([16,52,50])
for wd,c,seed in((150,.20,41),(110,.10,47)):      # 뚫린 벽 너머로 이어지는 먼 절벽
    ridge=300+seed%7*8+70*(noise(46,seed)-.5)+46*(noise(15,seed+2)-.5)+ (np.abs(xx-330)*-.55 if wd==150 else np.abs(xx-350)*-.95+70);q=yy>ridge;deepsea[q]=ramp(np.clip(c+.16*np.exp(-(yy-ridge)/9)+.10*(noise(6,seed+3)-.5),0,1),rock)[q]
for _ in range(60):
    x,y=rg.integers(200,W),rg.integers(90,460);deepsea[y,x]+=np.array([40,90,84])*rg.random()
cau=np.abs(noise(17,61)-.5)+np.abs(noise(9,62)-.5)*.35;rip=(cau<.035)&(noise(30,63)>.5);deepsea[rip]+=np.array([12,40,42])      # 물벽에 어리는 물결
up=np.where(hole[...,None],deepsea,up)
rimd=nd.distance_transform_edt(~hole);b=(rimd>0)&(rimd<9)&(yy<470)&(yy>66);bl=np.clip(.62-.05*rimd+.5*(e3-.5)-.35*(np.gradient(rimd)[0]>0),0,1);up[b]=ramp(bl,['0c1013','232a2b','3c4644','5d6a62','869483'])[b];l1=(rimd>0)&(rimd<1.6)&(yy<470);up[l1]=np.array([132,176,158])*.8
sd=nd.distance_transform_edt(hole);sh=hole&(sd<7);up[sh]*=(.45+.08*sd[sh])[:,None]
def line(x0,y0,x1,y1,w,c,sag=0):
    n=int(max(abs(x1-x0),abs(y1-y0)))*2+2
    for i in range(n+1):
        k=i/n;x=x0+(x1-x0)*k;y=y0+(y1-y0)*k+sag*4*k*(1-k)
        for a in range(w):
            p,q=int(round(y)),int(round(x))+a
            if 0<=p<H and 0<=q<W:up[p,q]=c
for x0,y0,x1,y1 in((214,206,206,268),(262,150,268,176),(316,96,322,150),(372,92,366,140),(236,440,246,470),(290,452,284,430),(352,448,360,420)):line(x0,y0,x1,y1,2,(58,50,44))      # 삐져나온 철근
for x0,y0,x1,y1,s in((206,214,300,150,46),(300,150,404,176,70),(150,206,214,240,30)):line(x0,y0,x1,y1,1,(12,14,18),s);line(x0,y0+1,x1,y1+1,1,(44,60,62),s)      # 늘어진 전선
# 떨어지다 걸린 형광등과 끄트머리에 걸린 책상
def slab(cx,cy,an,hw,hh,col,hi,lo):
    u=(xx-cx)*np.cos(an)+(yy-cy)*np.sin(an);w=-(xx-cx)*np.sin(an)+(yy-cy)*np.cos(an);q=(np.abs(u)<hw)&(np.abs(w)<hh);up[q]=col;up[q&(w<-hh+1.6)]=hi;up[q&(w>hh-1.6)]=lo;return u,w,q
line(238,206,246,262,1,(70,84,84));slab(262,276,.62,34,3.4,(96,112,108),(178,206,190),(34,42,44))
u,w,q=slab(236,452,.20,40,17,(58,70,74),(124,150,142),(20,26,30));up[q&(np.abs(u+4)<1)]=(28,36,40);up[q&(np.abs(w-1)<.8)]=(34,44,48);u,w,q=slab(222,424,.20,13,10,(92,98,88),(150,160,140),(40,44,42));up[q&(np.abs(u)<10)&(np.abs(w)<7)]=(6,20,20);up[q&(np.abs(u+3)<5)&(np.abs(w+2)<1)]=(60,190,140)
up[SIGN]=day[SIGN]*np.array([.7,1,.9]);dd=np.hypot(xx-168,(yy-303)*1.1);gg=np.floor(np.exp(-(dd/30)**2)*.7*6+D)/6;q=(yy<SEA)&~hole;q[SIGN]=False;up[q]+=(gg[...,None]*np.array([8,70,42]))[q]
ys=slice(474,SEA);wv=np.clip(1.4-np.abs(noise(9,71,H,W//4+2).repeat(4,1)[:,:W]-.5)*11,0,1);pool=ramp(np.clip(.16+.22*wv*(1-(yy-474)/110)+.20*np.exp(-((xx-318)/70)**2),0,1),['030a12','07202b','0e3a45','1d5e64','45938a','9ad8c0']);q=(yy>=474)&(yy<SEA)&(xx>194+4*np.sin(yy*.4));q&=~((np.abs(xx-236)<44)&(yy<478));up[q]=pool[q];s=(yy>=SEA-2)&(yy<SEA)&(xx>4);up[s]=(150,206,192)
trench[:SEA]=up[:SEA]
# 책상 밑 바위섬은 그대로 두고 절벽에 붙인다
isl=(yy>=SEA)&(lum(night)>np.minimum(30+(yy-SEA)*.05,38))&(yy<SEA+92)&(xx<196)&(yy-SEA<92-np.clip(xx-20,0,200)*.42);trench[isl]=(night*np.array([.75,1.0,.95])+6)[isl]
save(trench,'trench',84)
