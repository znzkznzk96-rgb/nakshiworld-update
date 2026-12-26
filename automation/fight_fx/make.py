"""겨루기 물살 효과 그림(v2.35). 물방울 덩어리를 뭉쳐 도트로 끊는다. 칸 자리는 game/addons/reservoir/fish_motion.gd의 SHEETS와 맞물린다.
사용: python3 make.py <저장할 폴더> [이름들]"""
import sys,math,numpy as np
from PIL import Image
C=lambda s,a=255:np.array([int(s[i:i+2],16) for i in (0,2,4)]+[a],float)
WATER=[C('0d3a86',205),C('1f6fdc',235),C('45b4fb',250),C('9fecff'),C('ffffff')]      # 테두리, 그늘, 가운데, 밝은 곳, 가장 밝은 곳
GOLD=[C('8a3c0c',215),C('e8791a',240),C('ffb52c',252),C('ffe98a'),C('ffffff')]
SAND=[C('4a4a4a',200),C('8a8a8a',235),C('b8b8b8',250),C('dcdcdc'),C('ffffff')]
S=3      # 한 칸을 셋으로 쪼개 계산한다
def grid(w,h):
    y,x=np.mgrid[0:h*S,0:w*S];return (x+.5)/S,(y+.5)/S
def blob(F,X,Y,x,y,r,sx=1.,sy=1.,a=0.):
    """덩어리 하나. sx로 길쭉하게, a로 기울인다"""
    if r<=.2:return
    R=r*max(sx,sy)*1.6;h,w=F.shape
    x0,x1=max(0,int((x-R)*S)),min(w,int((x+R)*S)+2);y0,y1=max(0,int((y-R)*S)),min(h,int((y+R)*S)+2)
    if x0>=x1 or y0>=y1:return
    dx,dy=X[y0:y1,x0:x1]-x,Y[y0:y1,x0:x1]-y;ca,sa=math.cos(a),math.sin(a);u=(dx*ca+dy*sa)/(r*sx);v=(-dx*sa+dy*ca)/(r*sy)
    F[y0:y1,x0:x1]+=np.clip(1-(u*u+v*v)/2.56,0,1)**2*1.9
