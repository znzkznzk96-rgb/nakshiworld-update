"""펫 오라(2.41): 펫마다 다른 기운. 펫 그림의 겉모양을 재서 아홉 장면이 이어지는 띠를 만든다.
펫 그림을 바꾸면 이 파일만 다시 돌리면 새 모양에 맞는다. 몸 안쪽은 비워 두므로 펫 위에 겹쳐 그린다.
사용: python3 automation/pet_art/aura.py [펫…]   → game/art/pet_hut/pets/<펫>_fx_{idle,move,rv,dig}.png"""
import pathlib,sys,zlib
import numpy as np
from PIL import Image
from scipy import ndimage as nd
G=pathlib.Path(__file__).resolve().parents[2]/'game/art/pet_hut';D=G/'pets';N=9
# 기운마다: 바깥, 가운데, 안쪽, 몸에 닿는 빛
INK=dict(fire=['5c0a12','c42a18','ff7a24','ffdf86'],ember=['7a2a0c','e0641c','ffa53a','fff0b0'],ghost=['26206e','5b3fd0','a183ff','efe4ff'],storm=['0a4a64','17a0b4','5cecdc','e6fffb'],
 cosmos=['2a1560','5a3ad0','8f7bff','f2ecff'],moon=['33407e','6c84cc','b9ccff','ffffff'],holy=['8a5210','e09a24','ffd35c','fff8d2'],jade=['0b4a34','179a62','58ee9c','e4ffee'],
 leaf=['1f5a1c','4aa832','a4ea5a','f6ffd0'],rune=['3a1470','7c34d8','c07cff','f8e6ff'],sand=['8a5a1c','d49a3c','ffd27a','fff6d6'],water=['12508c','2f98e0','86dcff','f0fdff'],night=['3a3a78','6f70c8','b0b4ff','f4f2ff'],
 warm=['8a4a14','e09030','ffcf70','fff4d0'],moss=['2a5a2a','58a848','a8e07a','f2ffd8'],wind=['3a6a80','70b4cc','bfe8f4','ffffff'],spore=['7a2a3a','d8604a','ffb070','fff0c8'],snow=['6a7a9a','a8bcd8','e0ecfa','ffffff'],sun=['8a6a10','e0b830','ffe878','fffbe0'],cheese=['7a5a20','d8a83c','ffe08a','fffbe0'])
def rgb(h):return np.array([int(h[i:i+2],16) for i in (0,2,4)],float)
def rnd(*k):return (zlib.crc32(repr(k).encode())%100003)/100003.
def frames(k,kind):
    """장면 아홉 장의 겉모양(칸 크기는 그 띠의 한 칸)"""
    if kind=='rv':return [np.array(Image.open(G/('slot/rv_%s_%02d.png'%(k,i))).convert('RGBA')) for i in range(N)]
    a=np.array(Image.open(D/('%s_%s.png'%(k,'move' if kind=='idle' else kind))).convert('RGBA'));h=a.shape[0];return [a[:,(0 if kind=='idle' else i)*h:(0 if kind=='idle' else i)*h+h] for i in range(N)]
class Noise:
    """위로 흐르며 아홉 장면 뒤에 처음으로 돌아오는 얼룩"""
    def __init__(s,seed,w,h,py):s.g=np.random.default_rng(seed).random((py,64));s.w,s.h,s.py=w,h,py
    def at(s,x,y,t):
        u=x/s.w+7.3;v=(y+t*s.py*s.h/N)/s.h;i=np.floor(u).astype(int);j=np.floor(v).astype(int);a=u-i;b=v-j;a=a*a*(3-2*a);b=b*b*(3-2*b);q=lambda di,dj:s.g[(j+dj)%s.py,(i+di)%64]
        return (q(0,0)*(1-a)+q(1,0)*a)*(1-b)+(q(0,1)*(1-a)+q(1,1)*a)*b
