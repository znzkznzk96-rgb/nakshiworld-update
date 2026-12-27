"""펫 오라(2.41): 펫마다 다른 기운. 펫 띠의 겉모양을 재서 여덟 장면이 이어지는 띠를 만든다.
펫 그림을 바꾸면 pets.py 다음에 이 파일만 다시 돌리면 새 모양에 맞는다. 몸 안쪽은 비어 있고 몸 앞을 지나는 기운도 있어 펫 다음에 겹쳐 그린다.
사용: python3 automation/pet_art/aura.py [펫…]   → game/art/pet_hut/pets/<펫>_fx_{idle,trick}.png, pets/small/<펫>_fx_{idle,move,work,trick}.png"""
import pathlib,sys,zlib
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from pets import KIN,N
D=pathlib.Path(__file__).resolve().parents[2]/'game/art/pet_hut/pets';Z=1.25      # 거리와 굵기의 기준. 키우면 모든 오라가 함께 커진다(작은 펫은 0.95)
# 기운마다: 바깥, 가운데, 안쪽, 몸에 닿는 빛
INK=dict(fire=['5c0a12','c42a18','ff7a24','ffdf86'],ember=['7a2a0c','e0641c','ffa53a','fff0b0'],ghost=['26206e','5b3fd0','a183ff','efe4ff'],storm=['0a4a64','17a0b4','5cecdc','e6fffb'],
 cosmos=['2a1560','5a3ad0','8f7bff','f2ecff'],moon=['33407e','6c84cc','b9ccff','ffffff'],holy=['8a5210','e09a24','ffd35c','fff8d2'],jade=['0b4a34','179a62','58ee9c','e4ffee'],
 leaf=['1f5a1c','4aa832','a4ea5a','f6ffd0'],rune=['3a1470','7c34d8','c07cff','f8e6ff'],sand=['8a5a1c','d49a3c','ffd27a','fff6d6'],water=['12508c','2f98e0','86dcff','f0fdff'],night=['3a3a78','6f70c8','b0b4ff','f4f2ff'],
 warm=['8a4a14','e09030','ffcf70','fff4d0'],moss=['2a5a2a','58a848','a8e07a','f2ffd8'],wind=['3a6a80','70b4cc','bfe8f4','ffffff'],spore=['7a2a3a','d8604a','ffb070','fff0c8'],snow=['6a7a9a','a8bcd8','e0ecfa','ffffff'],sun=['8a6a10','e0b830','ffe878','fffbe0'],gold=['7a5a20','e0a83c','ffe08a','fffbe0'])
def rgb(h):return np.array([int(h[i:i+2],16) for i in (0,2,4)],float)
def rnd(*k):return (zlib.crc32(repr(k).encode())%100003)/100003.
def frames(k,kind,small=False):
    a=np.array(Image.open((D/'small' if small else D)/('%s_%s.png'%(k,kind))).convert('RGBA'));h=a.shape[0];return [a[:,i*h:i*h+h] for i in range(N)]
class Noise:
    """위로 흐르며 여덟 장면 뒤에 처음으로 돌아오는 얼룩"""
    def __init__(s,seed,w,h,py):s.g=np.random.default_rng(seed).random((py,64));s.w,s.h,s.py=w,h,py
    def at(s,x,y,t):
        u=x/s.w+7.3;v=(y+t*s.py*s.h/N)/s.h;i=np.floor(u).astype(int);j=np.floor(v).astype(int);a=u-i;b=v-j;a=a*a*(3-2*a);b=b*b*(3-2*b);q=lambda di,dj:s.g[(j+dj)%s.py,(i+di)%64]
        return (q(0,0)*(1-a)+q(1,0)*a)*(1-b)+(q(0,1)*(1-a)+q(1,1)*a)*b
