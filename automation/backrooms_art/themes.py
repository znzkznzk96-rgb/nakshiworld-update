# 5층마다 바뀌는 방 배경. 사용: python3 themes.py ../../game/art/bg [이름]
# 주차장(dot.py)과 같은 시점, 같은 도트 크기(4), 같은 노란 문 자리를 쓴다
import numpy as np, sys
from PIL import Image
from room import noise
from dot import P,W,H,HB,cx,cy,f,hx,bay,SPR
FL=.62;LED=(-9.,-.40,.42,.62,.80,1.18);DX,DY0=.55,-1.12
ramp=lambda s:np.stack([hx(x) for x in s.split()])
GOLD=ramp('3a2412 6b4014 a5661a d8921f f4bd35 ffdd6a fff2ae')
class G:pass
class Theme:
    CE,XL,XR,ZB=-1.75,-2.7,2.9,12.2
    boxes=[];cyls=[];lights=[];power=1.25;ambient=.05;fogk=.05;warm=3.0
    leg='1d2433 2f3a4c 495768 687a86 8c9ea3 b4c3bf dbe6d8';legside='10151f 18202d 232e3e 324052 465a69 627b86 8aa5a8'
    off='';props=[];glints='8fe0cf';foam='9fe3d3';reflect=.62
    def paint(s,g):pass
    def floor(s,g):pass
def hitall(T,ox,oy,oz,dx,dy,dz,low=False):
    t=np.full(dx.shape,1e9);m=np.zeros(dx.shape,int);nx=np.zeros(dx.shape);ny=nx.copy();nz=nx.copy();idx=nx.astype(int)-1
    def put(tt,ok,mm,n,i=-1):
        o=ok&(tt>1e-4)&(tt<t);t[o]=tt[o];m[o]=mm;idx[o]=i
        nx[o],ny[o],nz[o]=[(q[o] if hasattr(q,'shape') and q.shape==t.shape else q) for q in n]
    with np.errstate(all='ignore'):
        if low:put(1.05/dy,dy>0,30,(0,-1,0))
        else:put((T.CE-oy)/dy,dy<0,1,(0,1,0))
        put((T.XL-ox)/dx,dx<0,2,(1,0,0));put((T.XR-ox)/dx,dx>0,2,(-1,0,0));put((T.ZB-oz)/dz,dz>0,3,(0,0,-1))
        for i,(x0,x1,y0,y1,z0,z1,mm) in enumerate(T.boxes):
            if low:
                if y1<.6:continue
                y0,y1,z0,z1=-9,9,z0-1.5,z1-1.5
            for a,sg in ((x0,-1),(x1,1)):
                tt=(a-ox)/dx;y=oy+tt*dy;z=oz+tt*dz;put(tt,(y>=y0)&(y<=y1)&(z>z0)&(z<z1)&(dx*sg<0),mm,(sg,0,0),i)
            tt=(z0-oz)/dz;x=ox+tt*dx;y=oy+tt*dy;put(tt,(x>x0)&(x<x1)&(y>=y0)&(y<=y1),mm,(0,0,-1),i)
            for b,sg in ((y0,-1),(y1,1)):
                tt=(b-oy)/dy;x=ox+tt*dx;z=oz+tt*dz;put(tt,(x>x0)&(x<x1)&(z>z0)&(z<z1)&(dy*sg<0),mm,(0,sg,0),i)
        for i,(px,pz,r,y0,y1,mm) in enumerate(T.cyls):
            if low:
                if y1<.6:continue
                pz-=1.5;y0,y1=-9,9
            a=dx*dx+dz*dz;b=(ox-px)*dx+(oz-pz)*dz;c=(ox-px)**2+(oz-pz)**2-r*r;q=b*b-a*c;tt=(-b-np.sqrt(np.maximum(q,0)))/a
            x=ox+tt*dx;z=oz+tt*dz;y=oy+tt*dy;put(tt,(q>0)&(y>y0)&(y<y1),mm,((x-px)/r,np.zeros_like(x),(z-pz)/r),100+i)
        if not low:
            x0,x1,y0,y1,za,zb=LED
            tt=(y0-oy)/dy;x=ox+tt*dx;z=oz+tt*dz;put(tt,(x<x1)&(z>za)&(z<zb)&(dy>0),7,(0,-1,0))
            tt=(za-oz)/dz;x=ox+tt*dx;y=oy+tt*dy;put(tt,(x<x1)&(y>y0)&(y<y1+.02),8,(0,0,-1))
            tt=(x1-ox)/dx;y=oy+tt*dy;z=oz+tt*dz;put(tt,(y>y0)&(y<y1+.02)&(z>za)&(z<zb)&(dx<0),8,(1,0,0))
    return t,m,nx,ny,nz,idx