class Cel:
    """한 장면: 몸 겉모양과 그 둘레에 찍는 점"""
    def __init__(s,body,pad):
        h=body.shape[0];s.n=h+pad*2;s.pad=pad;s.m=np.zeros((s.n,s.n),bool);s.m[pad:pad+h,pad:pad+h]=body[...,3]>40;s.c=np.zeros((s.n,s.n,4));l,q=nd.label(s.m,np.ones((3,3)));y,x=np.nonzero(l==1+int(np.argmax(nd.sum(s.m,l,range(1,q+1)))));s.x0,s.x1,s.y0,s.y1=x.min(),x.max(),y.min(),y.max();s.cx=(s.x0+s.x1)/2;s.cy=(s.y0+s.y1)/2
        s.Y,s.X=np.mgrid[0:s.n,0:s.n].astype(float);s.lv=np.full((s.n,s.n),-1)
    def put(s,x,y,ink,a=1.,front=False):
        x,y=int(np.floor(x+.5)),int(np.floor(y+.5))
        if 0<=x<s.n and 0<=y<s.n and a>0.02 and (front or not s.m[y,x]):
            o=s.c[y,x];na=a+o[3]*(1-a);o[:3]=(ink*a+o[:3]*o[3]*(1-a))/na;o[3]=na
    def flame(s,seed,ink,t,R,up=2.1,low=.45,alpha=(.42,.72,.95),rim=.8,w=5.,wave=1.2):
        """몸에서 피어오르는 기운. R은 닿는 거리, up은 위로 늘어나는 정도, low는 발치에서 남는 비율"""
        a,(ya,_)=nd.distance_transform_edt(~s.m,sampling=(1/up,1),return_indices=True);b=nd.distance_transform_edt(~s.m,sampling=(1.5,1));d=np.where(ya>s.Y,a,b)
        x=s.X+wave*np.sin(2*np.pi*(s.Y/11+t/N));k=Noise(seed,w,7,3).at(x,s.Y,t)*.68+Noise(seed+1,w*.55,3,9).at(x,s.Y,t)*.32
        tall=np.clip((s.y1-s.Y)/max(1,s.y1-s.y0),0,1);r=R*(low+(1.15-low)*tall)*np.clip((k-.22)*2.1,.0,1.5)*np.clip(np.minimum(s.Y-1,np.minimum(s.X,s.n-1-s.X)*2)/9,0,1);L=np.where((d>0)&(r>.3),1-(d-.5)/np.maximum(r,.01),-1)
        for lo,q in ((0,0),(.36,1),(.68,2)):
            z=(L>lo)&~s.m
            if q==0:lab,cnt=nd.label(z,np.ones((3,3)));sz=nd.sum(z,lab,range(1,cnt+1)) if cnt else [];z&=~np.isin(lab,[i+1 for i,v in enumerate(sz) if v<2])
            s.c[z]=np.r_[rgb(ink[q]),alpha[q]];s.lv[z]=q
        if rim>0:
            z=(d<=1.01)&~s.m&(k>.52);s.c[z]=np.r_[rgb(ink[2])*(1-rim)+rgb(ink[3])*rim,.96];s.lv[z]=3
    def star(s,x,y,n,ink,a=1.,front=False):
        s.put(x,y,rgb(ink[3]),a,front)
        for i in range(1,n+1):
            for dx,dy in ((i,0),(-i,0),(0,i),(0,-i)):s.put(x+dx,y+dy,rgb(ink[2] if i<n else ink[1]),a*(1 if i<n else .8),front)
    def stamp(s,x,y,rows,pal,a=1.,front=False,flip=False):
        h=len(rows);w=len(rows[0])
        for j,r in enumerate(rows):
            for i,ch in enumerate(r[::-1] if flip else r):
                if ch!='.':s.put(x+i-(w-1)/2,y+j-(h-1)/2,rgb(pal[int(ch)]),a,front)
def rise(c,k,t,n,ink,tall,side,size=1,front=.3,a=1.):
    """발치에서 떠올라 스러지는 알갱이"""
    for i in range(n):
        u=(t/N+rnd(k,i))%1;x=c.cx+(rnd(k,i,1)*2-1)*side+np.sin(2*np.pi*(u+rnd(k,i,2)))*1.6;y=c.y1-2-u*tall-rnd(k,i,3)*6;f=min(1,u*5)*min(1,(1-u)*2.2);z=rnd(k,i,4)<front
        c.put(x,y,rgb(ink[3 if u<.45 else 2]),a*f,z)
        if size>1 and u<.6:c.put(x,y+1,rgb(ink[2]),a*f*.8,z)