class Cel:
    """한 장면: 몸 겉모양과 그 둘레에 찍는 점"""
    def __init__(s,body,pad):
        h=body.shape[0];s.n=h+pad*2;s.pad=pad;s.m=np.zeros((s.n,s.n),bool);s.m[pad:pad+h,pad:pad+h]=body[...,3]>40;s.c=np.zeros((s.n,s.n,4));l,q=nd.label(s.m,np.ones((3,3)));y,x=np.nonzero(l==1+int(np.argmax(nd.sum(s.m,l,range(1,q+1)))));s.x0,s.x1,s.y0,s.y1=[float(v) for v in (x.min(),x.max(),y.min(),y.max())];s.cx=(s.x0+s.x1)/2;s.cy=(s.y0+s.y1)/2
        s.g=float(pad+h-1);s.Y,s.X=np.mgrid[0:s.n,0:s.n].astype(float);s.lv=np.full((s.n,s.n),-1)      # g=땅
    def put(s,x,y,ink,a=1.,front=False):
        x,y=int(np.floor(x+.5)),int(np.floor(y+.5))
        if 0<=x<s.n and 0<=y<s.n and a>0.02 and (front or not s.m[y,x]):
            o=s.c[y,x];na=a+o[3]*(1-a);o[:3]=(ink*a+o[:3]*o[3]*(1-a))/na;o[3]=na
    def dab(s,x,y,r,ink,a=1.,front=False):
        """동그란 점. r은 굵기(도트)"""
        x,y=np.floor(x+.5),np.floor(y+.5);k=int(np.ceil(r))
        for j in range(-k,k+1):
            for i in range(-k,k+1):
                if i*i+j*j<=r*r+.3:s.put(x+i,y+j,ink,a,front)
    def flame(s,seed,ink,t,R,up=2.1,low=.45,alpha=(.42,.72,.95),rim=.8,w=5.,wave=1.2):
        """몸에서 피어오르는 기운. R은 닿는 거리, up은 위로 늘어나는 정도, low는 발치에서 남는 비율"""
        R,w,wave=R*Z,w*Z,wave*Z;a,(ya,_)=nd.distance_transform_edt(~s.m,sampling=(1/up,1),return_indices=True);b=nd.distance_transform_edt(~s.m,sampling=(1.5,1));d=np.where(ya>s.Y,a,b)
        x=s.X+wave*np.sin(2*np.pi*(s.Y/(11*Z)+t/N));k=Noise(seed,w,7*Z,3).at(x,s.Y,t)*.60+Noise(seed+1,w*.55,3*Z,8).at(x,s.Y,t)*.27+Noise(seed+2,w*.27,1.6*Z,12).at(x,s.Y,t)*.13
        tall=np.clip((s.y1-s.Y)/max(1,s.y1-s.y0),0,1);r=R*(low+(1.15-low)*tall)*np.clip((k-.22)*2.1,.0,1.5)*np.clip(np.minimum(s.Y-1,np.minimum(s.X,s.n-1-s.X)*2)/(9*Z),0,1);L=np.where((d>0)&(r>.3),1-(d-.5)/np.maximum(r,.01),-1)
        for lo,q in ((0,0),(.36,1),(.68,2)):
            z=(L>lo)&~s.m
            if q==0:lab,cnt=nd.label(z,np.ones((3,3)));sz=nd.sum(z,lab,range(1,cnt+1)) if cnt else [];z&=~np.isin(lab,[i+1 for i,v in enumerate(sz) if v<7])
            s.c[z]=np.r_[rgb(ink[q]),alpha[q]];s.lv[z]=q
        if rim>0:
            for far,f in ((2.01,rim*.45),(1.01,rim)):z=(d<=far)&~s.m&(k>.50);s.c[z]=np.r_[rgb(ink[2])*(1-f)+rgb(ink[3])*f,.96];s.lv[z]=3
    def star(s,x,y,n,ink,a=1.,front=False):
        """네 갈래 별. 팔은 끝으로 갈수록 어둡다"""
        m=[1,3,5][min(n,2)]
        for i in range(m,0,-1):
            f=i/(m+.01)
            for dx,dy in ((i,0),(-i,0),(0,i),(0,-i)):s.put(np.floor(x+.5)+dx,np.floor(y+.5)+dy,rgb(ink[3 if f<.35 else 2 if f<.75 else 1]),a,front)
        if n>1:
            for dx,dy in ((1,1),(-1,1),(1,-1),(-1,-1)):s.put(np.floor(x+.5)+dx,np.floor(y+.5)+dy,rgb(ink[2]),a*.9,front)
        s.put(np.floor(x+.5),np.floor(y+.5),rgb('ffffff'),a,front)
    def stamp(s,x,y,rows,pal,a=1.,front=False):
        h=len(rows);w=len(rows[0]);x=np.floor(x-(w-1)/2+.5);y=np.floor(y-(h-1)/2+.5)
        for j,r in enumerate(rows):
            for i,ch in enumerate(r):
                if ch!='.':s.put(x+i,y+j,rgb(pal[int(ch)]),a,front)