def paint(T,ox,oy,oz,dx,dy,dz,dith,detail,shut):
    g=G();g.t,g.m,g.nx,g.ny,g.nz,g.i=hitall(T,ox,oy,oz,dx,dy,dz);g.x=ox+g.t*dx;g.y=oy+g.t*dy;g.z=oz+g.t*dz;g.detail=detail
    side=np.abs(g.nx)>.5;g.u=np.where(side,g.z,g.x);g.v=np.where(np.abs(g.ny)>.5,g.z,g.y)
    L=np.zeros(g.x.shape)
    for (lx,ly,lz,pw) in T.lights:
        ex,ey,ez=lx-g.x,ly-g.y,lz-g.z;d2=ex*ex+ey*ey+ez*ez+.18;L+=pw*T.power*(np.clip((ex*g.nx+ey*g.ny+ez*g.nz)/np.sqrt(d2),0,1)*.85+.15)/d2
    ex,ey,ez=-g.x,-.2-g.y,T.ZB-.5-g.z;d2=ex*ex+ey*ey+ez*ez+.5;warm=(1. if shut else T.warm)*(np.clip((ex*g.nx+ey*g.ny+ez*g.nz)/np.sqrt(d2),0,1)*.8+.2)/d2
    g.n=noise(g.u,g.v,3,1)*.6+noise(g.u,g.v,9,2)*.4
    q=L+warm*.35+T.ambient;s=np.clip(q/(1+.35*q),0,None);s=np.clip(s*1.5,0,1)**.62*6.3-.35+(g.n-.5)*T.rough-np.clip(g.t-4,0,20)*T.fogk-np.where(side,.45,0)
    g.s=s;g.d=dith;g.c=np.zeros(g.x.shape+(3,));g.glow=np.zeros(g.x.shape,bool)
    def lv(add=0):return np.clip(np.floor(g.s+add+.5+dith*.55),0,6).astype(int)
    def put(o,r,add=0):
        a=add if hasattr(add,'shape') else np.full(g.x.shape,float(add));g.c[o]=r[lv(a)[o]]
    def lit(o,col):g.c[o]=hx(col);g.glow|=o
    g.put,g.lit=put,lit
    T.paint(g)
    put(g.m==7,ramp(T.leg));put(g.m==8,ramp(T.legside));T.ledge(g)
    door=(g.m==3)&(np.abs(g.x)<DX)&(g.y>DY0);fr=(g.m==3)&(np.abs(g.x)<DX+.16)&(g.y>DY0-.16)&~door
    g.c[fr]=hx('7a4a17')
    if shut:g.c[door]=hx('5b4520');g.c[door&(np.abs(np.abs(g.x)-.3)<.12)]=hx('70562a');g.c[door&(np.abs(g.x)<.03)]=hx('2a1d0e')
    else:
        q=1-np.abs(g.x)/.62;g.c[door]=hx('ffd24d');g.c[door&(q>.28)]=hx('ffe98f');g.c[door&(q>.6)]=hx('fff9d6')
    m=g.m.copy();m[door]=20;m[fr]=21;g.m2=m
    return g
def scene(T,shut):
    yy,xx=np.mgrid[0:H,0:W];dx=(xx+.5-cx)/f;dy=(yy+.5-cy)/f;o=np.zeros_like(dx);dz=o+1;D=bay(H,W)
    g=paint(T,o,o,o,dx,dy,dz,D,True,shut);c=g.c;t=g.t;m=g.m2;tw=np.where(dy>0,FL/np.maximum(dy,1e-6),1e9);w=tw<t;X,Z=dx*tw,tw
    sh=np.round(np.sin(yy*1.9)+np.sin(yy*.77+1)*1.2)*np.clip((yy-cy)/60,.7,1.5)
    r=paint(T,np.where(w,X,0),np.where(w,FL-1e-3,0),np.where(w,Z,0),dx+sh/f*.9,-np.abs(dy),dz,D*.6,False,shut)
    dep=np.clip((yy-cy)/(H-cy),0,1);WR=ramp(T.water);a=np.clip(T.reflect-.42*dep,0,1)[...,None];wl=WR[np.clip(np.floor(3.1-1.8*dep+D*.8),0,6).astype(int)]
    mix=r.c*a+wl*(1-a);hi=(r.m2==20)|r.glow;mix[hi]=r.c[hi]*.72+wl[hi]*.28;c[w]=mix[w]
    rng=np.random.default_rng(3)
    for _ in range(150):
        ry=int(cy+8+(H-cy-10)*rng.random()**.8);ln=int(2+5*rng.random()*(ry-cy)/(H-cy)*2);rx=rng.integers(0,W-ln)
        if w[ry,rx:rx+ln].all():c[ry,rx:rx+ln]=c[ry,rx:rx+ln]*.6+hx(T.glints)*.4 if rng.random()<.6 else c[ry,rx:rx+ln]*.66
    mm=np.where(w,99,m*1000+g.i+1);tt=np.where(w,0,t);out=np.zeros((H,W),bool);hl=out.copy()
    for ax in (0,1):
        a1=np.roll(mm,1,ax);b1=np.roll(tt,1,ax);df=((mm!=a1)|(np.abs(tt-b1)>.6*np.minimum(tt,b1)+.02))&~w&(m!=20);out|=df&(tt<=b1+.02);hl|=np.roll(df,1,ax)&~w&~np.isin(m,(1,2,3,20,21))
    out[0]=0;out[:,0]=0;out&=~np.isin(m,(20,1))&~g.glow;hl&=~out&~g.glow;hl[:,:2]=0;hl[:2]=0
    T.isdoor=np.isin(m,(20,21));T.keep=((np.isin(m,(20,21))|g.glow)&~w,g.c.copy())
    c[hl]=np.clip(c[hl]*1.22+.03,0,1);c[out]=hx(T.line)*.8+c[out]*.2
    ed=w&~np.roll(w,1,0)&~np.isin(np.roll(m,1,0),(20,3));c[ed]=c[ed]*.35+hx(T.foam)*.65
    return c