def orbit(c,k,t,n,rx,ry,draw,cy=None,turn=1,tilt=0.):
    """몸 둘레를 도는 것들: 뒤로 가면 가려지고 앞으로 오면 몸 위를 지난다"""
    cy=c.cy if cy is None else cy
    for i in range(n):
        q=2*np.pi*((turn*t/N+i)/n+.13);x=np.cos(q)*rx;y=np.sin(q)*ry;draw(c.cx+x,cy+y+x*tilt,np.sin(q)>0,i,np.sin(q))
def arc(c,t,cx,cy,r,a0,a1,ink,a,sq=1.,thick=1,front=False):
    m=int(r*abs(a1-a0)*1.6)+2
    for j in range(m):
        u=j/(m-1);q=a0+(a1-a0)*u;f=np.sin(np.pi*u)
        for w in range(thick):c.put(cx+np.cos(q)*(r+w),cy+np.sin(q)*(r+w)*sq,rgb(ink[3 if f>.8 else 2 if f>.45 else 1]),a*(.35+.65*f),front)
def bolt(c,seed,x,y,x1,y1,ink,a=1.,front=True):
    n=max(3,int(max(abs(x1-x),abs(y1-y))/3));P=[(x,y)]+[(x+(x1-x)*i/n+(rnd(seed,i)-.5)*6,y+(y1-y)*i/n+(rnd(seed,i,1)-.5)*3) for i in range(1,n)]+[(x1,y1)]
    for (ax,ay),(bx,by) in zip(P,P[1:]):
        m=int(max(abs(bx-ax),abs(by-ay)))+1
        for j in range(m+1):
            u=j/m;px,py=ax+(bx-ax)*u,ay+(by-ay)*u;c.put(px+1,py,rgb(ink[1]),a*.7,front);c.put(px,py,rgb('ffffff'),a,front)
# ── 작은 그림 도장 (숫자는 INK 단계) ──
LEAF=[['..12','.123','122.','1...'],['1...','122.','.123','..12'],['.11.','1232','.12.'],['.12.','1232','.11.']]
PETAL=[['.33','322','12.'],['.3.','232','.1.'],['33.','223','.21'],['.32','121']]               # 해바라기 꽃잎
DOWN=[['.33','332','22.'],['33.','233','.22'],['.3.','333','232']]                        # 솜털
QUILL=[['....33','...332','..3321','.3321.','.321..','2.....'],['..33.','.332.','.3321','.321.','.32..','..2..'],['33....','233...','1233..','.1233.','..123.','.....2'],['.33..','.233.','1233.','.123.','..23.','..2..']]   # 날개 깃
CHIP=[['.332.','33221','32211','.2111','..11.']]                    # 돌조각
RUNE=[['..3..','.323.','32.23','.323.','..3..'],['3...3','.3.3.','..3..','.232.','..3..'],['33333','.3.3.','..2..','.3.3.','33333']]
BUBBLE=[['3'],['32','2.'],['.32.','3..2','2..1','.21.'],['3..2','....','2..1']]
MOON=['.32.','32..','32..','.32.']
DROP=[['3','2'],['.3.','322','.2.']]
SWORD=['.3.','.3.','.3.','.32','232','.1.']
def ground_ring(c,t,ink,rx,ry,a,gap=3,turn=1,dy=0,thick=1):
    """발밑을 도는 고리: 뒤쪽 반은 몸에 가리고 앞쪽 반은 몸 앞을 지난다"""
    n=int(rx*11);cy=c.y1-1+dy
    for i in range(n):
        q=2*np.pi*i/n;u=(i/n*gap-turn*t/N)%1;f=max(0.,1-u*1.35)
        if f>0:
            for w in range(thick):c.put(c.cx+np.cos(q)*rx,cy+np.sin(q)*ry+w,rgb(ink[3 if f>.8 else 2 if f>.4 else 1]),a*f,np.sin(q)>.12)