def flip(r):return [q[::-1] for q in r]
# ── 작은 그림 도장 (숫자는 INK 단계) ──
_l=['.....11','..1221.','.12321.','.13221.','12221..','11.....'];LEAF=[_l,['..111..','.12321.','1233221','.12221.','..111..'],flip(_l),['1......','.221...','.23322.','...1221','.....11']]
_p=['..333','.3333','33332','.3322','.221.','2....'];PETAL=[_p,['.33..','3333.','33332','.3322','..22.'],flip(_p),['.333.','33332','33322','.222.']]
_d=['...333.','.33333.','.333332','2333322','.223222','2..22..'];DOWN=[_d,['..33...','.3333..','333333.','2333332','.222222','...2...'],flip(_d)]
_q=['......333','.....3332','....33321','...33321.','..33321..','..3321...','.3321....','.221.....','2........'];_v=['..33.','.3332','.3332','33321','33321','33321','.3321','.321.','..21.','..2..','..2..'];QUILL=[_q,_v,flip(_q),flip(_v)]
CHIP=['..3332..','.333222.','33322221','33222211','.3222111','..22111.','...111..']
RUNE=[['...3...','..323..','.32.23.','32.3.23','.32.23.','..323..','...3...'],['3..3..3','3..3..3','33.3.33','.33333.','...3...','..333..','...3...'],['3333333','.3...3.','..3.3..','...3...','..323..','.32223.','3333333'],['..333..','.3...3.','3..3..3','3.333.3','3..3..3','.3...3.','..333..']]
BUBBLE=[['32','21'],['.32.','3..1','2..1','.21.'],['..332..','.3...2.','3.3...1','3.....1','2.....1','.2...1.','..211..'],['3..3..3','.......','..3.3..','3.....3','..3.3..','.......','3..3..3']]
MOON=['..333.','.332..','332...','332...','332...','.332..','..333.'];DROP=['.3.','.3.','322','321','.2.']
def ground_ring(c,t,ink,rx,ry,a,gap=3,turn=1,dy=0,thick=3):
    """발밑을 도는 고리: 뒤쪽 반은 몸에 가리고 앞쪽 반은 몸 앞을 지난다"""
    n=int(rx*11);cy=c.g+dy
    for i in range(n):
        q=2*np.pi*i/n;u=(i/n*gap-turn*t/N)%1;f=max(0.,1-u*1.35)
        if f>0:
            for w in range(max(1,int(np.ceil(thick*f**.6)))):c.put(c.cx+np.cos(q)*rx,cy+np.sin(q)*ry+w,rgb(ink[3 if f>.8 else 2 if f>.4 else 1]),a*f,np.sin(q)>.12)
def comet(c,t,ink,rx,ry,cy,tilt,phase=0.,tail=1.9,a=1.,head=1):
    """꼬리를 끌고 도는 빛 하나(한 바퀴 = 여덟 장면)"""
    m=int(tail*rx*1.4)
    for j in range(m,-1,-1):
        u=j/m;q=2*np.pi*(t/N+phase)-u*tail;x=np.cos(q)*rx;y=np.sin(q)*ry;c.dab(c.cx+x,cy+y+x*tilt,1. if u<.35 else .5,rgb(ink[3 if u<.12 else 2 if u<.5 else 1]),a*(1-u)**1.2,np.sin(q)>0)
    q=2*np.pi*(t/N+phase);x=np.cos(q)*rx;y=np.sin(q)*ry;c.star(c.cx+x,cy+y+x*tilt,head,ink,a,np.sin(q)>0)