def under(T):
    yy,xx=np.mgrid[0:HB,0:W];dx=(xx+.5-cx)/f;dy=(yy+.5-HB*.6)/f;o=np.zeros_like(dx);g=G();g.t,g.m,*_,g.i=hitall(T,o,o,o,dx,dy,o+1,True)
    g.x,g.y,g.z=dx*g.t,dy*g.t,g.t;d=yy/HB;D=bay(HB,W);WR=ramp(T.deep);near=np.exp(-g.t*.16);n=noise(xx,yy,.09,3)
    s=6.6-5.2*d**.85-(g.m==2)*1.*near-(g.m>=9)*(g.m!=30)*1.9*near-(g.m==30)*.4*near+(n-.5)*.7
    q=(xx-yy*.42);ray=np.sin(q*.10)+np.sin(q*.043+1.3)>1.05;s+=ray*(1-d)**1.4*1.1
    c=WR[np.clip(np.floor(s+D*.8),0,7).astype(int)];fade=np.exp(-g.t*.12)[...,None]
    g.mark=np.zeros(d.shape,bool);T.floor(g);c=np.where((g.mark&(g.t<11))[...,None],c*(1-.5*fade)+hx(T.markcol)*.5*fade,c)
    e=np.zeros(d.shape,bool);mm=g.m*1000+g.i
    for ax in (0,1):e|=(mm!=np.roll(mm,1,ax))|(np.abs(g.t-np.roll(g.t,1,ax))>.5*g.t)
    e[0]=0;e[:,0]=0;e&=(g.t<7)&(g.m!=30);c[e]*=.72;return c
def stamp(c,spr,x,y,foam):
    rows,col=spr
    for j,r in enumerate(rows):
        for i,ch in enumerate(r):
            if ch!='.':c[y+j,x+i]=hx(col[ch])
    h=len(rows);w=len(rows[0]);c[y+h,x:x+w]=hx(foam)*.7+c[y+h,x:x+w]*.3
    for j in range(1,5):
        for i,ch in enumerate(rows[h-j]):
            if ch!='.' and (j+i)%3 and x+i+1<W:c[y+h+j,x+i+(j%2)]=hx(col[ch])*.38+c[y+h+j,x+i+(j%2)]*.62
def plate(c):   # 층 번호를 적는 걸이판
    x,y,w,h=76,129,24,18
    c[y-7:y,x+4]=hx('20262c');c[y-7:y,x+w-5]=hx('20262c');c[y:y+h,x:x+w]=hx('151b22');c[y+1:y+h-1,x+1:x+w-1]=hx('e0a432');c[y+2:y+h-2,x+2:x+w-2]=hx('1d2a35');c[y+2,x+2:x+w-2]=hx('2f4252')
at=lambda v,p,w:np.abs((v+p/2)%p-p/2)<w     # p마다 반복되는 줄
cell=lambda a,b,s=0:(np.sin(np.floor(a)*127.1+np.floor(b)*311.7+s*74.7)*43758.5453)%1

