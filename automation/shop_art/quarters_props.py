#!/usr/bin/env python3
"""연성소·탐험 관문 화면 안에 놓는 소품: 어두운 무대, 도는 마법진, 받침대, 어혼 병, 별, 노선 바닥. 모두 식으로 그린 도트다(한 칸 = 화면 한 칸).
사용: python3 automation/shop_art/quarters_props.py   → game/art/shops/q_*.png"""
import os,sys
import numpy as np
from PIL import Image
sys.path.insert(0,os.path.join(os.path.dirname(__file__),'..','boss_art'))
OUT=os.path.join(os.path.dirname(__file__),'..','..','game','art','shops');TAU=2*np.pi;N=12
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16+1/32
def rgb(h):return np.array([int(h[i:i+2],16) for i in(0,2,4)],float)
def ramp(lum,cols,soft=.6):
    p=np.array([rgb(c) for c in cols]);h,w=lum.shape;b=np.tile(B4,(h//4+1,w//4+1))[:h,:w];k=np.clip(np.floor(np.clip(lum,0,1)*(len(p)-1)+.5-soft/2+b*soft),0,len(p)-1).astype(int);return p[k]
def noise(g,y,x):
    h,w=g.shape;x0=np.floor(x).astype(int);y0=np.floor(y).astype(int);fx=x-x0;fy=y-y0;fx=fx*fx*(3-2*fx);fy=fy*fy*(3-2*fy)
    a,b,c,d=g[y0%h,x0%w],g[y0%h,(x0+1)%w],g[(y0+1)%h,x0%w],g[(y0+1)%h,(x0+1)%w];return (a+(b-a)*fx)*(1-fy)+(c+(d-c)*fx)*fy
def save(a,name):Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(os.path.join(OUT,'q_%s.png'%name));print(name,a.shape[1],a.shape[0])
def tiled(fr):return np.concatenate([np.concatenate(fr[i:i+4],1) for i in range(0,len(fr),4)],0)

STAGE={'brew':(['080614','120c28','1e1444','30206a','4a3498','6a52c4','9482ec'],['0c0820','1c1440','30246a','4c3c94','7464c0']),
       'expo':(['04100f','08201f','0e3432','165250','22786f','38a392','6ad4bc'],['0a1416','172a2c','284446','3f6464','628c86'])}
def stage(kind,W=236,H=260,seed=3):
    """무대: 뒤로 물러난 벽감, 양쪽 돌기둥, 앞으로 넓어지는 돌바닥. 가운데 위에서 빛이 고인다"""
    rng=np.random.default_rng(seed);g=rng.random((12,12));g2=rng.random((24,24));air,rock=STAGE[kind];yy,xx=np.mgrid[0:H,0:W].astype(float);fy=int(H*.70);cx=W/2
    lum=.10+.62*np.exp(-(((xx-cx)/84)**2+((yy-H*.44)/82)**2))+.26*(noise(g,yy/30,xx/30)-.5)+.14*(noise(g2,yy/11,xx/11)-.5);out=ramp(lum,air,.9)
    for _ in range(70):
        x,y=rng.integers(2,W-2),rng.integers(2,fy-30);out[y,x]=rgb(air[-1])*(.5+.5*rng.random())
    # 바닥: 원근으로 모이는 돌판
    q=(yy-fy)/(H-fy);m=q>=0;z=1/(.22+.95*np.clip(q,0,1));row=np.floor(z*4.4);fr=(z*4.4)%1;px=(xx-cx)*z/34+(row%2)*.5;col=np.floor(px);fc=px%1;t=np.sin(col*12.9+row*78.2)*43758.5;t=t-np.floor(t)
    l=.40+.30*(t-.5)+.20*q-.30*np.abs((xx-cx)/(W/2))**1.6;l=np.where((fr<.07*z/1.2)|(fc<.035*z),.04,np.where((fr>1-.09*z/1.4),l+.16,l));fl=ramp(l,rock,.7);out[m]=fl[m];e=np.abs(yy-fy)<1;out[e]=rgb(rock[0])
    for side in(0,1):      # 기둥
        x0=0 if side==0 else W-26
        for y in range(H):
            wide=26 if y<12 or y>H-16 else 20;a=x0 if side==0 else W-wide;x=np.arange(wide);u=(x if side==0 else wide-1-x)/wide;l=.62-.62*u+.12*((y//17+side)%2)-.06;l=np.where(u>.93,.0,l);l=np.where(y%17<1,.04,l);l=np.where(y%17==1,l+.2,l);l=np.where((y in(12,H-16)),.0,l)
            out[y,a:a+wide]=ramp(np.tile(l,(4,1)),rock,.6)[y%4]
    v=np.clip(np.maximum(np.abs(xx-cx)/(W/2)*.55,np.abs(yy-H*.5)/(H/2)*.75)**4,0,1)*.6;d=np.tile(B4,(H//4+1,W//4+1))[:H,:W];out*=(1-np.floor(v*6+d)/6)[...,None];save(np.dstack([out,np.full((H,W),255)]),'stage_'+kind)

def circle(name,cols,W=196,H=68):
    """바닥에 누운 마법진: 고리 셋, 여섯모별, 도는 글자. 고리마다 반대로 돈다"""
    fr=[];rng=np.random.default_rng(5);glyph=rng.random((9,5,5))>.45
    for f in range(N):
        t=f/N;lum=np.zeros((H,W));a=np.zeros((H,W));yy,xx=np.mgrid[0:H,0:W].astype(float);dx=(xx-W/2+.5)/(W/2-2);dy=(yy-H/2+.5)/(H/2-2);r=np.hypot(dx,dy);p=np.arctan2(dy,dx)/TAU
        def put(m,l):lum[m]=np.maximum(lum[m],l);a[m]=1
        for R,w,l in((.985,.022,1.0),(.80,.020,.72),(.46,.022,.86),(.42,.012,.45)):put(np.abs(r-R)<w*(1.3+.9*np.abs(np.sin(p*TAU))),l)
        rr=(r-.83)/.13;q=(p*18+t*3)%18;c=q%1;m=(rr>=0)&(rr<1)&(c>.15)&(c<.85);gi=np.floor(q).astype(int)%9;gx=np.clip(np.floor((c-.15)/.70*5),0,4).astype(int);gy=np.clip(np.floor((1-rr)*5),0,4).astype(int);m&=glyph[gi,gy,gx];put(m,.80)      # 도는 글자
        rr=(r-.50)/.24;q=(p*24-t*4)%24;m=(rr>.25)&(rr<.75)&((q%1)<.42)&((np.floor(q)%4)!=0);put(m,.40)
        for tri in range(2):      # 여섯모별
            ang=[TAU*(k/3+tri/6+1/12+t/6) for k in range(3)]
            for k in range(3):
                x0,y0,x1,y1=np.cos(ang[k])*.80,np.sin(ang[k])*.80,np.cos(ang[(k+1)%3])*.80,np.sin(ang[(k+1)%3])*.80;L=(x1-x0)**2+(y1-y0)**2;s=np.clip(((dx-x0)*(x1-x0)+(dy-y0)*(y1-y0))/L,0,1);d=np.hypot((dx-x0-s*(x1-x0))*(W/2),(dy-y0-s*(y1-y0))*(H/2));put(d<.75,.62)
        for k in range(6):
            q=TAU*(k/6+1/12+t/6);d=np.hypot((dx-np.cos(q)*.80)*(W/2),(dy-np.sin(q)*.80)*(H/2)*1.7);put(d<3.2,.92);put(d<1.5,1.0)
        glow=np.clip(1-r,0,1)**.7*.34+np.exp(-((r-.9)/.10)**2)*.30;b=np.tile(B4,(H//4+1,W//4+1))[:H,:W];soft=(a==0)&(glow>b)&(r<1.05);lum[soft]=.10+.25*glow[soft];img=ramp(lum,cols,.4);al=np.where(a>0,255,np.where(soft,120,0));fr.append(np.dstack([img,al]))
    save(tiled(fr),'circle_'+name)

def plinth(name,cols,W=78,H=34):
    """둥근 돌 받침대: 윗면에 빛나는 테, 앞면에 새긴 문양과 보석"""
    lum=np.zeros((H,W));a=np.zeros((H,W));yy,xx=np.mgrid[0:H,0:W].astype(float);cx=W/2-.5
    def tier(top,rx,ry,h,l0):
        e=((xx-cx)/rx)**2;ed=np.sqrt(np.clip(1-e,0,1))*ry;body=(e<=1)&(yy>=top)&(yy<=top+h+ed);cap=(e+((yy-top)/ry)**2)<=1;u=(xx-cx)/rx;lum[body]=(l0+.26*np.sqrt(np.clip(1-(u+.35)**2,0,1))-.22*u)[body];lum[body&(yy>top+h+ed-1.2)]=.04;lum[body&(np.abs(u)>.975)]=.04;a[body]=1
        lum[cap]=(l0+.34-.14*u)[cap];rim=cap&((e+((yy-top)/ry)**2)>.80);lum[rim]=.92;a[cap]=1;lum[cap&~rim&((e*1.6+((yy-top)/ry)**2*1.6)<1)]=l0+.16
    tier(15,38,8,8,.22);tier(9,33,7.5,8,.30)
    for k in range(-3,4):
        x=int(cx+k*9.5);y=int(9+8+np.sqrt(max(0,1-((x-cx)/33)**2))*7.5-4);lum[y:y+3,x-1:x+2]=.75 if k%2 else .98
    save(np.dstack([ramp(lum,cols,.5),a*255]),'plinth_'+name)

def jar(W=40,H=46):
    """어혼 병: 뚜껑 달린 유리병. 속은 비치고 어혼 그림을 그 사이에 넣는다. 뒷면과 앞면을 따로 둔다"""
    yy,xx=np.mgrid[0:H,0:W].astype(float);cx=W/2-.5;back=np.zeros((H,W,4));front=np.zeros((H,W,4))
    half=np.where(yy<10,9.5,np.where(yy<14,9.5+(yy-10)*1.9,17.0));half=np.where(yy>H-6,17.0-np.clip(yy-(H-6),0,9)**1.6*.55,half);ins=(np.abs(xx-cx)<=half)&(yy>=8)&(yy<=H-2);inn=(np.abs(xx-cx)<=half-1.4)&(yy>=9)&(yy<=H-4);u=(xx-cx)/np.maximum(half,1)
    g=ramp(np.clip(.34-.20*np.abs(u)+.10*(yy/H),0,1),['0a0c1c','141a34','22305a','3a5486'],.8);back[inn,:3]=g[inn];back[inn,3]=235;edge=ins&~inn;front[edge]=(*rgb('9cc4e4'),255);front[edge&(u>.2)]=(*rgb('4c6c98'),255);out=(np.abs(xx-cx)<=half+1)&(yy>=7)&(yy<=H-1)&~ins;front[out]=(*rgb('0a0a18'),255)
    for x,y0,y1,a in((-12,17,33,170),(-11,17,33,110),(-12,35,37,150),(11,20,38,60)):front[y0:y1,int(cx+x)]=(255,255,255,a)
    lid=(np.abs(xx-cx)<=11)&(yy<=8);front[lid]=(*rgb('6a4022'),255);front[lid&(yy<=2)]=(*rgb('c08a4c'),255);front[lid&(yy>=7)]=(*rgb('3a2010'),255);front[lid&(np.abs(xx-cx)>10)]=(*rgb('1a0c06'),255);front[lid&(yy<1)]=(*rgb('1a0c06'),255);m=(np.abs(xx-cx)<=12)&(yy>=9)&(yy<=10);front[m]=(*rgb('d8b45a'),255);front[m&(yy>=10)]=(*rgb('8a6424'),255)
    save(np.concatenate([back,front],1),'jar')

def star():
    """별: 켜진 별과 꺼진 별(9칸)"""
    P=['....o....','...oho...','...ohlo..','ooohhlooo','ohhhllldo','.ollllddo','.olldlldo','oldoooddo','ooo...ooo'];on={'o':'4a2808','h':'fff6b8','l':'ffd23e','d':'d88a1c'};off={'o':'3a3040','h':'8a8296','l':'6a6278','d':'544c62'};im=np.zeros((9,18,4))
    for y,r in enumerate(P):
        for x,c in enumerate(r):
            if c!='.':im[y,x]=(*rgb(on[c]),255);im[y,x+9]=(*rgb(off[c]),255)
    save(im,'star')
def cavern(W=244,H=260):
    """노선 바닥: 어둑한 동굴 바위와 이끼, 물웅덩이"""
    rng=np.random.default_rng(12);g=rng.random((14,14));g2=rng.random((30,30));g3=rng.random((60,60));yy,xx=np.mgrid[0:H,0:W].astype(float);n=.5*noise(g,yy/26,xx/26)+.32*noise(g2,yy/10,xx/10)+.18*noise(g3,yy/4,xx/4);n2=.5*noise(g,(yy+1.6)/26,(xx+1.6)/26)+.32*noise(g2,(yy+1.6)/10,(xx+1.6)/10)+.18*noise(g3,(yy+1.6)/4,(xx+1.6)/4)
    out=ramp(.34+.55*(n-.5)+2.2*(n-n2),['0a1214','121e22','1c2e34','2a424a','3e5c64','587c82'],.7);moss=(noise(g,yy/15+3,xx/15+7)>.72)&(n>.46);out[moss]=ramp(.3+.8*(n-.4)+1.6*(n-n2),['12241c','1c3a2a','2c5a3c','468052'],.7)[moss];pool=noise(g,yy/19+8,xx/24+2)<.15;out[pool]=ramp(.30+.30*noise(g2,yy/2.2,xx/9),['0a2a34','0e3642','154c58','2a7880'],.6)[pool]
    d=np.tile(B4,(H//4+1,W//4+1))[:H,:W];e=np.minimum(np.minimum(xx,W-1-xx),np.minimum(yy,H-1-yy));v=np.clip(1-e/22,0,1)*.7;out*=(1-np.floor(v*6+d)/6)[...,None];save(np.dstack([out,np.full((H,W),255)]),'cavern')
stage('brew');stage('expo',seed=8);circle('brew',['140a30','2c1a6a','5238b4','8468ea','bca8ff','f0eaff','ffffff']);circle('gold',['2a1404','5a3008','9a5c10','d8962a','ffcc58','fff0b0','ffffff']);circle('expo',['04201e','0a4440','12786c','28b49c','6af0d0','d0fff2','ffffff'])
plinth('brew',['0c0820','1e1644','36286e','54429a','7e6cc8','b4a6f0','f4f0ff']);plinth('expo',['0a1214','1a2a2e','30484c','4c6a6c','74989a','aed2cc','eafff8']);jar();star();cavern()