def comet(c,t,ink,rx,ry,cy,tilt,phase=0.,tail=1.9,a=1.,head=1):
    """꼬리를 끌고 도는 빛 하나(한 바퀴 = 아홉 장면)"""
    m=int(tail*rx*1.3)
    for j in range(m,-1,-1):
        u=j/m;q=2*np.pi*(t/N+phase)-u*tail;x=np.cos(q)*rx;y=np.sin(q)*ry;c.put(c.cx+x,cy+y+x*tilt,rgb(ink[3 if u<.12 else 2 if u<.5 else 1]),a*(1-u)**1.2,np.sin(q)>0)
    q=2*np.pi*(t/N+phase);x=np.cos(q)*rx;y=np.sin(q)*ry
    if head:c.star(c.cx+x,cy+y+x*tilt,head,ink,a,np.sin(q)>0)
def twinkle(c,k,t,spots,ink,a=1.):
    """자리에 박혀 깜빡이는 별. 자리는 몸 크기에 대한 비율"""
    w=(c.x1-c.x0)/2;h=(c.y1-c.y0)/2
    for i,(x,y,big) in enumerate(spots):
        u=(t/N+rnd(k,'tw',i))%1;f=max(0.,1-abs(u-.5)*2.6)
        if f>.12:c.star(c.cx+x*w,c.cy+y*h,(big if f>.62 else max(0,big-1)),ink,a*min(1,f*1.5))
def drift(c,k,t,n,ink,rows,side,fall,sway=3.,a=1.,front=.35,spin=2):
    """흔들리며 내려앉는 깃·잎"""
    for i in range(n):
        u=(t/N+i/n+rnd(k,i)*.1)%1;x=c.cx+(((i*.618+rnd(k,i,1)*.2)%1)*2-1)*side+np.sin(2*np.pi*(u*1+i*.37))*sway;y=c.y0-5+u*fall;f=min(1,u*6)*min(1,(1-u)*4)
        c.stamp(x,y,rows[int(u*spin*len(rows)+i)%len(rows)],ink,a*f,rnd(k,i,4)<front)
def slash(c,t,at,ink,cx,cy,r,a0,a1):
    """칼바람: 세 장면 만에 스쳐 지나가는 초승달"""
    u=(t-at)%N
    if u<4:
        s=[0,.12,.45,.8][u];e=[.45,1,1,1][u];f=[1,1,.75,.35][u];m=int(r*abs(a1-a0)*1.7)
        for j in range(m+1):
            v=j/m
            if s<=v<=e:
                w=np.sin(np.pi*v);q=a0+(a1-a0)*v
                for d in range(1+int(round(w*2.2))):c.put(cx+np.cos(q)*(r-d),cy+np.sin(q)*(r-d),rgb(ink[3 if d==0 else 2 if d==1 else 1]),f*(.5+.5*w),True)
def crescent(c,t,cx,cy,r,ink,a=.95):
    """펫 뒤에 뜬 큰 초승달. 밝은 결이 한 바퀴 돈다"""
    d1=np.hypot(c.X-cx,c.Y-cy);d2=np.hypot(c.X-(cx+r*.42),c.Y-(cy-r*.16));z=(d1<=r)&(d2>r*.86)&~c.m&(c.lv<2);q=(np.arctan2(c.Y-cy,c.X-cx)/(2*np.pi)-t/N)%1
    g=np.where(d1>r-1.2,1,np.where(q<.16,3,2))
    for lv in (1,2,3):
        w=z&(g==lv);c.c[w]=np.r_[rgb(ink[lv]),a if lv>1 else a*.75]
def nimbus(c,t,ink,cx,cy,r,a=1.):
    """등 뒤에 뜬 큰 고리. 구슬 여덟 개가 고리를 따라 돈다"""
    for d,lv,f in ((0,2,1.),(1,1,.75),(-3,1,.55)):
        n=int((r+d)*9)
        for i in range(n):
            q=2*np.pi*i/n;g=(i/n-t/N)%.5;x,y=cx+np.cos(q)*(r+d),cy+np.sin(q)*(r+d);xi,yi=int(round(x)),int(round(y))
            if 0<=xi<c.n and 0<=yi<c.n and c.lv[yi,xi]<2:c.put(x,y,rgb(ink[3 if d==0 and g<.09 else lv]),a*f)
    for i in range(8):
        q=2*np.pi*(i+t/N)/8;c.stamp(cx+np.cos(q)*(r+1),cy+np.sin(q)*(r+1),['.2.','232','.2.'] if i%2==0 or 1 else ['3'],ink,a)