class Pool(Theme):      # 하얀 타일 수영장
    CE=-2.15;rough=.7;power=1.0;ambient=.10;fogk=.02;line='2c5f6c'
    lights=[(.15,-1.7,z,1) for z in (2.6,5.6,8.6,11)]
    cyls=[(x,z,.30,-3,9,9) for z in (4.2,7.0,9.8) for x in (-1.5,1.8)]
    T1=ramp('2f6b7a 4f93a0 78b7bd a3d3d0 c9e7dd e4f5ea fbfff8');BL=ramp('0f3a63 16548a 1f74b3 2f97cf 55b8e2 92d9f0 d2f4fb');DK=ramp('0d3d4a 125060 186575 22808c 37a0a6 66c2c0 a8e2d8')
    water='0e6272 14808f 1f9ea8 38b9bd 66d2cf a0e8de dcfaf0';deep='0a3f52 0d5468 126b7e 1a8493 2a9faa 48b8bd 74d0cf a6e6df';markcol='e9fff8'
    leg='4a8a94 74b0b4 9ccdca c0e2da def2ea f3fbf6 ffffff';legside='2f6d7a 4f929b 7ab4b6 a4d0cb c8e6de e6f5ee ffffff';glints='f2fffb';foam='f2fffb';reflect=.5
    def paint(s,g):
        g.put(g.m<9,s.T1);gr=(at(g.u,.26,.022)|at(g.v,.26,.022))&(g.t<8.5)&np.isin(g.m,(1,2,3));g.put(gr,s.T1,-1.2)
        # 옆벽의 아치 문
        z=(g.z-4.9)%2.8-1.4;r=.62;yy=g.y+.55;arch=(g.m==2)&(np.abs(z)<r)&((yy>0)|(z*z+yy*yy<r*r));rim=(g.m==2)&(np.abs(z)<r+.13)&((yy>0)|(z*z+yy*yy<(r+.13)**2))&~arch
        g.put(rim,s.BL,.3);g.put(arch,s.DK,-.4+z*1.2)
        g.put((g.m==2)&~arch&(g.y>.18)&(g.y<.34),s.BL,.2);g.put((g.m==3)&(g.y>.18)&(g.y<.34),s.BL,.2)
        c=g.m==9;g.put(c,s.T1,g.nx*-1.3);g.put(c&((g.y<s.CE+.28)|((g.y>.18)&(g.y<.34))),s.BL,g.nx*-1.2);ga=np.arctan2(g.nx,-g.nz);g.put(c&(at(ga,.42,.05)|at(g.y,.26,.02))&(g.t<8),s.T1,-1.3+g.nx*-1.2)
        for (lx,_,lz,_) in s.lights:
            o=(g.m==1)&(np.abs(g.x-lx)<.75)&(np.abs(g.z-lz)<.95);g.lit(o,'bfeefc');g.lit(o&(np.abs(g.x-lx)<.66)&(np.abs(g.z-lz)<.86),'eafcff');bar=o&((np.abs(g.x-lx)<.04)|(np.abs(g.z-lz)<.05));g.c[bar]=hx('8fc6d6')
    def ledge(s,g):
        g.put((g.m==7)&(at(g.x,.2,.012)|at(g.z,.13,.01)),ramp(s.leg),-1.2);g.put((g.m==7)&((g.z<LED[4]+.045)|(g.x>LED[1]-.045)),s.BL,.6)
        g.put((g.m==8)&(at(g.u,.13,.012)|at(g.y,.07,.008)),ramp(s.legside),-1.2);g.put((g.m==8)&(g.y<.475),s.BL,.2)
    def floor(s,g):g.mark=(g.m==30)&(at(g.x,.55,.03)|at(g.z,.55,.03))
    RING=(['..rrwwrr..','.rwwwwwwr.','rr......ww','ww......rr','.rwwrrwwr.','..wwrrww..'],{'r':'ef5a4c','w':'fff7ea'})
    props=[(RING,112,236),(SPR['duck'],168,205)]

class Store(Theme):     # 상자가 쌓인 창고
    CE=-2.1;rough=1.1;power=1.35;ambient=.03;line='100b08'
    lights=[(.1,-1.35,z,1) for z in (3.0,6.2,9.4)]
    boxes=[(-9,-1.45,-1.75,9,2.6,11.6,9),(1.75,9,-1.75,9,2.9,11.6,9)]
    ME=ramp('14110f 211c18 322a23 473c31 635443 877459 b59c78');BX=ramp('2a1a12 4a2d1a 6f4526 956337 bb8550 dbab74 f3d6a2');OR=ramp('3b180d 6b2a12 a34518 d2661f f08d34 ffb95e ffe0a0')
    water='0a1716 0f2624 163832 214d43 35695a 5a907a 9cc7a8';deep='04100f 081b1a 0d2927 143a36 1d4e47 2b655a 40806f 64a18b';markcol='d9862f'
    leg='2a1a10 47301c 6b4a2b 91683d b58a56 d6af7a f2d8a8';legside='1c110a 33210f 523619 755027 98703a bd9355 e0bd80';glints='c8d8a0';foam='b9d8b4'
    def paint(s,g):
        g.put(g.m<9,s.ME);g.put(np.isin(g.m,(1,2,3))&at(g.u,.34,.03)&(g.t<9),s.ME,-1.1);g.put((g.m==1)&at(g.z,2.6,.16),s.ME,-1.3)
        b=g.m==9;h=.62;yy=(g.y+1.75)/h;zz=g.u/.52;fr=(yy%1);k=cell(zz,yy,1);k2=cell(zz,yy,2);w=.40+.08*k2;top=.18+.42*k**1.5;q=(zz%1-.5)
        g.put(b,s.ME,-2.2);box=b&(np.abs(q)<w)&(fr>top)&(k2>.12);g.put(box,s.BX,(k-.5)*1.7);g.put(box&(np.abs(q)<.045),s.BX,1.1+(k-.5)*1.4);g.put(box&((np.abs(q)>w-.05)|(fr<top+.07)),s.BX,-1.0+(k-.5))
        lab=box&(q>.10)&(q<.27)&(fr>.62)&(fr<.80)&(k>.35);g.put(lab,ramp('5a5040 8a8068 b5ab90 d6ceb4 ece6d0 f8f4e4 ffffff'),.4)
        g.put(b&((fr<.10)),s.OR,.3);g.put(b&(fr>=.10)&(fr<.14),s.ME,-2.5);up=b&at(g.u,2.08,.055);g.put(up,ramp('0c1c30 143050 1d4a78 2a689f 4489bf 77b0d8 b8dcf0'),.2);g.put(up&at(g.y,.16,.03),s.ME,-2)
        g.put(b&(g.ny<-.5),s.ME,0)
        for (lx,ly,lz,_) in s.lights:g.lit((g.m==1)&((g.x-lx)**2+(g.z-lz)**2<.30),'ffcf6b');g.lit((g.m==1)&((g.x-lx)**2+(g.z-lz)**2<.17),'fff2c0')
    def ledge(s,g):
        a=ramp(s.leg);b=ramp(s.legside);g.put((g.m==7)&at(g.x,.17,.012),a,-1.8);g.put((g.m==8)&at(g.y,.10,.012),b,-1.8);g.put((g.m==8)&(np.abs((g.u+.4)%.75-.375)<.05),b,-1.2);g.put((g.m==8)&(np.abs((g.u+.4)%.75-.375)<.02)&at(g.y,.1,.03),s.ME,2)
    def floor(s,g):g.mark=(g.m==30)&(np.abs(np.abs(g.x-.15)-1.0)<.05)
    BOX=(['.lllllllll.','lmmmttmmmml','mmmmttmmmmm','mmmmttmmwwm','mmmmttmmwwm','dddddddddd.'],{'l':'dbab74','m':'bb8550','t':'e8cf9a','d':'7d5230','w':'fff2d8'})
    props=[(BOX,116,233),(SPR['duck'],166,208)]