def tone(F,pal,cut=.55,light=(-.45,-.8),edge=1.,hot=2.2):
    """덩어리 → 도트. 두께로 밝기를, 기울기로 빛과 그늘을 정하고 테두리를 두른다"""
    h,w=F.shape[0]//S,F.shape[1]//S;gy,gx=np.gradient(F);l=np.hypot(gx,gy)+1e-6
    # 바깥으로 갈수록 F가 줄어드니 기울기의 반대가 바깥 방향이다
    lit=-(gx*light[0]+gy*light[1])/l*np.clip(l*3.2,0,1)
    k=np.zeros(F.shape,int);k[F>cut]=2;k[(F>cut)&(lit>.30)]=3;k[(F>cut)&(lit<-.34)]=1;k[F>hot]=4;k[(F>cut)&(lit>.72)&(F<cut*2.2)]=4
    k=k[S//2::S,S//2::S][:h,:w];m=k>0
    out=np.zeros((h,w,4));
    for i in range(1,5):out[k==i]=pal[i]
    if edge>0:      # 테두리 한 칸
        p=np.pad(m,1);near=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~m;q=pal[0].copy();q[3]*=edge;out[near]=q
    return out
def puffs(a,L,pal,edge=1.,lx=-.5,ly=-.75):
    """뭉게뭉게: 뒤의 덩이부터 공처럼 칠해 쌓는다. L=[(x,y,r,밝기)]"""
    h,w=a.shape[:2];m=np.zeros((h,w),bool);out=np.zeros((h,w,4))
    for x,y,r,b in L:
        if r<.7:
            if r>.3:px(out,x,y,pal[3])
            continue
        j0,j1,i0,i1=max(0,int(x-r-1)),min(w,int(x+r+2)),max(0,int(y-r-1)),min(h,int(y+r+2))
        if j0>=j1 or i0>=i1:continue
        yy,xx=np.mgrid[i0:i1,j0:j1];u,v=(xx+.5-x)/r,(yy+.5-y)/r;d=u*u+v*v;z=np.sqrt(np.clip(1-d,0,1));q=u*lx+v*ly+z*.42+b;k=np.where(q>.86,4,np.where(q>.42,3,np.where(q>-.12,2,1)));c=np.array(pal)[k];z_=d<1;out[i0:i1,j0:j1][z_]=c[z_]
    m=out[...,3]>0;p=np.pad(m,1);near=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~m;q=pal[0].copy();q[3]*=edge;out[near]=q;z=out[...,3]>0;a[z]=out[z];return a
def tidy(a):
    """외톨이 칸을 지운다"""
    m=a[...,3]>0;p=np.pad(m,1).astype(int);n=p[:-2,1:-1]+p[2:,1:-1]+p[1:-1,:-2]+p[1:-1,2:]+p[:-2,:-2]+p[2:,2:]+p[:-2,2:]+p[2:,:-2];a[m&(n<1)]=0;return a
def px(a,x,y,c,al=1.):
    i,j=int(math.floor(y)),int(math.floor(x))
    if 0<=i<a.shape[0] and 0<=j<a.shape[1]:
        c=np.array(c,float);c=c.copy();c[3]*=al
        if c[3]>=a[i,j,3]*.6:a[i,j]=c
def bubble(a,x,y,r,pal=WATER,al=1.):
    """물방울: 큰 것은 테만, 작은 것은 점으로"""
    if r<.8:px(a,x,y,pal[3],al);return
    if r<1.5:
        for u,v,k in ((0,0,4),(1,0,3),(0,1,3),(1,1,2)):px(a,x+u,y+v,pal[k],al)
        return
    n=int(r*7);
    for i in range(n):
        t=i/n*6.2832;c=pal[4] if -2.8<((t+3.1416)%6.2832-3.1416)<-1.2 else pal[3] if math.sin(t)<.3 else pal[2];px(a,x+math.cos(t)*r,y+math.sin(t)*r,c,al)
    px(a,x-r*.4,y-r*.4,pal[4],al)
def streak(a,x,y,ang,L,pal,w=1,al=1.):
    """끝이 가는 물줄기"""
    for i in range(int(L*1.5)):
        t=i/(L*1.5);c=pal[4] if t<.45 else pal[3] if t<.75 else pal[2];qx,qy=x+math.cos(ang)*L*t,y+math.sin(ang)*L*t;px(a,qx,qy,c,al)
        if w>1 and t<.55:px(a,qx+(abs(math.sin(ang))>.7),qy+(abs(math.sin(ang))<=.7),pal[3],al)
def save(F,name,out):
    a=np.concatenate(F,1);Image.fromarray(np.clip(a,0,255).astype(np.uint8),'RGBA').save('%s/%s.png'%(out,name));print(name,len(F),F[0].shape[1],F[0].shape[0])
def noise(R,n=64):return R.random((n,n))
# ── 꼬리로 물을 찬 자리. 물이 뒤로 터져 나가 버섯처럼 말린다. 꼬리 자리 (98, 36)
def launch(w=128,h=76,n=12,seed=3,pal=WATER):
    R=np.random.default_rng(seed);ox,oy=112.,38.;P=[]
    for i in range(96):
        c=i<46;P.append((R.normal(0,.13) if c else R.normal(0,.36),R.uniform(300,640) if c else R.uniform(120,420),R.uniform(3.6,7.4) if c else R.uniform(2.2,5.6),R.uniform(0,.055),R.uniform(.28,.46),R.uniform(-1,1),R.uniform(-.12,.12)))
    B=[(R.normal(0,.36),R.uniform(100,520),R.choice([.5,.5,1.,1.,1.8,2.6]),R.uniform(.02,.12),R.uniform(.35,.62)) for _ in range(48)];F=[]
    for f in range(n):
        t=.020+f*.046;L=[];a_=np.zeros((h,w,4))
        for a,v,r,d,life,c,b in P:
            s=t-d
            if s<=0 or s>life:continue
            u=s/life;k=(1-math.exp(-6.8*s))/6.8;g=v*k;x=ox-g*math.cos(a);y=oy+g*math.sin(a);sg=1. if (a if abs(a)>.03 else c)>0 else -1.;m=(g/78.)**1.8;y+=sg*m*11.*u;x+=m*9.*u*u;L.append((x,y,r*min(1,.35+s*13)*(1-u**2.6),b+.30*math.exp(-s*9)-.16*u))
        L.sort(key=lambda q:q[3]);puffs(a_,L,pal)
        if f<5:
            for i in range(9):
                an=math.pi+(i-4)*.105;st=20+f*20;streak(a_,ox+math.cos(an)*st,oy+math.sin(an)*st,an,[30,26,18,11,6][f]*(1 if i%2 else .66),pal,2 if f<2 else 1)
        if f<2:
            for i in range(-8,9):
                for j in range(-8,9):
                    if (abs(i)*abs(j)<[3,2][f] and abs(i)+abs(j)<[10,7][f]):px(a_,ox-3+i,oy+j,pal[4])
        for an,v,r,d,life in B:
            s=t-d
            if s<=0 or s>life:continue
            k=(1-math.exp(-5.*s))/5.;bubble(a_,ox-v*k*math.cos(an),oy+v*k*math.sin(an)-34*s*s,r*(1 if s<life*.8 else .6),pal,1 if s<life*.75 else .7)
        F.append(tidy(a_))
    return F
# ── 퍼지는 압력 고리. 가운데 (64, 42)
def shock(w=144,h=96,n=10,seed=5,pal=WATER):
    R=np.random.default_rng(seed);y,x=np.mgrid[0:h,0:w]+.5;cx,cy=72.,48.;A=np.arctan2((y-cy)*1.42,x-cx);D=np.hypot(x-cx,(y-cy)*1.42);ph=R.uniform(0,6.28,6);bay=((np.floor(x)+np.floor(y))%2)<1;F=[]
    wob=(np.sin(A*2+ph[0])+.7*np.sin(A*3+ph[1])+.6*np.sin(A*5+ph[2])+.5*np.sin(A*7+ph[3]))
    for f in range(n):
        a=np.zeros((h,w,4));u=f/(n-1);r=9+55*(1-(1-u)**2.6)+wob*(.6+2.*u);d=D-r;T=[9,10,9,7.5,6,4.6,3.4,2.4,1.6,1.][f]*(1+.30*np.sin(A*3+ph[4])+.18*np.sin(A*11+ph[5]))
        gap=(np.sin(A*8+ph[1]+f*.35)+.8*np.sin(A*5+ph[2]-f*.2))>(-9 if f<3 else -1.45+(f-3)*.30)
        lit=np.clip((-np.sin(A)*.8-np.cos(A)*.45)*.5+.5,0,1)      # 왼쪽 위가 밝다
        z=(d<=1.)&(d>-T);a[z&gap&(d<-T*.62)&bay]=pal[2]*np.array([1,1,1,.55 if f<6 else .4]);a[z&gap&(d>=-T*.62)&(d<-T*.30)]=pal[2];a[z&gap&(d>=-T*.30)]=pal[3]
        a[z&gap&(d>=-1.6*(1 if f<7 else .7)-lit*T*.16)&(lit>.22)]=pal[4];a[(d>1.)&(d<=2.)&gap&(f<8)]=pal[0]
        if f==0:a[D<13]=pal[2];a[D<10.5]=pal[3];a[D<8]=pal[4]
        if f==1:a[(D<11)&bay]=pal[3]
        if 0<f<7:
            for i in range(16):
                an=i/16*6.2832+.12+ph[0];q=(9+55*(1-(1-u)**2.6))+4+f*1.8;streak(a,cx+math.cos(an)*q,cy+math.sin(an)*q/1.42,math.atan2(math.sin(an)/1.42,math.cos(an)),[0,13,12,9,6,4,3][f]*(1. if i%2 else .5),pal,2 if f<4 and i%2 else 1)
        for i in range(16):
            an=ph[3]+i*.3927;q=(9+55*(1-(1-u)**2.6))*(.62+.5*((i*7)%5)/5)
            if f>3:bubble(a,cx+math.cos(an)*q,cy+math.sin(an)*q/1.42-(f-3)*1.4,[.5,1.,1.8,2.6][i%4]*(1 if f<8 else .6),pal,1-(f-4)*.1)
        F.append(a)
    return F
# ── 머리 앞에 서는 물마루. 오른쪽으로 달릴 때. 코끝 (20, 28)
def bow(w=36,h=56,n=4,pal=WATER):
    F=[]
    for f in range(n):
        a=np.zeros((h,w,4));p=f/n
        for k in range(3):
            u=(k+p)/3;x0=24-u*17;H=8+u*19
            for i in range(-int(H),int(H)+1):
                v=i/H;x=x0-(v*v)*(7+9*u);al=1-u**2.2;th=max(1,round(3.2*(1-abs(v))*(1-u*.7)))
                for j in range(th):px(a,x+j,28+i,pal[4] if j==th-1 and abs(v)<.75 else pal[3] if j>0 or th==1 else pal[2],al)
        F.append(a)
    return F
# ── 몸부림칠 때 둘레에 이는 거품. 가운데 (52, 38), 가운데는 비워 둔다
def churn(w=104,h=76,n=8,seed=8,pal=WATER):
    """몸부림에 휘저어진 물: 끝이 가는 물살 조각이 돌며 나타났다 사라지고 거품이 튄다"""
    R=np.random.default_rng(seed);y,x=np.mgrid[0:h,0:w]+.5;dx,dy=(x-52)/1.42,(y-38);D=np.hypot(dx,dy);A=np.arctan2(dy,dx)
    P=[(i/15*6.283+R.uniform(-.25,.25),R.uniform(19,31),R.uniform(4.2,8.2),R.uniform(.6,1.3),int(R.integers(0,n)),1 if i%3 else -1) for i in range(15)]
    B=[(R.uniform(0,6.28),R.uniform(.55,1.2),R.choice([.5,.5,1.,1.8,2.4]),int(R.integers(0,n))) for _ in range(44)];F=[]
    for f in range(n):
        a_=np.zeros((h,w,4))
        for a0,r,t,span,o,s in P:
            u=((f+o)%n)/n
            if u>.80:continue
            c=a0+s*u*2.3;rr=r*(.84+.34*u);v=(((A-c)*s+3.1416*3)%6.2832-3.1416)/span+.5      # 0 꼬리, 1 앞머리
            thick=t*np.clip(v,0,1)**.8*np.clip((1-v)*5,0,1)*math.sin(math.pi*min(1.,u*1.25+.12))**.6;e=(D-rr)/np.maximum(thick,.01);m=(v>0)&(v<1)&(thick>.35)&(np.abs(e)<.5)
            edge=(v>-.02)&(v<1.03)&(np.abs(D-rr)<thick*.5+1.)&(thick>.35);z=edge&~m&(a_[...,3]==0);a_[z]=pal[0]
            a_[m]=pal[2];a_[m&(e<-.22)]=pal[1];a_[m&(e>.10)]=pal[3];a_[m&(e>.26)&(v>.35)]=pal[4]
        for a,d,r,o in B:
            u=((f+o)%n)/n;R_=d*(.7+.7*u);bubble(a_,52+math.cos(a+u)*R_*41,38+math.sin(a+u)*R_*27-6*u,r*(1 if u<.7 else .6),pal,1 if u<.75 else .6)
        F.append(a_)
    return F
# ── 맴돌 때 도는 물살. 뒤쪽(0)과 앞쪽(1)을 따로 그린다. 가운데 (64, 30)
def vortex(front,w=128,h=60,n=8,pal=WATER):
    F=[]
    for f in range(n):
        a=np.zeros((h,w,4))
        for k in range(5):
            r=(26+k*8.4);sp=[1,1,1,1,1][k];arc=[2.1,1.7,2.3,1.5,1.9][k];st=k*1.9+f/n*6.2832/ (1 if k%2 else 1)
            for m in range(2):
                s0=st+m*3.1416
                for i in range(int(r*arc*1.3)):
                    v=i/(r*arc*1.3);an=s0-v*arc
                    if (math.sin(an)>0)!=front:continue
                    x,y=64+math.cos(an)*r,30+math.sin(an)*r*.40;al=(1-v)**.7
                    c=pal[4] if v<.22 else pal[3] if v<.5 else pal[2] if v<.8 else pal[1]
                    px(a,x,y,c,al)
                    if v<.42:px(a,x,y+1,pal[3] if v<.15 else pal[2],al)
        F.append(a)
    return F
# ── 바닥에서 피어오르는 모래. 바닥 가운데 (64, 58)
def sand(w=136,h=68,n=14,seed=11,pal=SAND):
    R=np.random.default_rng(seed);P=[]
    for i in range(120):
        q=R.choice([-1,1]);low=i%3!=0;P.append((q*(R.uniform(30,210) if low else R.uniform(0,70)),R.uniform(4,46) if low else R.uniform(50,150),R.uniform(2.6,7.6),R.uniform(0,.12),R.uniform(.50,.80),R.uniform(0,6.28),R.uniform(-.22,.18)))
    K=[(R.uniform(-120,120),R.uniform(60,210),R.uniform(0,.08)) for _ in range(52)];F=[]
    for f in range(n):
        t=.03+f*.056;L=[];a=np.zeros((h,w,4))
        for vx,vy,r,d,life,ph,b in P:
            s=t-d
            if s<=0 or s>life:continue
            u=s/life;k=(1-math.exp(-4.4*s))/4.4;x=68+vx*k+math.sin(ph+s*6)*1.6;y=62-vy*k*(1-.25*u)-abs(vx)*k*.10*math.sin(min(1,u*1.4)*3.14)+6*u*u;L.append((x,min(y,61),r*(.4+min(1,s*6)*.8)*(1-u**3.),b+.10-.2*u))
        L.sort(key=lambda q:-q[1]+q[2]*.2);L.reverse();L.sort(key=lambda q:q[1]);puffs(a,L,pal)
        for vx,vy,d in K:
            s=t-d
            if s>0:
                x,y=68+vx*s*(1-s*.4),61-vy*s*(1-s*.9)+115*s*s
                if y<62:px(a,x,y,pal[3] if vx>0 else pal[2])
        a[63:]=0;F.append(tidy(a))
    return F
# ── 기 모으기: 빛줄기가 몸으로 빨려 든다. 가운데 (64, 48)
def gather(w=128,h=96,n=8,seed=6,pal=GOLD):
    R=np.random.default_rng(seed);L=[(i*2.39996+R.uniform(-.2,.2),R.integers(0,n),R.uniform(.75,1.1),R.uniform(.6,1.)) for i in range(26)];F=[]
    for f in range(n):
        a=np.zeros((h,w,4))
        for an,o,d,ln in L:
            u=((f+o)%n)/n;r=62*d*(1-u*u)+10;l=(5+20*u)*ln
            for i in range(int(l*1.4)):
                v=i/(l*1.4);q=r+l*v;aa=an+.9*(1-u)+(q-r)*.012;x,y=64+math.cos(aa)*q,48+math.sin(aa)*q*.72;px(a,x,y,pal[4] if v<.3 else pal[3] if v<.6 else pal[2],min(1,u*3+.25)*(1-v*.5))
                if v<.4 and u>.3:px(a,x,y+1,pal[3],1-v)
        F.append(a)
    return F
# ── 물 위를 가르며 튀는 물. 꼬리 자리 (70, 44), 왼쪽 위로 솟는다
def spray(w=84,h=50,n=6,seed=12,pal=WATER):
    R=np.random.default_rng(seed);X,Y=grid(w,h);P=[(R.uniform(2.1,2.95),R.uniform(90,215),R.uniform(2.2,4.8),R.uniform(0,1)) for _ in range(46)];D=[(R.uniform(1.9,2.9),R.uniform(110,240),R.choice([.5,.5,1.]),R.uniform(0,1)) for _ in range(34)];F=[]
    for f in range(n):
        q=np.zeros((h*S,w*S))
        for a,v,r,o in P:
            u=(o+f/n)%1;s=u*.42;x=70+math.cos(a)*v*s;y=44-math.sin(a)*v*s+250*s*s
            if y<46:blob(q,X,Y,x,y,r*(1-u*.75)*min(1,.5+u*4),1.6,.8,math.atan2(-math.sin(a)*v+500*s,math.cos(a)*v))
        a_=tone(q,pal,.58,hot=2.3)
        for a,v,r,o in D:
            u=(o+f/n)%1;s=u*.46;y=44-math.sin(a)*v*s+250*s*s
            if y<45:bubble(a_,70+math.cos(a)*v*s,y,r,pal)
        a_[46:]=0;F.append(tidy(a_))
    return F
# ── 고개를 휘둘러 가른 물살. 오른쪽으로 휘두를 때. 가운데 (24, 28)
def swipe(w=48,h=56,n=6,pal=WATER):
    F=[]
    for f in range(n):
        a=np.zeros((h,w,4));u=(f+1)/n;r=22+4*u;a0,a1=-1.35+1.0*max(0,u-.35)*1.4,-1.35+2.7*min(1,u*1.7)
        k=60
        for i in range(k):
            v=i/k;an=a0+(a1-a0)*v;th=(9.*math.sin(math.pi*min(1,v*1.02))*(1-max(0,u-.4)*1.35))
            if th<=.3:continue
            for j in range(int(math.ceil(th))):
                rr=r-j*.9;px(a,8+math.cos(an)*rr,28+math.sin(an)*rr,pal[4] if j<th*.35 else pal[3] if j<th*.65 else pal[2] if j<th-.9 else pal[1],1)
        F.append(tidy(a))
    return F
# ── 뽀글 올라오는 거품. 아래 가운데 (22, 56)
def fizz(w=44,h=60,n=10,seed=14,pal=WATER):
    R=np.random.default_rng(seed);B=[(R.uniform(-9,9),R.uniform(30,95),R.choice([.5,1.,1.,1.8,2.6,3.4]),R.uniform(0,.22),R.uniform(.35,.7),R.uniform(0,6.28)) for _ in range(26)];F=[]
    for f in range(n):
        t=.03+f*.07;a=np.zeros((h,w,4))
        for x,v,r,d,life,ph in B:
            s=t-d
            if 0<s<life:bubble(a,22+x*(.4+s*1.6)+math.sin(ph+s*9)*1.6,54-v*s,r*(min(1,.5+s*4)),pal,1 if s<life*.8 else .6)
        F.append(a)
    return F
# ── 솟구치기 전에 부풀어 오르는 수면. 물선 가운데 (40, 22)
def dome(w=80,h=26,n=6,pal=WATER):
    F=[]
    for f in range(n):
        a=np.zeros((h,w,4));u=(f+1)/n;H=15*u**1.5;W_=16+15*u
        for x in range(w):
            v=(x-40)/W_
            if abs(v)>=1:continue
            y=22-H*(1-v*v)**1.5;
            for i in range(int(y),23):
                e=i-int(y);px(a,x,i,pal[4] if e==0 else pal[3] if e==1 or (abs(v+.35)<.10 and e<H*.7) else pal[2] if e<3+H*.35 else pal[1],1. if e<2 else .82)
        for s in (-1,1):
            for i in range(int(9*u)):px(a,40+s*(W_+2+i*1.5),21+(i%3==0),pal[3],.8)
        F.append(a)
    return F
# ── 손을 맞춘 순간의 번쩍임. 가운데 (40, 40)
def ray(a,cx,cy,ang,r0,r1,wide,pal):
    h,w=a.shape[:2];y,x=np.mgrid[0:h,0:w]+.5;dx,dy=x-cx,y-cy;u=(dx*math.cos(ang)+dy*math.sin(ang)-r0)/max(.1,r1-r0);v=np.abs(-dx*math.sin(ang)+dy*math.cos(ang));half=wide*(1-u)*np.clip(u*5,0,1);m=(u>0)&(u<1)
    for lim,c in ((half+1.,pal[1]),(half,pal[2]),(half*.72,pal[3]),(half*.44,pal[4])):a[m&(v<lim)&(half>.25)]=c
def hit(w=80,h=80,n=7,seed=21,pal=GOLD,k=1.,rays=8,chips=14):
    """k배 큰 번쩍임. 도트 크기는 그대로 두고 그림만 크게 그린다"""
    R=np.random.default_rng(seed);F=[];tilt=.32;cx,cy=w/2,h/2;y,x=np.mgrid[0:h,0:w]+.5;D=np.hypot(x-cx,y-cy);bits=[(R.uniform(0,6.283),R.uniform(.6,1.1),int(R.integers(0,2))) for _ in range(chips)]
    pick=lambda L,f:np.interp(f*6/(n-1),range(7),L)      # 일곱 장짜리 시간표를 장수에 맞춰 늘인다
    for f in range(n):
        a=np.zeros((h,w,4));t=f*6/(n-1);r0,r1,wd=pick([0,0,7,17,26,34,40],f)*k,pick([15,37,40,39,37,36,40],f)*k,pick([3.4,5.2,3.2,1.9,1.1,.3,0],f)*k**.8
        if t<4.6:
            for i in range(rays):ray(a,cx,cy,tilt+i*6.2832/rays,r0*(.8 if i%2 else 1),max(r0+2,r1*(1. if i%2==0 else .56)),wd*(1. if i%2==0 else .75),pal)
        if t<2.6:
            r=pick([6.5,9.,8.,7.,7,7,7],f)*k;a[D<r+1.2]=pal[2];a[D<r]=pal[3];a[D<r-1.6]=pal[4]
            if t>=1.6:q=r*min(.86,(t-1.1)*.62);a[D<q]=0;a[(D>=q)&(D<q+1)]=pal[2]
        if t>.6:
            for an,v,big in bits:
                q=(10+t*6.2)*v*k+4;X,Y=cx+math.cos(an)*q,cy+math.sin(an)*q+t*t*.12*k
                if t<5.2:
                    px(a,X,Y,pal[4] if t<4 else pal[3])
                    if big and t<4.6:
                        for u_,v_ in ((1,0),(-1,0),(0,1),(0,-1)):px(a,X+u_,Y+v_,pal[3] if t<3 else pal[2])
                elif big:px(a,X,Y,pal[2],.8)
        F.append(a)
    return F
ALL={'hit':hit,'erupt':lambda:hit(160,132,11,9,GOLD,1.75,14,40),'hit_blue':lambda:hit(seed=22,pal=WATER),'launch':launch,'launch_up':lambda:[np.rot90(a,-1).copy() for a in launch(seed=4)],'launch_down':lambda:[np.rot90(a,1).copy() for a in launch(seed=6)],'shock_gold':lambda:shock(pal=GOLD,seed=7),'shock':shock,'bow':bow,'churn':churn,'vortex_back':lambda:vortex(False),'vortex_front':lambda:vortex(True),'sand':sand,'gather':gather,'spray':spray,'swipe':swipe,'fizz':fizz,'dome':dome}
if __name__=='__main__':
    for k,f in ALL.items():
        if len(sys.argv)<3 or k in sys.argv[2:]:save(f(),k,sys.argv[1])