# ── 펫마다의 기운 ──
def P(k,c,t):
    w=(c.x1-c.x0)/2;h=(c.y1-c.y0)/2;I=INK
    if k=='d_chick':drift(c,k,t,2,I['sun'],DOWN,w+3,h*2+6,2,.9,.2)
    elif k=='d_frog':
        for i in range(2):
            u=(t/N+i*.5)%1;x=c.cx+(-1 if i else 1)*(w*.7+u*5);y=c.y1-2-np.sin(np.pi*u)*(h*1.5+i*3);c.stamp(x,y,DROP[0],I['water'],1-u*.35)
    elif k=='d_mouse':twinkle(c,k,t,[(-1.3,-.9,1),(1.3,-.2,1),(-.2,-1.55,1)],I['cheese'],.95)
    elif k=='c_mushroom':rise(c,k,t,6,I['spore'],h*2+9,w+3,2,.15)
    elif k=='c_puffbird':drift(c,k,t,3,I['snow'],DOWN,w+4,h*2+8,3,.95,.25)
    elif k=='c_slime':
        for i in range(3):
            u=(t/N+i/3)%1;x=c.cx+[-.75,.15,.8][i]*w+np.sin(2*np.pi*(u+i*.3))*1.5;y=c.y0+2-u*min(h+13,c.y0-2);c.stamp(x,y,BUBBLE[0 if u<.2 else 1 if u<.42 else 2 if u<.86 else 3],I['water'],1 if u<.86 else .7)
    elif k=='b_hamster':c.flame(7,I['warm'],t,3.4,1.7,.5,(.2,.34,.5),0,5);drift(c,k,t,4,I['sun'],PETAL,w+5,h*2+9,3,1,.2);twinkle(c,k,t,[(-1.35,-1.1,1),(1.4,-.7,1)],I['warm'])
    elif k=='b_hedgehog':c.flame(8,I['moss'],t,3.2,1.6,.6,(.2,.32,.46),0,5);orbit(c,k,t,3,w+6,4.5,lambda x,y,fr,i,s:c.stamp(x,y-1.5*np.sin(x*.4),LEAF[(t//2+0)%4],I['leaf'],1,fr),c.cy+2,1,.12)
    elif k=='b_sparrow':
        for i in range(3):
            q=2*np.pi*(t/N+i/3.);arc(c,t,c.cx,c.cy+(-.55+i*.55)*h,w+4+i%2*2,q,q+1.9,I['wind'],.95,.34)
        drift(c,k,t,1,I['wind'],DOWN,w+4,h*2+8,3,.9)
    elif k=='a_fennec':
        c.flame(11,I['sand'],t,3.6,1.9,.5,(.32,.5,.8),.55,4);ground_ring(c,t,I['sand'],w+6,4.6,1,2,1,0,2);ground_ring(c,t,I['sand'],w+3,3.4,.85,2,1,-6);orbit(c,k,t,6,w+8,5.4,lambda x,y,fr,i,s:c.put(x,y-3,rgb(I['sand'][3]),1,fr),c.y1-4);rise(c,k,t,4,I['sand'],h*2+6,w+5,1,.2)
    elif k=='a_otter':
        c.flame(12,I['water'],t,3.2,1.5,.7,(.34,.5,.8),.6,4.5,1.8);ground_ring(c,t,I['water'],w+7,4.4,1,2,1,0,2);orbit(c,k,t,4,w+6,5,lambda x,y,fr,i,s:c.stamp(x,y,BUBBLE[2] if s>-.2 else BUBBLE[1],I['water'],1,fr),c.cy-1,1,-.18);rise(c,k,t,3,I['water'],h*2+8,w+3,1,.2)
    elif k=='a_owl':
        c.flame(13,I['night'],t,4.4,2.,.45,(.4,.6,.85),.55,5);twinkle(c,k,t,[(-1.5,-1.15,1),(1.55,-.75,1),(-1.45,.35,1),(.75,-1.75,1)],I['cheese']);orbit(c,k,t,1,w+7,5,lambda x,y,fr,i,s:c.stamp(x,y,MOON,I['cheese'],1,fr),c.cy-h*.5,1,-.2)
    elif k=='s_fairy':
        c.flame(21,I['jade'],t,4.2,2.1,.5,(.34,.55,.85),.6,4);comet(c,t,I['leaf'],w+7,5.5,c.cy+1,-.3,0,2.4);comet(c,t,I['sun'],w+7,5.5,c.cy+1,.3,.5,2.4);drift(c,k,t,2,I['leaf'],LEAF,w+6,h*2+9,3,.95,.3);rise(c,k,t,4,I['sun'],h*2+10,w+6,1,.2)
    elif k=='s_tome':
        c.flame(22,I['rune'],t,6.2,2.3,.5,(.42,.66,.92),.6,5);orbit(c,k,t,3,w+8,6,lambda x,y,fr,i,s:(c.stamp(x,y,RUNE[(t//3)%3],I['rune'],1,fr)),c.cy,1,.14);ground_ring(c,t,I['rune'],w+7,4.4,.95,3,-1,1);rise(c,k,t,4,I['rune'],h*2+12,w+4,2,.15)
    elif k=='s_wisp':
        c.flame(23,I['ember'],t,6.4,2.6,.4,(.42,.7,.95),.75,5);rise(c,k,t,8,I['ember'],h*2+14,w+5,2,.2);orbit(c,k,t,3,w+8,5,lambda x,y,fr,i,s:(c.put(x,y+1,rgb(I['ember'][2]),1,fr),c.put(x,y,rgb(I['ember'][3]),1,fr),c.put(x,y-1,rgb(I['ember'][1]),.9,fr),c.put(x-1,y+1,rgb(I['ember'][1]),.8,fr),c.put(x+1,y+1,rgb(I['ember'][1]),.8,fr)),c.cy+2,1,.1)
    elif k=='ss_golem':
        c.flame(31,I['jade'],t,6.4,1.9,.75,(.42,.68,.92),.8,5.5);ground_ring(c,t,I['jade'],w+9,5.4,1,3,1,1,2);orbit(c,k,t,5,w+10,7,lambda x,y,fr,i,s:(c.stamp(x,y+1.6*np.sin(2*np.pi*t/N+x*.2),CHIP[0],['','26342f','5f7a72','b4e4d0'],1,fr)),c.cy-2,1,-.16);rise(c,k,t,6,I['jade'],h*2+10,w+7,2,.2)
    elif k=='ss_knight':
        c.flame(32,I['ghost'],t,8.,2.3,.55,(.42,.7,.94),.8,5.5);slash(c,t,1,I['snow'],c.cx-2,c.cy,w+11,-2.5,.2);slash(c,t,5,I['ghost'],c.cx+2,c.cy,w+10,3.6,1.2);rise(c,k,t,6,I['ghost'],h*2+12,w+5,2,.2);ground_ring(c,t,I['ghost'],w+7,4.6,.9,2,1,1)
    elif k=='ss_storm':
        c.flame(33,I['storm'],t,6.6,1.8,.7,(.4,.64,.9),.8,6,2.2)
        for i in range(3):
            q=2*np.pi*(t/N+i/3.);arc(c,t,c.cx,c.cy+(-.7+i*.75)*h,w+7+i*2,q,q+2.5,I['storm'],1,.36,2)
            q+=np.pi;arc(c,t,c.cx,c.cy+(-.7+i*.75)*h,w+7+i*2,q,q+1.2,I['wind'],.85,.36)
        for at,x,y,x1,y1 in ((1,-w-9,-h-7,-w+1,h*.4),(6,w+8,-h-4,w-3,h+1)):
            u=(t-at)%N
            if u in (0,1,3):bolt(c,('b',at,u),c.cx+x,c.cy+y,c.cx+x1,c.cy+y1,I['sun'],1 if u<2 else .55)
    elif k=='sss_apostle':
        c.flame(41,I['cosmos'],t,11,2.2,.6,(.5,.74,.95),.8,6.5);twinkle(c,k,t,[(-1.7,-1.05,2),(1.75,-1.2,2),(-1.9,.1,1),(1.95,.25,1),(.2,-1.85,2),(-.95,-1.6,1),(1.2,-1.65,1),(-1.6,.85,1),(1.55,.9,1)],I['cheese'])
        n=int((w+13)*6)
        for i in range(n):
            q=2*np.pi*i/n;x=np.cos(q)*(w+13);y=np.sin(q)*7;g=(i/n-t/N)%(1/3);c.put(c.cx+x,c.cy+3+y-x*.2,rgb(I['cosmos'][3 if g<.05 else 2]),.95 if g<.12 else .45,np.sin(q)>0)
        orbit(c,k,t,3,w+13,7,lambda x,y,fr,i,s:c.star(x,y,2 if s>-.4 else 1,I['cheese'],1,fr),c.cy+3,1,-.2);rise(c,k,t,5,I['cosmos'],h*2+14,w+8,2,.15)
    elif k=='sss_demon':
        c.flame(42,I['fire'],t,13,2.4,.7,(.6,.86,1.),.95,6.5,1.6);ground_ring(c,t,I['fire'],w+10,5.6,1,3,-1,1,2);rise(c,k,t,12,I['ember'],h*2+18,w+10,2,.25)
    elif k=='sss_lunar':
        c.flame(43,I['moon'],t,6.,1.7,.8,(.42,.62,.9),.8,6,2.);crescent(c,t,c.cx-2,c.cy-h*.18,h+3.5,I['moon']);twinkle(c,k,t,[(1.75,-1.15,2),(-1.2,-1.5,1),(1.9,.1,1),(.7,-1.7,1),(-1.95,.75,1)],I['moon']);drift(c,k,t,4,I['moon'],DOWN,w+11,h*2+14,4,1,.3);ground_ring(c,t,I['moon'],w+9,5.,.95,2,1,1,2)
    elif k=='sss_seraph':
        c.flame(44,I['holy'],t,6.4,1.8,.7,(.44,.68,.92),.9,6.,1.4);nimbus(c,t,I['holy'],c.cx,c.cy-h*.28,h+4);ground_ring(c,t,I['holy'],w+8,5.4,1,3,1,1,2);drift(c,k,t,5,['','c8a05a','ffeec2','ffffff'],QUILL,w+10,h*2+17,4,1,.0,1);rise(c,k,t,7,I['holy'],h*2+16,w+7,2,.2)
PAD=dict(d=8,c=12,b=12,a=14,s=18,ss=20,sss=26)
KIN="d_chick d_frog d_mouse c_mushroom c_puffbird c_slime b_hamster b_hedgehog b_sparrow a_fennec a_otter a_owl s_fairy s_tome s_wisp ss_golem ss_knight ss_storm sss_apostle sss_demon sss_lunar sss_seraph".split()
def steady(cs):
    """몸짓이 커도 기운의 중심이 덜컹거리지 않게 이웃 장면과 고르게 한다"""
    for a in ('cx','cy','x0','x1','y0','y1'):
        v=np.array([getattr(c,a) for c in cs],float);v=(np.roll(v,1)+v*2+np.roll(v,-1))/4
        for c,q in zip(cs,v):setattr(c,a,float(q))
def make(k,kind):
    pad=PAD[k.split('_')[0]];cs=[Cel(b,pad) for b in frames(k,kind)];steady(cs)
    for t,c in enumerate(cs):P(k,c,t)
    a=np.concatenate([c.c for c in cs],1);o=np.zeros(a.shape,np.uint8);o[...,:3]=np.clip(a[...,:3],0,255).round();o[...,3]=np.clip(a[...,3]*255,0,255).round();o[o[...,3]<20]=0;return Image.fromarray(o)
if __name__=='__main__':
    for k in (sys.argv[1:] or KIN):
        for kind in ('idle','move','rv','dig','work'):make(k,kind).save(D/('%s_fx_%s.png'%(k,kind)))