class Hotel(Theme):     # 붉은 벽지의 호텔 복도
    CE=-1.72;XL=-2.05;XR=2.3;rough=.6;power=.34;ambient=.10;line='160709'
    lights=[(x,-.75,z,1) for z in (3.4,6.0,8.6,11.2) for x in (-1.75,2.0)]
    RD=ramp('260a10 430f18 651722 8a2530 ad3b3c cf6250 eb9c78');WD=ramp('1a0d08 2e1910 4a2a18 6d4125 936037 bb8a56 e0ba84');CR=ramp('33231a 543c28 7c5d3c a58354 c9aa76 e6d0a0 f9ecc8')
    water='120f0a 1f1a10 32291a 4b3e26 6d5c38 9c8856 d6c58e';deep='100c07 1c160c 2c2314 40341e 594a2b 77653d 998557 c0ac7c';markcol='e0b04a'
    leg='3a0d14 5c141e 85202b ad323a cc4d4b e67d6a f6b795';legside='1a0d08 2e1910 4a2a18 6d4125 936037 bb8a56 e0ba84';glints='ffe0a0';foam='f0dcae'
    def paint(s,g):
        g.put(g.m==1,s.CR,-.6);g.put((g.m==1)&(at(g.x-.12,1.1,.05)|at(g.z,1.3,.05)),s.WD,.4);w=np.isin(g.m,(2,3));g.put(w,s.RD)
        a=(g.u/.34);b=(g.v/.34);r=(np.floor(b)%2)*.5;p=np.abs((a+r)%1-.5)+np.abs(b%1-.5);g.put(w&(p<.24)&(g.t<8.5),GOLD,-1.6);g.put(w&(p<.10)&(g.t<8.5),s.RD,-.6)
        g.put(w&(g.y>.02),s.WD);g.put(w&(g.y>.02)&(at(g.u,.62,.03)|(np.abs(g.y-.12)<.015)),s.WD,-1.3);g.put(w&(np.abs(g.y-.02)<.045),GOLD,-.5);g.put(w&(g.y<s.CE+.16),GOLD,-.8)
        z=(g.z-3.4)%2.6-1.3;d=(g.m==2)&(np.abs(z)<.42)&(g.y>-1.12);fr=(g.m==2)&(np.abs(z)<.52)&(g.y>-1.23)&~d;g.put(fr,GOLD,-.9);g.put(d,s.WD,-.5)
        pn=d&(np.abs(np.abs(z)-.0)<.30)&(((g.y>-1.0)&(g.y<-.5))|((g.y>-.36)&(g.y<.30)));g.put(pn,s.WD,-1.4);g.put(d&(np.abs(z)<.24)&(((g.y>-.94)&(g.y<-.56))|((g.y>-.30)&(g.y<.24))),s.WD,.1);g.put(d&(np.abs(z-.33)<.045)&(np.abs(g.y+.42)<.045),GOLD,1.5);g.put(d&(np.abs(z)<.09)&(np.abs(g.y+.75)<.05),GOLD,.8)
        z2=(g.z-3.4+1.3)%2.6-1.3;lamp=(g.m==2)&(np.abs(z2)<.15)&(g.y>-.95)&(g.y<-.62);g.lit(lamp,'ffc861');g.lit(lamp&(np.abs(z2)<.08)&(g.y>-.9),'fff3c4');g.put((g.m==2)&(np.abs(z2)<.05)&(g.y>-.62)&(g.y<-.45),GOLD,.6)
        ha=(g.m==2)&~lamp&(np.abs(z2)<.30)&(z2*z2+(g.y+.8)**2<.10);g.put(ha,s.RD,1.0)
    def ledge(s,g):
        a=ramp(s.leg);g.put((g.m==7)&(g.x>LED[1]-.12)&(g.x<LED[1]-.08),GOLD,.2);g.put((g.m==7)&(g.z<LED[4]+.10)&(g.z>LED[4]+.07),GOLD,.2);p=np.abs((g.x/.22)%1-.5)+np.abs((g.z/.14)%1-.5);g.put((g.m==7)&(p<.16)&(g.x<LED[1]-.16)&(g.z>LED[4]+.12),GOLD,-1.2)
        g.put((g.m==8)&(g.y<.455),GOLD,.6);g.put((g.m==8)&(at(g.u,.32,.02)|(np.abs(g.y-.49)<.01)),ramp(s.legside),-1.4)
    def floor(s,g):p=np.abs((g.x/.7)%1-.5)+np.abs((g.z/.7)%1-.5);g.mark=(g.m==30)&(np.abs(g.x-.12)<1.15)&((np.abs(p-.36)<.05)|(np.abs(np.abs(g.x-.12)-1.1)<.04))
    BAG=(['....ddd....','...d...d...','bbbbbbbbbbb','bybbbbbbbyb','blblllllblb','bybbbbbbbyb','bbbbbbbbbbb'],{'d':'3a2415','b':'8d5a34','l':'bb8a56','y':'f4bd35'})
    props=[(BAG,118,231)]