def twinkle(c,k,t,spots,ink,a=1.):
    """자리에 박혀 깜빡이는 별. 자리는 몸 크기에 대한 비율"""
    w=(c.x1-c.x0)/2;h=(c.y1-c.y0)/2
    for i,(x,y,big) in enumerate(spots):
        u=(t/N+rnd(k,'tw',i))%1;f=max(0.,1-abs(u-.5)*2.6)
        if f>.12:c.star(c.cx+x*w,c.cy+y*h,(big if f>.62 else max(0,big-1)),ink,a*min(1,f*1.5))
def drift(c,k,t,n,ink,rows,side,fall,sway=3.,a=1.,front=.35,spin=2):
    """흔들리며 내려앉는 깃·잎"""
    for i in range(n):
        u=(t/N+i/n+rnd(k,i)*.1)%1;x=c.cx+(((i*.618+rnd(k,i,1)*.2)%1)*2-1)*side+np.sin(2*np.pi*(u*1+i*.37))*sway*Z;y=c.y0-5*Z+u*fall;f=min(1,u*6)*min(1,(1-u)*4);c.stamp(x,y,rows[int(u*spin*len(rows)+i)%len(rows)],ink,a*f,rnd(k,i,4)<front)
def rise(c,k,t,n,ink,tall,side,size=1,front=.3,a=1.):
    """발치에서 떠올라 스러지는 알갱이"""
    for i in range(n):
        u=(t/N+rnd(k,i))%1;x=c.cx+(rnd(k,i,1)*2-1)*side+np.sin(2*np.pi*(u+rnd(k,i,2)))*1.6*Z;y=c.y1-2-u*tall-rnd(k,i,3)*6*Z;f=min(1,u*5)*min(1,(1-u)*2.2);z=rnd(k,i,4)<front;big=size>1 and u<.62
        if big:c.dab(x,y,1.,rgb(ink[2]),a*f*.9,z);c.put(x,y+2,rgb(ink[1]),a*f*.8,z);c.put(x,y-1,rgb(ink[3]),a*f,z)
        c.put(x,y,rgb(ink[3 if u<.5 else 2]),a*f,z)
        if not big and u<.75:c.put(x,y+1,rgb(ink[2]),a*f*.8,z)
def orbit(c,t,n,rx,ry,draw,cy,turn=1,tilt=0.):
    """몸 둘레를 도는 것들: 뒤로 가면 가려지고 앞으로 오면 몸 위를 지난다"""
    for i in range(n):q=2*np.pi*((turn*t/N+i)/n+.13);x=np.cos(q)*rx;draw(c.cx+x,cy+np.sin(q)*ry+x*tilt,np.sin(q)>0,np.sin(q))
def arc(c,cx,cy,r,a0,a1,ink,a,sq=1.,thick=2):
    """양 끝이 가늘어지는 바람 줄"""
    m=int(r*abs(a1-a0)*1.6)+2
    for j in range(m):
        u=j/(m-1);q=a0+(a1-a0)*u;f=np.sin(np.pi*u)
        for w in range(max(1,int(round(thick*f)))):c.put(cx+np.cos(q)*(r+w),cy+np.sin(q)*(r+w)*sq,rgb(ink[3 if f>.8 else 2 if f>.45 else 1]),a*(.35+.65*f),np.sin(q)>.1)
