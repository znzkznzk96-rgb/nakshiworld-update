"""탐험 전투 효과 그림(v2.37). 칸 자리는 game/addons/expedition/battle_stage.gd의 SHEETS와 맞물린다.
다섯 속성(물·전기·독·빛·어둠)은 한 장에 다섯 줄로 넣는다. 사용: python3 battle.py <저장할 폴더> [이름들]"""
import sys,os,math,numpy as np
from PIL import Image
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','fight_fx'))
from make import C,puffs,tidy,px,bubble,streak,ray,hit,gather,WATER
ELEC=[C('7a3c00',215),C('f08a12',240),C('ffc83c',252),C('fff08a'),C('ffffff')]
POIS=[C('1c4a16',215),C('3f9a2a',240),C('7ed957',252),C('ccff96'),C('ffffff')]
LITE=[C('8a6a2a',205),C('e0b860',235),C('fff2a8',250),C('fffbe0'),C('ffffff')]
DARK=[C('2a0f55',220),C('6a35b8',240),C('a070e0',252),C('dcb6ff'),C('ffffff')]
RED=[C('4a0616',225),C('b3122e',245),C('ff4a48',252),C('ffb0a0'),C('ffffff')]
FIRE=[C('5a1204',215),C('d8380c',240),C('ff8a1e',252),C('ffd860'),C('ffffff')]
ROCK=[C('1b1e2a'),C('4a5268'),C('77829a'),C('aeb9cc'),C('f2f7ff')]
MOON=[C('1d2a66',220),C('4c6ad8',240),C('9fc0ff',252),C('e4f0ff'),C('ffffff')]
DUST=[C('4a4038',150),C('8f8272',220),C('b9ab98',235),C('ddd2c0',245),C('fff8ea')]
FIVE=[WATER,ELEC,POIS,LITE,DARK]
def zero(w,h):return np.zeros((h,w,4))
def yx(w,h):
    y,x=np.mgrid[0:h,0:w]+.5;return y,x
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.
def bay(w,h):return np.tile(BAY,(h//4+1,w//4+1))[:h,:w]
def rim(a,pal,al=1.):
    m=a[...,3]>0;p=np.pad(m,1);near=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~m;q=pal[0].copy();q[3]*=al;a[near]=q;return a
def put(a,k,pal,al=None):
    for i in range(1,5):
        c=pal[i].copy()
        if al is not None:c[3]*=al
        a[k==i]=c
    return a
# ── 베기: 위에서 아래로 도는 초승달. 가운데 (34, 44)
def slash(pal,w=88,h=88,n=6,seed=3):
    R=np.random.default_rng(seed);y,x=yx(w,h);cx,cy=30.,44.;D=np.hypot(x-cx,(y-cy)*.96);A=np.arctan2(y-cy,x-cx);B=bay(w,h);F=[];bits=[(R.uniform(-1.2,1.3),R.uniform(.2,1.2)) for _ in range(22)]
    for f in range(n):
        a=zero(w,h);head=[-.55,.62,1.30,1.46,1.5,1.5][f];tail=[-1.62,-1.60,-1.28,-.62,.10,.74][f];T=[9,19,17,11,6.5,3.2][f];R0=[37,39,40,41,42,43][f]
        s=(A-tail)/(head-tail);th=T*np.clip(s,0,1)**.85*np.clip((1-s)*7,0,1)**.5;d=R0-D;m=(s>0)&(s<1)&(d>0)&(d<th)&(th>.6);q=d/np.maximum(th,.01)
        k=np.zeros((h,w),int);k[m]=2;k[m&(q<.62)]=3;k[m&(q<[.45,.40,.30,.24,.18,.1][f])]=4;k[m&(q>.80)]=1;k[m&(q>.72)&(B>.62-.1*f)]=0
        if f>2:k[m&(((A*9+f*1.7)%2.1)<.34*(f-2))]=0
        put(a,k,pal);a=rim(a,pal,.75)
        if f>0:
            for an,v in bits:
                if an>head+.05:continue
                q_=R0+2+v*(f*5.2);X,Y=cx+math.cos(an)*q_,cy+math.sin(an)*q_
                if f<5 or v>.7:px(a,X,Y,pal[4] if f<3 else pal[3]);
                if f<3 and v>.6:px(a,X-math.cos(an)*1.2,Y-math.sin(an)*1.2,pal[3])
        F.append(tidy(a))
    return F
# ── 찌르기: 오른쪽으로 꿰뚫는 빛줄기. 끝 (100, 20)
def thrust(pal,w=112,h=40,n=6,seed=5):
    R=np.random.default_rng(seed);y,x=yx(w,h);F=[];L=[(R.uniform(-13,13),R.uniform(0,40),R.uniform(16,44)) for _ in range(9)]
    for f in range(n):
        a=zero(w,h);x0=[30,4,14,40,66,84][f];x1=[78,104,106,107,108,108][f];W=[3.4,6.4,5.2,3.2,1.9,1.][f];u=(x-x0)/(x1-x0);half=W*np.clip(u,0,1)**.7*np.clip((1-u)*5.5,0,1)**.8;v=np.abs(y-20);m=(u>0)&(u<1)&(v<half);k=np.zeros((h,w),int);k[m]=2;k[m&(v<half*.72)]=3;k[m&(v<half*.44)]=4;k[m&(v>half*.86)]=1;put(a,k,pal);a=rim(a,pal,.7)
        if f in (1,2,3):
            for i in range(8):ray(a,101,20,i*.7854+.2*f,0,[0,17,13,7][f]*(1 if i%2 else .62),[0,2.8,2.,1.2][f],pal)
        for dy,sx,l in L:
            q=sx+f*17
            if 0<f<5:streak(a,q,20+dy*(1+.08*f),0,l*(1-f*.14),pal,1,1-.16*f)
        F.append(tidy(a))
    return F
# ── 발톱 자국 세 줄. 오른쪽 위에서 왼쪽 아래로. 가운데 (48, 48)
def claw(pal,w=96,h=96,n=7,seed=7):
    y,x=yx(w,h);F=[];R=np.random.default_rng(seed);bits=[(R.uniform(.1,.95),R.uniform(-1,1),int(R.integers(0,3))) for _ in range(30)]
    ux,uy=-.66,.75;nx,ny=-uy,ux
    for f in range(n):
        a=zero(w,h);k=np.zeros((h,w),int)
        for j in range(3):
            o=(j-1)*19.;cx=48+nx*o+8;cy=48+ny*o-6;L=[74,88,74][j]
            s=((x-cx)*ux+(y-cy)*uy)/L+.5;v=(x-cx)*nx+(y-cy)*ny+(s-.5)**2*34-4
            lead=[.62,1.05,1.05,1.05,1.05,1.05,1.05][f]-(j*.16 if f==0 else 0);back=[0,0,.05,.24,.48,.70,.86][f]
            T=[6.5,8.2,6.6,4.6,3.2,2.,1.2][f];th=T*np.clip(np.sin(np.pi*np.clip(s/lead,0,1)),0,1)**.75*(s>back)*np.clip((s-back)*9,0,1)
            m=(s>0)&(s<lead)&(np.abs(v)<th)&(th>.5);k[m&(k==0)]=1;k[m&(np.abs(v)<th*.80)]=2;k[m&(np.abs(v)<th*.56)]=3;k[m&(np.abs(v)<th*[.34,.42,.30,.2,.1,0,0][f])]=4
        put(a,k,pal);a=rim(a,pal,.85)
        if f>0:
            for s,v,j in bits:
                o=(j-1)*19.;L=80;q=(s-.5)*L;t=f*3.2*v;X=48+nx*o+8+ux*q+nx*t;Y=48+ny*o-6+uy*q+ny*t+f*f*.35
                if f<6:px(a,X,Y,pal[3] if f<4 else pal[2])
        F.append(tidy(a))
    return F
# ── 벼락. 바닥에 닿는 곳 (32, 196)
def bolt(pal,w=64,h=208,n=6,seed=13):
    F=[];B=bay(w,h);y,x=yx(w,h)
    def path(R,x0,y0,x1,y1,jit):
        P=[(x0,y0)];k=max(3,int(abs(y1-y0)/13))
        for i in range(1,k):P.append((x0+(x1-x0)*i/k+R.uniform(-jit,jit),y0+(y1-y0)*(i+R.uniform(-.3,.3))/k))
        return P+[(x1,y1)]
    def draw(k,P,t0,wd):
        for (ax,ay),(bx,by) in zip(P,P[1:]):
            L=math.hypot(bx-ax,by-ay)+1e-6;q=np.clip(((x-ax)*(bx-ax)+(y-ay)*(by-ay))/L/L,0,1);d=np.hypot(x-ax-(bx-ax)*q,y-ay-(by-ay)*q)
            for lim,c in ((wd+2.4,1),(wd+1.1,2),(wd+.2,3),(wd-.8,4)):k[(d<lim)&(k<c)]=c
    for f in range(n):
        R=np.random.default_rng(seed+[0,0,1,2,2,3][f]);a=zero(w,h);k=np.zeros((h,w),int)
        P=path(R,32+R.uniform(-9,9),-4,32,[120,196,196,196,196,196][f],7);wd=[1.2,3.1,2.6,1.9,1.1,.5][f];draw(k,P,0,wd)
        for i in range([1,4,4,3,2,1][f]):
            j=int(R.integers(2,max(3,len(P)-3)));sx,sy=P[j];s=1 if i%2 else -1;draw(k,path(R,sx,sy,sx+s*R.uniform(14,27),sy+R.uniform(22,46),4),0,wd*.36)
        if f>=4:k[(B<(.45 if f==4 else .72))&(k<4)]=0
        k[(k==1)&(B>.55)]=0;put(a,k,pal)
        if f in (1,2,3):
            for i in range(10):ray(a,32,196,i*.62832+.3*f,0,[0,30,24,14][f]*(1 if i%2 else .6),[0,3.4,2.4,1.4][f],pal)
        F.append(tidy(a))
    return F
# ── 날아가는 기운 덩이. 가운데 (14, 14)
def orb(pal,w=28,h=28,n=4):
    y,x=yx(w,h);D=np.hypot(x-14,y-14);A=np.arctan2(y-14,x-14);F=[]
    for f in range(n):
        a=zero(w,h);p=f/n*6.2832;r=6.6+.6*math.sin(p);k=np.zeros((h,w),int);sp=r+4.4*np.clip(np.cos(A*4+p*1.)**7,0,1);k[D<sp]=2;k[D<r]=2;k[D<r-1]=3;k[np.hypot(x-12.6,y-12.4)<3.3]=4;k[(D<r)&(D>r-1.4)&(x+y>31)]=1;F.append(rim(put(a,k,pal),pal,.8))
    return F
# ── 던지는 약병(8방향)
def flask(pal,w=18,h=18,n=8):
    b=zero(18,18);y,x=yx(18,18);D=np.hypot(x-9,y-11);b[D<5.6]=C('16202c');b[D<4.6]=C('dff2ff',235);b[(D<4.6)&(y>10)]=pal[2];b[(D<4.6)&(y>10)&(y<11)]=pal[4];b[(D<4.6)&(y>13.4)]=pal[1];b[4:7,7:11]=C('16202c');b[4:7,8:10]=C('dff2ff');b[2:4,7:11]=C('8a5a30');b[2,7:11]=C('c08a50');b[9,6]=pal[4];b[8,7]=pal[4]
    im=Image.fromarray(b.astype(np.uint8),'RGBA').resize((108,108),Image.NEAREST);F=[]
    for i in range(n):
        q=np.array(im.rotate(-45*i,Image.NEAREST,center=(54,57)))[3::6,3::6].astype(float);F.append(q)
    return F
# ── 병이 깨지며 번지는 구름. 가운데 아래 (56, 58)
def cloud(pal,w=112,h=76,n=11,seed=17):
    R=np.random.default_rng(seed);P=[(R.uniform(-3.1,-.05),R.uniform(60,330),R.uniform(3.4,8.4),R.uniform(0,.07),R.uniform(.45,.75),R.uniform(-.2,.2)) for _ in range(54)];D=[(R.uniform(-2.9,-.25),R.uniform(120,360),R.choice([.5,1.,1.8]),R.uniform(.3,.6)) for _ in range(26)];F=[]
    for f in range(n):
        t=.02+f*.062;a=zero(w,h);L=[]
        for an,v,r,d,life,b in P:
            s=t-d
            if s<=0 or s>life:continue
            u=s/life;k=(1-math.exp(-7*s))/7;L.append((56+math.cos(an)*v*k*1.1,56+math.sin(an)*v*k*.72-12*u*u,r*(.5+min(1,s*8)*.65)*(1-u**2.6),b-.35*u))
        L.sort(key=lambda q:q[1]);puffs(a,L,pal,.8)
        if f==0:
            for i in range(10):ray(a,56,54,i*.62832,0,24*(1 if i%2 else .6),3.4,pal)
        for an,v,r,life in D:
            if t<life:bubble(a,56+math.cos(an)*v*t*.7,54+math.sin(an)*v*t*.7+190*t*t,r,pal)
        F.append(tidy(a))
    return F
# ── 몸을 감싸는 보호막. 0~2 펼침, 3~6 되풀이, 7 깨짐. 가운데 (40, 44)
def dome(pal,w=80,h=88,n=8,seed=19):
    y,x=yx(w,h);B=bay(w,h);F=[];R=np.random.default_rng(seed);bits=[(R.uniform(0,6.28),R.uniform(.6,1.2)) for _ in range(26)]
    for f in range(n):
        a=zero(w,h);g=[.62,1.07,1.02,1.,1.,1.,1.,1.1][f];rx,ry=33*g,38*g;D=np.hypot((x-40)/rx,(y-44)/ry);A=np.arctan2((y-44)/ry,(x-40)/rx);k=np.zeros((h,w),int);p=(f-3)/4*6.2832 if 3<=f<7 else f
        e=(1-D)*min(rx,ry)
        if f<7:
            a[(e>0)&(e<13)&(B<.42-.028*e)]=pal[2]*np.array([1,1,1,.55]);k[(e>0)&(e<2.2)]=2;k[(e>0)&(e<1.2)]=3
            for c,wd in ((-2.35,.62),(.75,.42)):k[(e>0)&(e<2.9)&(np.abs((A-c+3.1416)%6.2832-3.1416)<wd)]=4
            sh=((x*.72+y*.69)-(18+((f-3)%4)*24 if f>=3 else 30+f*20));k[(e>1)&(e<30)&(np.abs(sh)<1.6)&(B<.6)]=3
            put(a,k,pal);rr=(e<0)&(e>-1.2);a[rr]=pal[0]
        else:
            for an,v in bits:
                X,Y=40+math.cos(an)*rx*v,44+math.sin(an)*ry*v
                for i in range(3):px(a,X+i*math.cos(an+1.2),Y+i*math.sin(an+1.2),pal[4-i])
        F.append(a)
    return F
# ── 회복: 바닥의 빛 고리와 떠오르는 십자. 바닥 가운데 (32, 74)
def heal(pal,w=64,h=84,n=11,seed=23):
    R=np.random.default_rng(seed);y,x=yx(w,h);B=bay(w,h);P=[(R.uniform(-22,22),R.uniform(0,.45),R.uniform(52,88),int(R.integers(0,3))) for _ in range(15)];F=[]
    for f in range(n):
        a=zero(w,h);t=f/(n-1);u=min(1,t*1.8);r=8+22*(1-(1-u)**2);D=np.hypot(x-32,(y-74)*2.7);z=np.abs(D-r)<(2.6*(1-t)+.8)
        if t<.8:a[z]=pal[3];a[z&(y>74)]=pal[4]
        col=(np.abs(x-32)<r*.86)&(y<74)&(y>74-60*math.sin(math.pi*min(1,t*1.1)))&(B<(.22*(1-t))*(1-(74-y)/66));a[col]=pal[2]*np.array([1,1,1,.7])
        for dx,d,v,big in P:
            s=t*.75-d*.6
            if s<=0 or s>.42:continue
            X,Y=int(32+dx),int(70-v*s*1.7);q=[2,1,3][big] if s<.32 else 1;c=pal[4] if s<.25 else pal[3]
            for i in range(-q,q+1):
                for v_ in ((i,0),(0,i)):px(a,X+v_[0],Y+v_[1],c)
            if q>1:
                for v_ in ((1,1),(-1,1),(1,-1),(-1,-1)):px(a,X+v_[0],Y+v_[1],pal[2],.8)
        F.append(a)
    return F
# ── 몸 뒤에서 타오르는 기운(되풀이). 바닥 가운데 (40, 84)
def aura(pal,w=80,h=88,n=8,seed=29):
    R=np.random.default_rng(seed);y,x=yx(w,h);B=bay(w,h);W=[(R.uniform(.10,.34),R.uniform(.06,.20),int(R.integers(1,4)),R.uniform(0,6.28),R.uniform(.5,1.)) for _ in range(9)];F=[]
    for f in range(n):
        t=f/n*6.2832;N=sum(c*np.sin(kx*x*(1 if i%2 else -1)+ky*y+m*t+p) for i,(kx,ky,m,p,c) in enumerate(W))/3.2;u=(x-40)/34.;H=78*np.clip(1-np.abs(u)**2.1,0,1)**.75;v=(84-y)/np.maximum(H,1)
        base=np.clip(1-((y-58)/27.)**2,0,1)**.5;ok=(np.abs(u)<np.where(y>58,base,1.))&(y<85);I=1-v*1.05+N*.42*(v+.25)-np.clip((y-66)/18.,0,1)*.34;k=np.zeros((h,w),int);k[ok&(I>.16)]=1;k[ok&(I>.34)]=2;k[ok&(I>.60)]=3;k[ok&(I>1.02)]=4;k[(k==1)&(B>.6)]=0;k[(k>0)&(y>70)&(B<(y-70)/19.)]=0;F.append(tidy(put(zero(w,h),k,pal)))
    return F
# ── 오른쪽으로 덮치는 큰 물결. 바닥 y=104
def wave(pal,w=168,h=112,n=11,seed=31):
    R=np.random.default_rng(seed);y,x=yx(w,h);B=bay(w,h);F=[];foam=[(R.uniform(-1,.35),R.uniform(-.5,.5),R.uniform(3,7.5),R.uniform(-.15,.2)) for _ in range(34)];dr=[(R.uniform(-.9,.9),R.uniform(20,90),R.choice([.5,1.,1.8,2.4])) for _ in range(34)]
    for f in range(n):
        a=zero(w,h);u=f/(n-1);xc=26+118*u;H=[26,52,74,86,90,88,80,66,46,26,12][f];sl,sr=46.,13.
        g=np.where(x<xc,np.exp(-((x-xc)/sl)**2),np.exp(-((x-xc)/sr)**2));top=104-H*g;d=y-top;m=(d>0)&(y<104)&(g>.05);k=np.zeros((h,w),int);k[m]=2;q=((x-xc)*.55+(y-top)*1.15+np.sin(y*.16+x*.05)*5)%17;k[m&(q<4.2)]=1;k[m&(q>11)&(q<13)]=3;k[m&(d<5)]=3;k[m&(d<2.2)]=4;k[m&(y>97)&(B<.5)]=4;put(a,k,pal);a=rim(a,pal,.9)
        L=[]
        for p,q_,r,b in foam:
            X=xc+p*30+4;gg=math.exp(-((X-xc)/(sl if X<xc else sr))**2);L.append((X,104-H*gg+q_*7+1,r*min(1,H/60),b+.25))
        for i in range(9):L.append((xc+8+math.sin(i*.7+f)*4+i*1.2,104-H*.96+i*H*.05,6.4*min(1,H/60)*(1-i*.07),.3))      # 말려 떨어지는 앞머리
        L=[q for q in L if q[2]>.8];L.sort(key=lambda q:q[1]);puffs(a,L,pal,.9)
        for p,v,r in dr:bubble(a,xc+10+p*26+u*6,104-H*.9-v*.35*math.sin(math.pi*u)+abs(p)*8,r,pal)
        a[105:]=0;F.append(tidy(a))
    return F
# ── 땅에서 솟는 바위 벽. 바닥 (36, 82)
def wall(pal,w=72,h=86,n=8,seed=37):
    y,x=yx(w,h);R=np.random.default_rng(seed);S=[(11,15,40,-.16,.5),(24,20,60,-.05,.42),(41,24,75,.03,.55),(58,17,50,.15,.45),(34,15,30,-.02,.5),(50,12,24,.05,.5)];F=[];chips=[(R.uniform(-30,30),R.uniform(30,120),R.uniform(1,2.6)) for _ in range(24)]
    for f in range(n):
        a=zero(w,h);g=[.30,.78,1.06,1.,1.,1.,1.,.9][f]
        for cx,wd,H,tl,ap in S:
            H=H*g;v=(82-y)/H;c=cx+tl*(82-y);L=c-wd*.5*np.where(v<.62,1-.10*v,(1-v)/.38*.94);r=c+wd*.5*np.where(v<.40+ap*.5,1-.16*v,np.clip((1-v)/(.60-ap*.5),0,1)*.92);m=(v>0)&(v<1)&(x>L)&(x<r);rd=c+(ap-.5)*wd*.9+np.where(v>.55,(v-.55)*wd*.35,0)      # 능선: 왼쪽 면은 밝고 오른쪽 면은 어둡다
            a[m]=pal[2];a[m&(x<rd)]=pal[3];a[m&(x>rd+(r-rd)*.55)]=pal[1];a[m&(np.abs(x-rd)<.7)]=pal[4];a[m&(x<rd)&(np.abs(((x-c)*.9+(82-y))%23-4)<.8)&(v<.8)]=pal[2];a[m&(x>rd)&(np.abs(((x-c)*-.8+(82-y))%17-6)<.8)]=pal[1];e=(v>0)&(v<1+1.5/H)&(x>L-1.4)&(x<r+1.4)&~m;a[e]=pal[0]
        if f>=3:
            z=np.abs((x*.7+y*.7)-(14+(f-3)*30))<1.6;a[z&(a[...,3]>0)&(a[...,2]>110)]=pal[4]
        if f==7:a[(bay(w,h)<.55)]=0
        if f<3 or f==7:
            for vx,v,r in chips:
                t=.05+(f if f<3 else 1)*.07;X,Y=36+vx+vx*t*2,82-v*t+260*t*t
                if Y<83:bubble(a,X,Y,r*.5,pal) if r<1.6 else [px(a,X+i,Y+j,pal[3-j]) for i in range(2) for j in range(2)]
        F.append(a)
    return F
# ── 둘레를 도는 잎(되풀이). 가운데 (44, 44)
def leaf(pal,w=88,h=88,n=8,seed=41):
    R=np.random.default_rng(seed);L=[(i/11*6.2832,R.uniform(.82,1.06),R.uniform(-9,9)) for i in range(11)];F=[]
    for f in range(n):
        a=zero(w,h)
        for an,d,dy in L:
            t=an+f/n*6.2832/11*2;X,Y=44+math.cos(t)*36*d,44+dy+math.sin(t)*27*d;dx,dy2=-math.sin(t),math.cos(t)*.75;l=math.hypot(dx,dy2);dx/=l;dy2/=l
            for i in range(1,9):px(a,X-dx*(4+i*1.4),Y-dy2*(4+i*1.4),pal[2],.6-.06*i)
            for i in np.arange(-4,4.6,.5):
                wd=2.4*(1-(i/4.6)**2)
                for j in np.arange(-wd,wd+.1,.5):px(a,X+dx*i-dy2*j,Y+dy2*i+dx*j,pal[4] if abs(j)<.4 and i<2 else pal[3] if j<0 else pal[2])
        F.append(rim(a,pal,.7))
    return F
# ── 초승달 방패(오른쪽을 막는다). 0~2 펼침, 3~6 되풀이, 7 깨짐. 가운데 (24, 44)
def moon(pal,w=64,h=88,n=8,seed=43):
    y,x=yx(w,h);F=[];R=np.random.default_rng(seed);B=bay(w,h);st=[(R.uniform(-1.1,1.1),R.uniform(28,38)) for _ in range(9)]
    for f in range(n):
        a=zero(w,h);g=[.55,1.08,1.03,1,1,1,1,1.06][f];D=np.hypot(x-14,(y-44)*.98);E=np.hypot(x-2,(y-44)*.98);m=(D<39*g)&(E>41*g);d=39*g-D;k=np.zeros((h,w),int);k[m]=2;k[m&(d<6)]=3;k[m&(d<2.6)]=4;k[m&(E-41*g<1.6)]=1;k[m&(np.abs((y-44)-(-34+((f-3)%4)*22))<3)&(B<.7)]=4
        if f==7:k[B<.6]=0
        put(a,k,pal);a=rim(a,pal,.8)
        for i,(an,r) in enumerate(st):
            if (i+f)%3==0:
                X,Y=14+math.cos(an)*r*1.15,44+math.sin(an)*r*1.15
                for u_,v_ in ((0,0),(1,0),(-1,0),(0,1),(0,-1)):px(a,X+u_,Y+v_,pal[4] if u_==v_==0 else pal[3])
        F.append(a)
    return F
# ── 적의 발밑에 새기는 봉인. 가운데 (48, 24) 납작한 원
def seal(pal,w=96,h=50,n=8):
    F=[]
    def ln(a,p,q,c):
        k=int(max(abs(p[0]-q[0]),abs(p[1]-q[1]))*1.3)+1
        for i in range(k+1):px(a,p[0]+(q[0]-p[0])*i/k,p[1]+(q[1]-p[1])*i/k,c)
    for f in range(n):
        a=zero(w,h);g=min(1,(f+1)/3);t=f*.26
        for r,c in ((44,pal[2]),(41,pal[3]),(27,pal[2])):
            for i in range(int(r*7*g)):
                an=i/(r*7)*6.2832+t;px(a,48+math.cos(an)*r,25+math.sin(an)*r*.5,c)
        V=[(48+math.cos(t*1.+i*6.2832/6)*41,25+math.sin(t+i*6.2832/6)*41*.5) for i in range(6)]
        if f>0:
            for i in range(6):ln(a,V[i],V[(i+2)%6],pal[3] if f<6 else pal[2])
        for i in range(6):
            an=t+i*6.2832/6+.52;X,Y=48+math.cos(an)*34,25+math.sin(an)*17;[px(a,X+u,Y+v,pal[4]) for u,v in ((0,0),(1,0),(0,1),(-1,0),(0,-1))]
        F.append(a)
    return F
# ── 발밑 먼지. 바닥 (24, 26)
def dust(pal,w=48,h=30,n=8,seed=47):
    R=np.random.default_rng(seed);P=[(R.choice([-1,1])*R.uniform(20,110),R.uniform(4,40),R.uniform(1.8,4.6),R.uniform(0,.06),R.uniform(.28,.5)) for _ in range(18)];F=[]
    for f in range(n):
        t=.03+f*.055;a=zero(w,h);L=[]
        for vx,vy,r,d,life in P:
            s=t-d
            if 0<s<life:u=s/life;k=(1-math.exp(-6*s))/6;L.append((24+vx*k,25-vy*k*1.4,r*(.6+min(1,s*9)*.6)*(1-u**2.4),.1-.2*u))
        L.sort(key=lambda q:q[1]);puffs(a,L,pal,.7);a[27:]=0;F.append(tidy(a))
    return F
# ── 포효: 왼쪽으로 퍼지는 소리 물결. 입 (92, 40)
def roar(pal,w=100,h=80,n=7):
    y,x=yx(w,h);D=np.hypot(x-92,(y-40)*1.1);A=np.arctan2(y-40,92-x);F=[]
    for f in range(n):
        a=zero(w,h)
        for j in range(3):
            r=14+(f-j*1.3)*15
            if r<10 or r>94:continue
            z=(np.abs(D-r)<2.2*(1-r/110)+.7)&(np.abs(A)<.95-.12*np.sin(D*.5+A*9));a[z]=pal[3] if r<50 else pal[2];z2=(np.abs(D-r+1)<.7)&(np.abs(A)<.7);a[z2]=pal[4]
        F.append(a)
    return F
# ── 십자로 가르는 두 줄. 가운데 (48, 48)
def cross(pal,w=96,h=96,n=7):
    y,x=yx(w,h);F=[]
    for f in range(n):
        a=zero(w,h);k=np.zeros((h,w),int)
        for j,(ux,uy) in enumerate(((.74,.67),(-.74,.67))):
            g=f-j*.9
            if g<0:continue
            lead=min(1.,.55+g*.6);back=max(0,(g-2.2)*.24);s=((x-48)*ux+(y-48)*uy)/112+.5;v=np.abs(-(x-48)*uy+(y-48)*ux);T=np.interp(g,[0,1,2,3,4,5,6],[5,8,6,4,2.6,1.6,.8]);th=T*np.clip(np.sin(np.pi*np.clip(s/lead,0,1)),0,1)**.6*(s>back);m=(s>0)&(s<lead)&(v<th)&(th>.5)
            for lim,c in ((1.,1),(.78,2),(.55,3),(.32,4)):k[m&(v<th*lim)&(k<c)]=c
        F.append(tidy(rim(put(a,k,pal),pal,.85)))
    return F
def five(fn):return [fn(p) for p in FIVE]
ALL={'slash':lambda:five(slash),'thrust':lambda:five(thrust),'burst':lambda:[hit(72,72,7,21+i,p,.86) for i,p in enumerate(FIVE+[RED])],'claw':lambda:[claw(RED),claw(DARK)],'bolt':lambda:[bolt(ELEC),bolt(DARK)],'orb':lambda:five(orb),
 'flask':lambda:[flask(p) for p in (WATER,DARK,POIS)],'cloud':lambda:[cloud(p,seed=17+i) for i,p in enumerate((WATER,DARK,POIS))],'dome':lambda:[dome(p) for p in (WATER,LITE,FIRE,POIS)],'heal':lambda:[heal(POIS),heal(WATER)],'aura':lambda:[aura(p) for p in (WATER,ELEC,POIS,LITE,DARK,RED,FIRE)],
 'wave':lambda:[wave(WATER)],'wall':lambda:[wall(ROCK)],'leaf':lambda:[leaf(POIS)],'moon':lambda:[moon(MOON)],'seal':lambda:[seal(DARK),seal(RED)],'dust':lambda:[dust(DUST)],'roar':lambda:[roar(RED)],'cross':lambda:[cross(DARK),cross(LITE)],'charge':lambda:[gather(pal=p,seed=6+i) for i,p in enumerate(FIVE+[RED])]}
def save(rows,name,out):
    a=np.concatenate([np.concatenate(F,1) for F in rows],0);Image.fromarray(np.clip(a,0,255).astype(np.uint8),'RGBA').save('%s/%s.png'%(out,name));print(name,'칸',rows[0][0].shape[1],rows[0][0].shape[0],'장',len(rows[0]),'줄',len(rows))
if __name__=='__main__':
    for k,f in ALL.items():
        if len(sys.argv)<3 or k in sys.argv[2:]:save(f(),k,sys.argv[1])