class Boiler(Theme):    # 보일러실
    off='8a2c14';CE=-2.0;rough=1.3;power=1.15;ambient=.03;line='0c0808'
    lights=[(.1,-1.5,z,1) for z in (3.0,6.2,9.4)]+[(-1.5,.1,4.2,.55),(1.9,.1,6.9,.55)]
    cyls=[(-1.95,4.4,.62,-1.45,9,9),(2.25,4.7,.58,-1.45,9,9),(-1.95,7.3,.62,-1.45,9,9),(2.25,7.6,.58,-1.45,9,9),(-1.95,10.2,.62,-1.45,9,9),(2.25,10.4,.58,-1.45,9,9)]
    boxes=[(-1.35,-1.17,-1.62,-1.44,1.2,12,10),(-1.08,-.96,-1.8,-1.68,1.2,12,11),(1.32,1.52,-1.66,-1.46,1.2,12,10),(1.62,1.72,-1.40,-1.30,1.2,12,11)]+[(-2.8,3,-1.95,-1.78,z,z+.18,10) for z in (3.2,6.0,8.8)]
    IR=ramp('130f10 211917 33271f 4b392b 69503a 92734f c6a273');RU=ramp('2a0f0a 4a1a0d 702a12 9a411a c4622a e58f4b ffca86');CO=ramp('0c1c1c 143030 1e4845 2c645c 458577 74ad97 b5d8bd')
    water='0d0e11 171a1f 252a31 383f46 555d62 848a87 c6c4b0';deep='0a0b0e 13151a 1d2127 2a3038 3b434c 515b63 717c80 9da49d';markcol='e0742a'
    leg='15161a 24272c 383d43 51585e 70797c 98a19f c8cec5';legside='0d0e11 17191d 25292e 383e44 525a5f 767f80 a5aca6';glints='ffb35a';foam='e8b070';reflect=.66;warm=2.2
    def paint(s,g):
        g.put(g.m<9,s.IR);br=np.isin(g.m,(2,3))&(at(g.y,.17,.014)|at(g.u+np.floor(g.y/.17)%2*.2,.4,.018))&(g.t<8.5);g.put(br,s.IR,-1.2);g.put((g.m==1)&at(g.x,.6,.04),s.IR,-1.2)
        c=g.m==9;g.put(c,s.RU,g.nx*-1.1*np.sign(g.x)-.5);band=c&(at(g.y+.1,.78,.05));g.put(band,s.IR,1.0+g.nx*-1.0*np.sign(g.x));ga=np.arctan2(g.nx,-g.nz);g.put(band&at(ga,.3,.05),s.IR,2.4)
        rs=c&(noise(ga*3,g.y,2.2,5)>.62);g.put(rs,s.RU,-1.3);gz=c&((ga-np.where(g.x<0,.62,-.62))**2+(g.y+.62)**2*1.2<.035);g.put(gz,ramp('50483a 7d745f aaa288 cfc8ad e8e3cd f6f3e4 ffffff'),1.2);gc=c&(np.abs(ga-np.where(g.x<0,.62,-.62))<.02)&(np.abs(g.y+.66)<.08);g.c[gc]=hx('c4301c')
        fire=c&(np.abs(ga-np.where(g.x<0,.62,-.62))<.23)&(np.abs(g.y-.10)<.15);g.lit(fire,'d8431a');g.lit(fire&(np.abs(g.y-.13)<.10)&(np.abs(ga-np.where(g.x<0,.62,-.62))<.17),'ff8a2b');g.lit(fire&(np.abs(g.y-.16)<.06)&(np.abs(ga-np.where(g.x<0,.62,-.62))<.10),'ffe08a');g.c[fire&at(ga,.115,.018)]=hx('1a0f0c')
        g.put(g.m==10,s.CO,.2);g.put((g.m==10)&at(g.u,1.1,.05),s.CO,1.6);g.put(g.m==11,GOLD,-.8);g.put((g.m==11)&at(g.u,.8,.04),GOLD,-2.2)
        for (lx,_,lz,_) in s.lights[:3]:q=(g.x-lx)**2+(g.z-lz)**2;g.lit((g.m==1)&(q<.26),'e8371f');g.lit((g.m==1)&(q<.14),'ff8a5a');g.lit((g.m==1)&(q<.05),'ffe6c0')
    def ledge(s,g):
        a=ramp(s.leg);g.put((g.m==7)&(((g.x/.07+g.z/.05)%2<.5)),a,-1.5);e=(g.m==7)&((g.z<LED[4]+.045)|(g.x>LED[1]-.045));g.put(e,GOLD,.8);dg=((g.u*5+g.y*5)%1)<.5;o=(g.m==8)&(g.y<.5);g.put(o&dg,GOLD,.6);g.put(o&~dg,ramp('0c0b0c 141214 1f1c1d 2d292a 403a3a 5a5250 7a7069'))
    def floor(s,g):g.mark=(g.m==30)&(at(g.x-.1,.5,.04)|at(g.z,1.1,.05))&(np.abs(g.x-.1)<1.3)
    BAR=(['..ooooo..','.ooooooo.','oohhhhhoo','ooooooooo','owwwwwwwo','ooooooooo','.ddddddd.'],{'o':'c4622a','h':'e58f4b','w':'2a1a14','d':'702a12'})
    props=[(BAR,120,230)]