def bolt(c,seed,x,y,x1,y1,ink,a=1.):
    def line(P,thick):
        for (ax,ay),(bx,by) in zip(P,P[1:]):
            m=int(max(abs(bx-ax),abs(by-ay)))+1
            for j in range(m+1):
                u=j/m;px,py=ax+(bx-ax)*u,ay+(by-ay)*u
                for w in (-1,thick):c.put(px+w,py,rgb(ink[1]),a*.8,True)
                for w in range(thick):c.put(px+w,py,rgb('ffffff'),a,True)
    n=max(4,int(max(abs(x1-x),abs(y1-y))/6));P=[(x,y)]+[(x+(x1-x)*i/n+(rnd(seed,i)-.5)*11,y+(y1-y)*i/n+(rnd(seed,i,1)-.5)*5) for i in range(1,n)]+[(x1,y1)];line(P,2);q=P[n//2];line([q,(q[0]+(rnd(seed)-.5)*16,q[1]+7),(q[0]+(rnd(seed)-.5)*22,q[1]+14)],1)
def slash(c,t,at,ink,cx,cy,r,a0,a1):
    """칼바람: 네 장면 만에 스쳐 지나가는 초승달"""
    u=(t-at)%N
    if u<4:
        s=[0,.12,.45,.8][u];e=[.45,1,1,1][u];f=[1,1,.75,.35][u];m=int(r*abs(a1-a0)*1.8)
        for j in range(m+1):
            v=j/m
            if s<=v<=e:
                w=np.sin(np.pi*v);q=a0+(a1-a0)*v;T=1+int(round(w*4.6))
                for d in range(T):c.put(cx+np.cos(q)*(r-d),cy+np.sin(q)*(r-d),rgb(ink[3 if d<=T*.4 else 2 if d<=T*.75 else 1]),f*(.5+.5*w),True)
def crescent(c,t,cx,cy,r,ink):
    """펫 뒤에 뜬 큰 초승달. 밝은 결이 한 바퀴 돈다"""
    d1=np.hypot(c.X-cx,c.Y-cy);d2=np.hypot(c.X-(cx+r*.42),c.Y-(cy-r*.16));z=(d1<=r)&(d2>r*.86)&~c.m&(c.lv<2);q=(np.arctan2(c.Y-cy,c.X-cx)/(2*np.pi)-t/N)%1;spot=np.zeros_like(z)
    for i,(a,b,s) in enumerate(((-.84,.10,.09),(-.70,-.42,.06),(-.66,.52,.07),(-.90,-.18,.04),(-.45,.80,.05))):spot|=np.hypot(c.X-(cx+a*r),c.Y-(cy+b*r))<s*r
    g=np.where(d1>r-1.2,1,np.where(d1>r-3.2,3,np.where(q<.15,3,np.where(spot,1,2))))
    for lv,al in ((1,.85),(2,.95),(3,1.)):w=z&(g==lv);c.c[w]=np.r_[rgb(ink[lv])*(1 if lv!=1 else .75)+(rgb(ink[2])*.25 if lv==1 else 0),al]
def nimbus(c,t,ink,cx,cy,r,a=1.):
    """등 뒤에 뜬 큰 고리. 구슬 여덟 개가 고리를 따라 돈다"""
    for d,lv,f in ((0,2,1.),(1,2,1.),(2,1,.8),(-5,1,.6)):
        n=int((r+d)*9)
        for i in range(n):
            q=2*np.pi*i/n;g=(i/n-t/N)%.5;x,y=cx+np.cos(q)*(r+d),cy+np.sin(q)*(r+d);xi,yi=int(np.floor(x+.5)),int(np.floor(y+.5))
            if 0<=xi<c.n and 0<=yi<c.n and c.lv[yi,xi]<2:c.put(x,y,rgb(ink[3 if d in (0,1) and g<.09 else lv]),a*f)
    for i in range(8):q=2*np.pi*(i+t/N)/8;c.stamp(cx+np.cos(q)*(r+1),cy+np.sin(q)*(r+1),['..2..','.232.','23332','.232.','..2..'] if i%2==0 or 1 else [],ink,a)
# ── 펫마다의 기운 ──
def P(k,c,t):
    w=(c.x1-c.x0)/2;h=(c.y1-c.y0)/2;I=INK;z=Z;S=c.stamp
    if k=='d_chick':drift(c,k,t,2,I['sun'],DOWN,w+3*z,h*2+6*z,2,.95,.2)
    elif k=='d_frog':
        for i in range(2):u=(t/N+i*.5)%1;S(c.cx+(-1 if i else 1)*(w*.8+u*6*z),c.g-2-np.sin(np.pi*u)*(h*1.6+i*4),DROP,I['water'],1-u*.35)
    elif k=='d_mouse':twinkle(c,k,t,[(-1.3,-.9,1),(1.35,-.2,1),(-.2,-1.5,1)],I['gold'],.95)
    elif k=='c_mushroom':rise(c,k,t,7,I['spore'],h*2+7*z,w+3*z,2,.15)
    elif k=='c_puffbird':drift(c,k,t,3,I['snow'],DOWN,w+3*z,h*2+7*z,3,.95,.25)
    elif k=='c_slime':
        for i in range(3):u=(t/N+i/3)%1;S(c.cx+[-.75,.15,.8][i]*w+np.sin(2*np.pi*(u+i*.3))*1.5*z,c.y0+3-u*min(h+11*z,c.y0-5),BUBBLE[0 if u<.18 else 1 if u<.42 else 2 if u<.86 else 3],I['water'],1 if u<.86 else .7)
    elif k=='b_hamster':c.flame(7,I['warm'],t,3.2,1.7,.5,(.2,.34,.5),0,5);drift(c,k,t,4,I['sun'],PETAL,w+5*z,h*2+7*z,3,1,.2);twinkle(c,k,t,[(-1.35,-1.05,1),(1.4,-.7,1)],I['warm'])
    elif k=='b_hedgehog':c.flame(8,I['moss'],t,3.,1.6,.6,(.2,.32,.46),0,5);orbit(c,t,3,w+6*z,4.5*z,lambda x,y,fr,s:S(x,y-1.5*z*np.sin(x*.4/z),LEAF[(t//2)%4],I['leaf'],1,fr),c.cy+2*z,1,.12)
    elif k=='b_sparrow':
        for i in range(3):q=2*np.pi*(t/N+i/3.);arc(c,c.cx,c.cy+(-.55+i*.55)*h,w+4*z+i%2*2*z,q,q+1.9,I['wind'],.95,.34,3)
        drift(c,k,t,1,I['wind'],DOWN,w+4*z,h*2+6*z,3,.9)
    elif k=='a_fennec':
        c.flame(11,I['sand'],t,3.6,1.9,.5,(.32,.5,.8),.55,4);ground_ring(c,t,I['sand'],w+6*z,4.4*z,1,2,1,0,3);ground_ring(c,t,I['sand'],w+3*z,3.2*z,.85,2,1,-6*z,2);orbit(c,t,6,w+8*z,5.2*z,lambda x,y,fr,s:c.dab(x,y-3*z,.6,rgb(I['sand'][3]),1,fr),c.g-4*z);rise(c,k,t,5,I['sand'],h*2+6*z,w+5*z,1,.2)
    elif k=='a_otter':
        c.flame(12,I['water'],t,3.2,1.5,.7,(.34,.5,.8),.6,4.5,1.8);ground_ring(c,t,I['water'],w+7*z,4.4*z,1,2,1,0,3);orbit(c,t,4,w+6*z,5*z,lambda x,y,fr,s:S(x,y,BUBBLE[2] if s>-.2 else BUBBLE[1],I['water'],1,fr),c.cy-1,1,-.18);rise(c,k,t,4,I['water'],h*2+8*z,w+3*z,1,.2)
    elif k=='a_owl':
        c.flame(13,I['night'],t,4.4,2.,.45,(.4,.6,.85),.55,5);twinkle(c,k,t,[(-1.45,-1.1,1),(1.5,-.75,1),(-1.45,.35,1),(.75,-1.6,1)],I['gold']);orbit(c,t,1,w+7*z,5*z,lambda x,y,fr,s:S(x,y,MOON,I['gold'],1,fr),c.cy-h*.5,1,-.2)
    elif k=='s_fairy':
        c.flame(21,I['jade'],t,4.2,2.1,.5,(.34,.55,.85),.6,4);comet(c,t,I['leaf'],w+6*z,5.5*z,c.cy+1,-.3,0,2.4);comet(c,t,I['sun'],w+6*z,5.5*z,c.cy+1,.3,.5,2.4);drift(c,k,t,3,I['leaf'],LEAF,w+6*z,h*2+8*z,3,.95,.2);rise(c,k,t,5,I['sun'],h*2+9*z,w+6*z,1,.2)
    elif k=='s_tome':
        c.flame(22,I['rune'],t,6.2,2.3,.5,(.42,.66,.92),.6,5);orbit(c,t,3,w+8*z,6*z,lambda x,y,fr,s:S(x,y,RUNE[t//2%4],I['rune'],1,fr),c.cy,1,.14);ground_ring(c,t,I['rune'],w+7*z,4.4*z,.95,3,-1,1,2);rise(c,k,t,5,I['rune'],h*2+11*z,w+4*z,2,.15)
    elif k=='s_wisp':
        c.flame(23,I['ember'],t,6.4,2.4,.4,(.42,.7,.95),.75,5);rise(c,k,t,9,I['ember'],h*2+12*z,w+5*z,2,.2)
        def spark(x,y,fr,s):S(x,y,['..3..','..3..','.332.','.332.','33322','23322','.122.'],I['ember'],1,fr)
        orbit(c,t,3,w+8*z,5*z,spark,c.cy+2*z,1,.1)
    elif k=='ss_golem':
        c.flame(31,I['jade'],t,6.4,1.9,.75,(.42,.68,.92),.8,5.5);ground_ring(c,t,I['jade'],w+8*z,5.4*z,1,3,1,1,4);orbit(c,t,5,w+9*z,7*z,lambda x,y,fr,s:S(x,y+1.6*z*np.sin(2*np.pi*t/N+x*.2/z),CHIP,['','2e302c','6a6c62','b8c4a4'],1,fr),c.cy-2*z,1,-.16);rise(c,k,t,7,I['jade'],h*2+9*z,w+7*z,2,.2)
    elif k=='ss_knight':
        c.flame(32,I['ghost'],t,8.,2.3,.55,(.42,.7,.94),.8,5.5);R=max(w,h)+9*z;slash(c,t,1,I['snow'],c.cx-2*z,c.cy,R,-2.5,.2);slash(c,t,5,I['ghost'],c.cx+2*z,c.cy,R-z,3.6,1.2);rise(c,k,t,7,I['ghost'],h*2+11*z,w+5*z,2,.2);ground_ring(c,t,I['ghost'],w+6*z,4.6*z,.9,2,1,1,2)
    elif k=='ss_storm':
        c.flame(33,I['storm'],t,6.6,1.8,.7,(.4,.64,.9),.8,6,2.2)
        for i in range(3):
            q=2*np.pi*(t/N+i/3.);y=c.cy+(-.7+i*.75)*h;arc(c,c.cx,y,w+(7+i*2)*z,q,q+2.5,I['storm'],1,.34,4);q+=np.pi;arc(c,c.cx,y,w+(7+i*2)*z,q,q+1.2,I['wind'],.85,.34,2)
        for at,x,y,x1,y1 in ((1,-w-9*z,-h-7*z,-w+1,h*.4),(5,w+8*z,-h-4*z,w-3*z,h+1)):
            u=(t-at)%N
            if u in (0,1,3):bolt(c,('b',at,u),c.cx+x,c.cy+y,c.cx+x1,c.cy+y1,I['sun'],1 if u<2 else .55)
    elif k=='sss_apostle':
        c.flame(41,I['cosmos'],t,11,2.2,.6,(.5,.74,.95),.8,6.5);twinkle(c,k,t,[(-1.55,-1.05,2),(1.65,-1.15,2),(-1.75,.1,1),(1.85,.25,1),(.2,-1.7,2),(-.95,-1.5,1),(1.2,-1.55,1),(-1.5,.85,1),(1.5,.9,1)],I['gold']);R=w+12*z;n=int(R*9)
        for i in range(n):
            q=2*np.pi*i/n;x=np.cos(q)*R;y=np.sin(q)*7*z;g=(i/n-t/N)%(1/3);c.put(c.cx+x,c.cy+3*z+y-x*.2,rgb(I['cosmos'][3 if g<.05 else 2]),.95 if g<.12 else .5,np.sin(q)>0)
            if g<.09:c.put(c.cx+x,c.cy+3*z+y-x*.2+1,rgb(I['cosmos'][2]),.9,np.sin(q)>0)
        orbit(c,t,3,R,7*z,lambda x,y,fr,s:c.star(x,y,2 if s>-.4 else 1,I['gold'],1,fr),c.cy+3*z,1,-.2);rise(c,k,t,6,I['cosmos'],h*2+12*z,w+8*z,2,.15)
    elif k=='sss_demon':c.flame(42,I['fire'],t,13,2.4,.7,(.6,.86,1.),.95,6.5,1.6);ground_ring(c,t,I['fire'],w+6*z,5.6*z,1,3,-1,1,4);rise(c,k,t,14,I['ember'],h*2+16*z,w+7*z,2,.25)
    elif k=='sss_lunar':
        c.flame(43,I['moon'],t,6.,1.7,.8,(.42,.62,.9),.8,6,2.);crescent(c,t,c.cx-2*z,c.cy-h*.18,h+5*z,I['moon']);twinkle(c,k,t,[(1.65,-1.1,2),(-1.2,-1.4,1),(1.8,.1,1),(.7,-1.55,1),(-1.85,.75,1)],I['moon']);drift(c,k,t,4,I['moon'],DOWN,w+10*z,h*2+12*z,4,1,.2);ground_ring(c,t,I['moon'],w+8*z,5.*z,.95,2,1,1,3)
    elif k=='sss_seraph':
        c.flame(44,I['holy'],t,6.4,1.8,.7,(.44,.68,.92),.9,6.,1.4);nimbus(c,t,I['holy'],c.cx,c.cy-h*.2,h+5*z);ground_ring(c,t,I['holy'],h+6*z,5.4*z,1,3,1,1,4);drift(c,k,t,5,['','c8a05a','ffeec2','ffffff'],QUILL,h+12*z,h*2+14*z,4,1,.0,1);rise(c,k,t,8,I['holy'],h*2+14*z,h+7*z,2,.2)
PAD=dict(d=14,c=18,b=18,a=20,s=26,ss=28,sss=38)
def steady(cs):
    """몸짓이 커도 기운의 중심이 덜컹거리지 않게, 가로는 한 값으로 두고 세로는 이웃 장면과 고르게 한다"""
    for a in ('x0','x1'):
        v=float(np.median([getattr(c,a) for c in cs]))
        for c in cs:setattr(c,a,v)
    for a in ('y0','y1'):
        v=np.array([getattr(c,a) for c in cs]);v=(np.roll(v,1)+v*2+np.roll(v,-1))/4
        for c,q in zip(cs,v):setattr(c,a,float(q))
    for c in cs:c.cx=(c.x0+c.x1)/2;c.cy=(c.y0+c.y1)/2
def make(k,kind,small=False):
    global Z
    Z=.95 if small else 1.25;pad=PAD[k.split('_')[0]];cs=[Cel(b,pad*3//4+pad%2 if small else pad) for b in frames(k,kind,small)];steady(cs)
    for t,c in enumerate(cs):P(k,c,t)
    a=np.concatenate([c.c for c in cs],1);o=np.zeros(a.shape,np.uint8);o[...,:3]=np.clip(a[...,:3],0,255).round();o[...,3]=np.clip(a[...,3]*255,0,255).round();o[o[...,3]<20]=0;return Image.fromarray(o)
if __name__=='__main__':
    for k in (sys.argv[1:] or KIN):
        for kind in ('idle','trick'):make(k,kind).save(D/('%s_fx_%s.png'%(k,kind)))
        for kind in ('idle','move','work','trick'):make(k,kind,True).save(D/('small/%s_fx_%s.png'%(k,kind)))