class Server(Theme):    # 불빛이 깜빡이는 서버실
    off='123038';CE=-1.95;rough=.5;power=.42;ambient=.07;line='040810'
    lights=[(.12,-1.6,z,1) for z in (2.6,5.4,8.2,11)]
    boxes=[b for z in (2.7,5.0,7.3,9.6) for b in ((-9,-1.40,-1.42,9,z,z+1.95,9),(1.70,9,-1.42,9,z,z+1.95,9))]+[(-1.15,-.75,-1.72,-1.62,1.2,12,10),(1.0,1.45,-1.72,-1.62,1.2,12,10)]
    NV=ramp('070c16 0c1626 13233a 1d3551 2d4e6e 4f7893 93b9c6');BK=ramp('05080f 0a101b 111a29 1a273a 273950 3c546e 65829a');GR=ramp('0a1210 13211e 1f342f 304c45 496a60 709487 a9c8ba')
    water='06101e 0a1b30 102a46 1a405f 2c6180 4f90a6 98cfd2';deep='030812 060f20 0a1a32 0f2847 163a5e 215078 316b92 4d8cae';markcol='4fd6c0'
    leg='141d2a 223040 35495a 4d6677 6d8998 97b2ba cbdedd';legside='0a101a 121b28 1c2a3a 2a3d50 3e566b 5b7788 8aa5ae';glints='7ff0dc';foam='8fe8dc';reflect=.7
    def paint(s,g):
        g.put(g.m<9,s.NV);g.put(np.isin(g.m,(1,3))&(at(g.u,.6,.02)|at(g.v,.6,.02)),s.NV,-1.1);g.put(g.m==10,s.GR,.4);g.put((g.m==10)&at(g.z,.3,.05),s.GR,-1.5)
        b=g.m==9;side=b&(np.abs(g.nx)>.5);g.put(b,s.BK,.3);zz=(g.z-2.7)%2.3;u=zz/.65;q=u%1;un=(g.y+1.34)/.135;fr=un%1;edge=(q<.06)|(q>.94);g.put(side&~edge,s.BK,-.5+(cell(u,un,4)-.5)*.9);g.put(side&~edge&(fr<.16),s.BK,-2);g.put(side&edge,s.BK,1.1)
        vent=side&~edge&(cell(u+np.floor(g.z/2.3)*7,un,6)>.62);g.put(vent&at(q,.12,.03),s.BK,-2)
        kk=q/.11;on=side&~edge&(fr>.40)&(fr<.75)&(q>.55)&(q<.92)&(kk%1<.62);h=cell(kk+np.floor(u)*13+np.floor(g.z/2.3)*31,un+(g.x>0)*57,9)
        g.lit(on&(h>.40),'2fd8a8');g.lit(on&(h>.66),'9dffe0');g.lit(on&(h>.80),'35b4ff');g.lit(on&(h>.93),'ffb83d');g.c[on&(h<=.40)]=hx('123038')
        scr=side&(np.abs(q-.36)<.24)&(un>4)&(un<6.9)&(cell(u+np.floor(g.z/2.3)*5,g.x*0,3)>.55);g.lit(scr,'0f5e58');g.lit(scr&at(g.y,.075,.018)&(cell(q*30,g.y/.075,2)>.4),'63f2c8')
        fz=b&(np.abs(g.nz)>.5);w=g.x-np.where(g.x<0,-1.40,1.70);w=np.abs(w);g.put(fz,s.BK,.6);g.put(fz&(w>.07)&(w<1.02),s.BK,-.6+(cell(np.zeros_like(un),un,12)-.5)*1.1);g.put(fz&(w>.07)&(w<1.02)&(fr<.14),s.BK,-2);g.put(fz&(w>.14)&(w<.60)&at(w,.055,.014)&(cell(un*0,un,13)>.45),s.BK,-2)
        k3=w/.055;f3=fz&(w>.68)&(w<.96)&(k3%1<.6)&(fr>.38)&(fr<.75);h3=cell(k3,un,14);g.c[f3]=hx('123038');g.lit(f3&(h3>.45),'2fd8a8');g.lit(f3&(h3>.7),'9dffe0');g.lit(f3&(h3>.84),'35b4ff');g.lit(f3&(h3>.94),'ffb83d')
        s3=fz&(w>.14)&(w<.60)&(un>3)&(un<5.9);g.lit(s3,'0f5e58');g.lit(s3&at(g.y,.07,.017)&(cell(w*28,g.y/.07,2)>.4),'63f2c8');g.put(b&(g.ny<-.5),s.BK,1)
        for (lx,_,lz,_) in s.lights:o=(g.m==1)&(np.abs(g.x-lx)<.40)&(np.abs(g.z-lz)<.16);g.lit(o,'8fe4f5');g.lit(o&(np.abs(g.x-lx)<.33)&(np.abs(g.z-lz)<.09),'f0ffff')
    def ledge(s,g):
        a=ramp(s.leg);g.put((g.m==7)&(at(g.x,.34,.012)|at(g.z,.19,.01)),a,-1.6);g.put((g.m==7)&at(g.x,.057,.011)&at(g.z,.04,.008),a,-1.4);e=(g.m==7)&((g.z<LED[4]+.03)|(g.x>LED[1]-.03));g.c[e]=hx('4fe0c4');g.put((g.m==8)&at(g.u,.28,.02),ramp(s.legside),-1.4);g.c[(g.m==8)&(g.y<.445)]=hx('2a9c90')
    def floor(s,g):g.mark=(g.m==30)&(at(g.x-.12,.65,.03)|at(g.z,.65,.035))
    KEY=(['kkkkkkkkkkkk','kwkwkwkwkwkk','kkwkwkwkwkwk','kwkgggggkwkk','kkkkkkkkkkkk'],{'k':'263548','w':'c4d6dc','g':'7ff0dc'})
    props=[(KEY,116,236),(SPR['duck'],166,206)]
THEMES={'pool':Pool,'store':Store,'hotel':Hotel,'boiler':Boiler,'server':Server}
DOOR=(108,140,154,186)
def build(name,out):
    T=THEMES[name]();pics=[]
    for shut in (False,True):
        a=np.clip(np.concatenate([scene(T,shut),under(T)],0),0,1)
        a=np.asarray(Image.fromarray((a*255).astype('uint8')).quantize(60,method=Image.Quantize.MEDIANCUT,dither=0).convert('RGB'))/255.
        o,c=T.keep;a[:H][o]=c[o]          # 노란 문과 불빛은 색을 줄이기 전 색 그대로
        for spr,x,y in T.props:stamp(a,spr,x,y,T.foam)
        plate(a);pics.append(Image.fromarray((a*255).astype('uint8')))
    big=lambda i:i.resize((i.width*P,i.height*P),0)
    if T.off:                             # 불빛 몇 개가 꺼진 장면 두 장(번갈아 덮어 깜빡이게 한다)
        from scipy.ndimage import label
        g=T.keep[0]&(T.keep[1].sum(-1)>0)&~T.isdoor;lab,n=label(g);size=np.bincount(lab.ravel());rng=np.random.default_rng(5);both=Image.new('RGBA',(W*2,H))
        for k in (0,1):
            dead=(rng.random(n+1)<.4)&(size<26);dead[0]=False;a=np.zeros((H,W,4),'uint8');o=dead[lab];a[o]=[*(hx(T.off)*255).astype(int),255];both.paste(Image.fromarray(a),(k*W,0))
        big(both).save(f'{out}/rooms_{name}_blink.png')
    big(pics[0]).crop((0,0,804,1960)).save(f'{out}/rooms_{name}.png');big(pics[1].crop(DOOR)).save(f'{out}/rooms_{name}_shut.png')
if __name__=='__main__':
    for n in (sys.argv[2:] or THEMES):build(n,sys.argv[1])
