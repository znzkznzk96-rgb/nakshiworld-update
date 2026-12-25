# 낚시터마다 움직이는 연출 그림(댐 물, 비, 무지개, 물방울, 풍등, 돌고래, 불꽃, 번개...). 칸 크기는 게임 spot_show.gd의 FRAMES와 맞물린다
import sys
from creatures import *
from scene import B4,render,Scene,finish
def rgba(a,k=0):
    """빛처럼 비치는 그림: 0~1 색과 투명도를 도트 무늬로 끊어 담는다. k=투명도 단계"""
    a=np.clip(a,0,1).copy();h,w=a.shape[:2]
    if k:a[...,3]=np.clip(np.round(a[...,3]*k+(np.tile(B4,(h//4+1,w//4+1))[:h,:w])*.9)/k,0,1)
    a[a[...,3]<=0]=0;return (a*255+.5).astype(np.uint8)
def wet(f,W_,H_,n,key,out,k=26,glow=.42):
    """물처럼 스스로 밝은 것: 그늘이 검게 지지 않게 칠한다"""
    F=[]
    for i in range(n):g=G(W_,H_);f(g,i);g.Q[:]=0;g.O[:]=1;g.E+=g.A*glow*(g.Z>-9e5)[...,None];F.append(g)
    return sheet(F,key,out,Env((.2,-.8,.6),(.30,.30,.28),(.62,.66,.72),(.40,.44,.50),'000000',rim_a=0.),k=k)
def strip(F,key,out):png(np.concatenate(F,1),'%s/fx_%s.png'%(out,key))
# ── 저수지
def spill(g,i,n=8):
    """수문에서 쏟아지는 물. 가운데 x=24u, 물선 y=48u"""
    x,w,P,ph=24.,7.,30.,i/n;r=g.box(x-w-1,2,x+w+1,52);yy=(r.Y-ph*P)%P;f=lambda sx,sy,sd:fbm(r.X,yy,sx,sy,sd,3)*(1-yy/P)+fbm(r.X,yy-P,sx,sy,sd,3)*(yy/P)
    st,k=f(1.6,15,3),f(2.4,8,6);u=(r.X-x)/w;A=mixc('4a9adc','dcf4ff',np.clip((st-.28)*2.3,0,1));A=np.where((k>.60)[...,None],C('ffffff'),A);lip=sm(9,3,r.Y);A=A*(1-lip[...,None]*.35)+C('ffffff')*lip[...,None]*.35
    g.put(r.sub(np.abs(u)<1.02-.16*f(2.,6,9)),A,(u*.75,-.25-lip*.7,.8),20+np.sqrt(np.clip(1-u*u,0,1))*4,1-.25*(st<.34))
    q=g.box(x-23,45,x+23,62);e=((q.X-x)/21)**2+((q.Y-50.5)/6.5)**2;nz=fbm(q.X,q.Y,5.5,1.7,40+i,3);g.put(q.sub((nz>.40+e*.34)&(e<1)),mixc('bfe6fa','ffffff',np.clip((nz-.5)*4,0,1)),(0,-.8,.6),26,1)
    R=np.random.default_rng(5);B=[]
    for j in range(13):
        a,p,s_=R.uniform(-13,13),R.uniform(0,6.28),R.uniform(2.2,4.6);b=math.sin(ph*6.283+p);B.append((x+a,47.5-abs(math.cos(a*.12))*(2.6+2.2*b)*(1-abs(a)/20),s_*(.72+.28*b),30.+j*.1))
    crown(g,B,11,30,('9fd2f0','e0f6ff','ffffff'),(1.6,1.4),.9,0.,0.,.5)
    for j in range(22):   # 튀는 물방울
        t=(ph+R.random())%1;a=R.uniform(-1,1);px,py=x+a*(5+15*t),47-R.uniform(9,20)*4*t*(1-t);b=g.box(px-1.2,py-1.2,px+1.2,py+1.2);g.put(b,'f4fcff',(0,-.4,.8),40,1)
def rain(n=96,k=56):
    """이어 붙여도 이음매가 없는 빗줄기"""
    a=np.zeros((n,n,4),np.float32);a[...,:3]=C('e4f4ff');R=np.random.default_rng(2)
    for _ in range(k):
        x,y,L,p=R.uniform(0,n),R.uniform(0,n),R.integers(8,16),R.uniform(.40,.95)
        for q in range(L):i,j=int(y+q)%n,int(x-q*.24)%n;a[i,j,3]=max(a[i,j,3],p*(.25+.75*q/L))
    return rgba(a,6)
def rain_near(n=96,k=15):
    """낚시꾼 앞을 스치는 빗줄기. 게임 화면은 반투명이 어둡게 비쳐서 꽉 찬 색으로만 찍는다"""
    a=np.zeros((n,n,4),np.float32);R=np.random.default_rng(4)
    for i_ in range(k):
        x,y,L=(i_*37+R.uniform(0,9))%n,R.uniform(0,n),R.integers(9,15)
        for q in range(L):
            i,j=int(y+q)%n,int(x-q*.24)%n
            if q>3 or q%2:a[i,j]=(*C('cfe6fa' if q<L-3 else 'f4fbff'),1)
    return rgba(a)
def drop_ring(n=6):
    """빗방울이 물에 떨어져 퍼지는 고리. 가운데 (7, 6)"""
    F=[]
    for i in range(n):
        a=np.zeros((10,15,4),np.float32);a[...,:3]=C('f2fbff');y,x=np.mgrid[0:10,0:15];rx=[0,1.6,3.2,4.7,5.8,6.8][i];d=np.hypot((x-7)/max(rx,.1),(y-6)/max(rx*.38,.1))
        if i==0:a[3:7,7,3]=(.5,.8,1,1);a[6,6:9,3]=.9
        else:
            a[...,3]=(np.abs(d-1)<.62/max(rx*.42,.6))*[0,.95,.85,.66,.46,.26][i]
            if i==1:a[2,7,3]=.9;a[4,5,3]=a[4,9,3]=.8
            if i==2:a[1,7,3]=.5;a[4,4,3]=a[4,10,3]=.5
        F.append(rgba(a))
    return F
def rainbow(R_=157,b=2.7):
    """산 뒤로 걸리는 무지개. 가운데 (R+4, R+4), 도트"""
    w=R_*2+9;h=R_+5;y,x=np.mgrid[0:h,0:w].astype(np.float32);d=np.hypot(x-R_-4,y-R_-4);bay=np.tile(B4,(h//4+1,w//4+1))[:h,:w]/1.-.0;t=(R_-d)/b+(bay-bay.mean())*.9;K=np.stack([C(c) for c in ('ff5a52','ff9a48','ffe45c','86ec7c','5cc4ff','8a94ff')]);i=np.clip(np.floor(t),0,5).astype(int);a=np.zeros((h,w,4),np.float32);a[...,:3]=K[i];e=np.clip(t+.6,0,1)*np.clip(6.6-t,0,1);a[...,3]=e*.62*np.array([.72,.95,1.,1.,.95,.62])[i];inn=np.clip((R_-d-6*b)/40,0,1);g_=(d<R_-6*b)*(1-inn)*.10;a[...,:3]=np.where((g_>0)[...,None]&(a[...,3:]<=0),C('ffffff'),a[...,:3]);a[...,3]=np.maximum(a[...,3],g_);return rgba(a,10)
def reservoir(out):
    wet(spill,48,63,8,'spill',out);strip([rain()],'rain',out);strip([rain_near()],'rain_near',out);strip(drop_ring(),'ring',out);strip([rainbow()],'rainbow',out)
# ── 계곡
def drop(g,i):
    """하늘로 떠오르는 물방울(머리가 위, 꼬리가 아래). 네 가지 크기"""
    q=(1.7,2.7,4.1,5.7)[i];x,y=9.,2.+q;r=g.box(0,0,18,27);v=(r.Y-y)/q;w=np.where(v<0,np.sqrt(np.clip(1-v*v,0,1)),np.clip(1-(np.clip(v,0,2.5)/2.5)**1.5,0,1));u=(r.X-x)/q;m=(np.abs(u)<w)&(v>-1)&(v<2.5);e=np.abs(u)/np.maximum(w,.05)
    A=mixc('b4ecff','2f86d4',np.clip(e*1.05+(v>.2)*.12-.22,0,1));A=np.where((np.hypot(u+.34,v+.30)<.36)[...,None],C('ffffff'),A);A=np.where(((e>.45)&(u>0)&(v>.1)&(v<1.3))[...,None],C('d4f6ff'),A);g.put(r.sub(m),A,(u*.5,v*.3-.2,.8),5,1)
def leaf(g,i):
    """바람에 뒤집히며 나는 잎. 도는 모습 여섯 × 색 셋"""
    a=(i%6)*1.047+.4;q=(1.,.72,.34,.24,.52,.86)[i%6];c0,c1=(('4c7c2c','a6d048'),('7c9c30','dcea78'),('b46a2c','f4c45a'))[i//6];ca,sa=math.cos(a),math.sin(a);r=g.box(0,0,15,15);x,y=r.X-7.5,r.Y-7.5;u=(x*ca+y*sa)/5.4;v=(-x*sa+y*ca)/(3.*q);w=np.clip(1-np.abs(u)**1.5,0,1)**.8;m=(np.abs(u)<1)&(np.abs(v)<w);A=mixc(c0,c1,np.clip(.62-v*.45+(q<.4)*-.25,0,1));A=np.where((np.abs(v)<.16)[...,None],C(c0)*1.05,A);st=(u>.85)&(u<1.32)&(np.abs(-x*sa+y*ca)<.7);g.put(r.sub(m|st),A,(0,-.3,.9),3,1)
def lantern_sky(g,i,k=1.):
    """풍등. 아래쪽 불꽃이 종이를 안에서 밝힌다"""
    x,y=13.5*k,3.*k;H,W_=24.*k,9.6*k;f=(1.,.90,1.05,.95)[i];r=g.box(0,0,27*k,36*k);v=(r.Y-y)/H;w=W_*np.where(v<.22,np.sqrt(np.clip(1-((.22-v)/.22)**2,0,1))*.94+.02,1.-.30*sm(.22,1.,v));u=(r.X-x)/np.maximum(w,.1);m=(v>0)&(v<1)&(np.abs(u)<1);gl=np.exp(-((v-.92)/.55)**2)*(1-.45*u*u)*f;A=mixc('c8502c','ffb04a',np.clip(gl*1.25,0,1));A=A*(1-np.clip(gl*1.7-.95,0,1)[...,None])+C('fff4b8')*np.clip(gl*1.7-.95,0,1)[...,None];rib=np.abs(((np.arcsin(np.clip(u,-1,1))*1.45)%1)-.5)<.07;A=np.where((rib&(k>.8))[...,None],A*.80,A);g.put(r.sub(m),A,(u*.8,v-.6,.7),5,1,emis=A*.55*f)
    b=g.box(x-W_*.70,y+H-.4,x+W_*.70,y+H+1.7*k+.4);g.put(b,'5a2c1c',(0,.2,1),6,1);b=g.box(x-1.8*k,y+H*.84,x+1.8*k,y+H+.2);g.put(b,'fffbe4',(0,0,1),7,1,emis=C('fff0a0')*.8)
def valley(out):
    wet(leaf,15,15,18,'leaf',out,k=20,glow=.25);wet(drop,18,27,4,'drop',out,k=14,glow=.30);wet(lantern_sky,27,36,4,'lantern',out,k=22,glow=.35);wet(lambda g,i:lantern_sky(g,i,.56),15,21,4,'lantern_far',out,k=12,glow=.35)
# ── 타일 바다
def dolphin(g,P,R0,fin):
    """큰돌고래: 짧은 주둥이, 뒤로 휜 등지느러미, 짙은 등과 흰 배, 눈에서 가슴지느러미로 이어지는 띠"""
    d,m,b=C('3c4c68'),C('8298b4'),C('f2f6fa');dark=lambda u,v,r:d*(.92+.2*fbm(r.X,r.Y,5,4,9,2))[...,None];S_=R0/10.
    limb(g,P,.30,[(-2*S_,4*S_),(3*S_,11*S_),(9*S_,17*S_),(12*S_,16*S_),(8*S_,8*S_),(5*S_,3*S_)],(-.2,.3,.9),-4,lambda u,v,r:dark(u,v,r)*.8)
    for sg,q in ((-1,1.),(1,.62)):limb(g,P,.965,[(-3*S_,0),(4*S_,4*S_),(9*S_,11*S_*q),(13*S_,16*S_*q),(12.5*S_,9*S_*q),(9*S_,1*S_)],(0,-.4*(1 if sg<0 else .2),.8),2 if sg<0 else -2,dark,sg)
    o,T,B=frame(P,.02);F=lambda a,c:tuple(o-T*a*S_+B*c*S_);r=g.poly([tuple(q) for q in spline([F(-6,-3.4),F(0,-2.4),F(6,-.6),F(10.5,.6),F(11,2.8),F(5,4.4),F(-4,6.2),F(-9,4)],5,True)]);lo=(r.X-o[0])*B[0]+(r.Y-o[1])*B[1];g.put(r,np.where((lo>2.1*S_)[...,None],b*.95,d*1.12),(0,-.2,.9),3,1,line=1.)
    PR=[(0,.30),(.02,.52),(.06,.74),(.13,.88),(.24,.98),(.38,1.),(.52,.88),(.66,.64),(.80,.38),(.92,.21),(1.,.15)];r,t,q,n,ra=flesh(g,P,[(a,c*R0) for a,c in PR],0);nz=(fbm(r.X,r.Y,7,5,11,3)-.5)*.35;A=mixc(d,m,np.clip((q+nz+.45)*1.5,0,1));A=np.where(((q>.36+nz)&(t<.80))[...,None],b,A);st=(np.abs(q-.10-.9*(t-.12))<.10)&(t>.11)&(t<.29);A=np.where(st[...,None],d*.95,A);g.put(r,A,n,np.sqrt(np.clip(1-q*q,0,1))*ra*.5,1-.2*sm(.4,1.,q),0,line=1.)
    limb(g,P,.47,[(-6*S_,8*S_),(-1*S_,13*S_),(5*S_,18.5*S_),(9*S_,20*S_),(8*S_,15*S_),(8.5*S_,8*S_)],(.1,-.4,.8),1,dark,-1);limb(g,P,.27,[(-3*S_,3*S_),(1*S_,10*S_),(8*S_,17*S_),(11.5*S_,16.5*S_),(8*S_,9*S_),(5*S_,3*S_)],(.2,.1,.9),9,dark)
    o,T,B=frame(P,.095);c=o+B*R0*.10;b_=g.box(c[0]-2,c[1]-2,c[0]+2,c[1]+2);g.put(b_.sub(np.hypot(b_.X-c[0],b_.Y-c[1])<1.05),'0e1018',(0,0,1),14,1)
def burst(key,cols,out,seed,n=14,w=132,h=144,m=130):
    """불꽃: 고르게 흩어졌다가 버들처럼 처진다"""
    R=np.random.default_rng(seed);an=R.uniform(0,6.283,m);sp=np.sqrt(R.uniform(.05,1,m))*R.uniform(.82,1.08,m);vx,vy=np.cos(an)*sp*13.4,np.sin(an)*sp*13.4-1.4;tw=R.uniform(0,1,m);x=np.full(m,w/2.);y=np.full(m,60.);H=[];K=[C(c) for c in cols];F=[]
    for f in range(n):
        for _ in range(4):x=x+vx*.25;y=y+vy*.25;vx=vx*.945;vy=vy*.945+.115;H.append((x.copy(),y.copy()))
        a=np.zeros((h,w,4),np.float32);L=min(len(H),5+f*2);q=f/(n-1)
        for k in range(L):
            X,Y=H[-1-k];p=(1-k/L)**1.0*np.clip(1.35-q*1.15,0,1)
            for i in range(m):
                if q>.45 and tw[i]<(q-.45)*1.5:continue
                i_,j_=int(Y[i]),int(X[i])
                for u,v in (((0,0),(0,1),(1,0),(1,1)) if k<2 and f<8 and tw[i]>.35 else ((0,0),)):   # 갓 터진 불꽃은 머리가 굵다
                    if 0<=i_+u<h and 0<=j_+v<w and p>a[i_+u,j_+v,3]:a[i_+u,j_+v,:3]=K[0] if k<1+(f<5) else K[1] if k<L*.55 else K[2];a[i_+u,j_+v,3]=p
        yy,xx=np.mgrid[0:h,0:w];d=np.hypot(xx-w/2,yy-60);g_=np.exp(-(d/(16+f*3.2))**2)*max(0,.55-f*.09);z=a[...,3]<g_;a[z,:3]=K[1];a[z,3]=g_[z]
        if f<2:z=d<(7-f*3);a[z]=(*C('ffffff'),1)
        F.append(rgba(a,8))
    strip(F,key,out)
def caustic(n=8,w=64):
    """물결을 지나온 빛 그물. 이어 붙여도 이음매가 없다"""
    R=np.random.default_rng(8);p=R.uniform(0,w,(26,2));ph=R.uniform(0,6.283,(26,2));y,x=np.mgrid[0:w,0:w]+.5;F=[]
    for f in range(n):
        q=p+np.sin(ph+f/n*6.283)*3.6;d=np.stack([np.hypot((x-a+w/2)%w-w/2,((y-b+w/2)%w-w/2)*1.5) for a,b in q]);d.sort(0);v=np.exp(-((d[1]-d[0])/1.7)**1.3)*np.clip(1.25-d[0]/17,0,1);a=np.ones((w,w,4),np.float32);a[...,3]=np.clip(v*1.15-.08,0,1);F.append(rgba(a,5))
    return F
def lit_mask(out):
    """물빛이 일렁일 자리: 물에 닿은 벽·계단·기둥(위쪽)과 물속 기둥(기둥처럼 아래로 갈수록 사라진다). 왼쪽 위 = (0, 120u)"""
    import tile_sea as o
    s=Scene(o.HZ,o.WL,o.W,o.H);o.build(s,None);a=np.zeros((o.H*S,o.W*S),np.float32);n=s.g.Z.shape[0];y=s.g.Y;post=np.exp(-((s.g.X-34)/16)**4)+np.exp(-((s.g.X-216)/16)**4);k=o.WL*S;a[:n]=(s.g.Z>900)*np.where(y>o.DECK+4,.42+.38*sm(o.DECK+4,o.WL,y),.40*post*sm(170,420,y));a[k:]=np.maximum(s.u.Z>-9e5,s.K)[k:]*(np.exp(-(s.u.Y-o.WL)/170.)*.95)[k:];png(np.clip(down(a)[120*S//DOT:960*S//DOT,:312*S//DOT]*255+.5,0,255).astype(np.uint8),out+'/2_lit.png')
def tile(out):
    lit_mask(out)
    F=[];U=[(i+.5)/8 for i in range(8)]
    for u in U:g=G(75,75);dolphin(g,spine(38,38,50,1.02-2.04*u,-.66),7.2,0);F.append(g)
    sheet(F,'dolphin',out,k=30);strip(caustic(),'caustic',out)
    for i,c in enumerate((('fffbe0','ffd45a','f08a30'),('fff4ee','ff9484','e0506a'),('f4fff8','86f2c8','34aeb0'))):burst('burst_%d'%i,c,out,20+i)
# ── 균열 해역
def shard(g,i,col=0):
    """돌며 떠오르는 수정 조각"""
    c0,c1,c2=(('1a5ab0','58c8f8','e8ffff'),('8a2a9c','f08ae8','fff0ff'))[col];a=i/6*3.1416;x,y=6.,7.5;h,w=6.4,3.1;s_=math.sin(a);L=[(x,y-h),(x+w,y-1.2),(x+w,y+1.2),(x,y+h),(x-w,y+1.2),(x-w,y-1.2)];g.put(g.poly(L),c1,(-.3,-.3,.9),1,1);e=x+w*math.cos(a);g.put(g.poly([(x,y-h),(e,y-1.2),(e,y+1.2),(x,y+h),(x-w,y+1.2),(x-w,y-1.2)]),c2 if s_>.5 else c1,(-.4,-.3,.8),2,1);g.put(g.poly([(e,y-1.2),(e,y+1.2),(x,y+h),(x+w,y+1.2),(x+w,y-1.2)]),c0,(.6,.3,.6),3,1)
def bolt(out,w=90,h=128):
    """균열에서 떠 있는 바위로 치는 번개. 뿌리 (45, 4), 끝은 바위 뒤에 숨는다. 모양 셋 × (번쩍, 가늘게, 남은 빛)"""
    F=[]
    for s_,end in ((3,(54,67)),(5,(82,97)),(9,(33,123))):
        R=np.random.default_rng(s_)
        def path(a,b,j):
            p=[np.array(a,float),np.array(b,float)]
            while j>.7:
                q=[p[0]]
                for u,v in zip(p[:-1],p[1:]):t=v-u;nr=np.array([-t[1],t[0]])/(np.hypot(*t)+1e-6);q+=[(u+v)/2+nr*R.uniform(-j,j),v]
                p=q;j*=.52
            return p
        M=path((45,4),end,9.);T=[(M,1.)]
        for q in (.28,.46,.64):o=M[int(len(M)*q)];sg=R.choice([-1,1]);T.append((path(o,o+np.array([sg*R.uniform(9,15),R.uniform(12,20)]),4.),.62))
        core=np.zeros((h,w),np.float32)
        for p,k in T:
            for n_,(u,v) in enumerate(zip(p[:-1],p[1:])):
                f=k*(1 if k==1. else 1-n_/len(p))
                for q in np.linspace(0,1,8):
                    i,j=int(u[1]*(1-q)+v[1]*q),int(u[0]*(1-q)+v[0]*q)
                    if 0<=i<h and 0<=j<w:core[i,j]=max(core[i,j],f)
        for st in range(3):
            a=np.zeros((h,w,4),np.float32);g1=cv2.GaussianBlur(core,(0,0),1.1);g2=cv2.GaussianBlur(core,(0,0),3.6)
            if st==0:a[...,:3]=C('9a7cff');a[...,3]=np.clip(g2*3.4,0,.55);z=g1>.10;a[z,:3]=C('7ad8ff');a[z,3]=np.clip(g1[z]*3.6,.5,1);z=core>.3;a[z]=(*C('ffffff'),1)
            elif st==1:a[...,:3]=C('8a70f0');a[...,3]=np.clip(g2*1.8,0,.30);z=core>.55;a[z]=(*C('c8f0ff'),.95);z=(core>0)&(core<=.55);a[z]=(*C('80b8ff'),.6)
            else:z=(core>.55);a[z]=(*C('a090ff'),.5);a[...,3]*=(np.tile(B4,(h//4+1,w//4+1))[:h,:w]>-.1)
            F.append(rgba(a,8))
    strip(F,'bolt',out)
def motes(w=9):
    """빛 알갱이: 작은 것부터 큰 것까지 넷 × 색 셋(하늘, 분홍, 금)"""
    F=[];y,x=np.mgrid[0:w,0:w]-w//2;d=np.hypot(x,y);man=np.abs(x)+np.abs(y)
    for c0,c1 in (('e8ffff','18b4f4'),('fff0fa','f0509c'),('fffbe0','ffb020')):
        for k in range(4):
            a=np.zeros((w,w,4),np.float32);a[...,:3]=C(c1);a[...,3]=np.clip((1-d/(1.2+k*1.25))*.9,0,1)*(k>0);arm=((x==0)|(y==0))&(man<=(0,1,2,4)[k]);a[arm,:3]=C(c1)*.4+C(c0)*.6;a[arm,3]=1-.16*man[arm];a[d<(.5,.5,1.1,1.5)[k]]=(*C(c0),1);F.append(rgba(a,7))
    return F
def rift(out):wet(lambda g,i:shard(g,i%6,i//6),12,15,12,'shard',out,k=16,glow=.55);strip(motes(),'mote',out);bolt(out)
# ── 심해 사무실: 물에 떠다니는 것들을 배경에서 떼어 낸 한 겹(시간대마다). 칸 자리는 spot_show.gd의 AFLOAT와 맞물린다
def office(out):
    import office as o
    for t in range(4):
        s,f=Scene(o.HZ,o.WL,o.W,o.H),Scene(o.HZ,o.WL,o.W,o.H);o.room(s.g,t);o.cubicles(s.g,t);o.afloat(s.g);o.front(s.g,t);o.under(s,t);o.room(f.g,t,False);Z=s.g.Z.copy();o.afloat(s.g,True);m=np.zeros((o.H*S,o.W*S),np.float32);m[:Z.shape[0]]=(s.g.Z!=Z)[:o.H*S];sky,full,cov=render(s,f,o.TIMES[t]);png(finish(full,m[:full.shape[0]],48)[732*S//DOT:852*S//DOT,276*S//DOT:579*S//DOT],'%s/4_float_%d.png'%(out,t))
    minnow(out)
MINNOW=('....oooo......','..oohhhhoo....','.ohhmmmmmho.t.','oemmmmmmmmmtt.','olllllmmmmmtt.','.oolllllloo.t.','....oooo......'),('....oooo......','..oohhdhoo....','.ohhmddmhho..t','oemmmddmmmo.tt','ommmmddmmmmttt','olmmmddmmmmttt','.ollmddmmlo.tt','..olldlllo...t','...oooooo.....')
def minnow(out,w=14,h=10):
    """창밖을 지나는 작은 물고기: 은빛, 금빛, 줄무늬 산호빛 × 꼬리짓 넷. 머리는 왼쪽"""
    F=[]
    for shape,ink in ((0,('2c6a90','7cc8e8','c8f4ff','f0ffff','2c6a90')),(0,('9a5a14','f4b838','ffe27a','fff6c8','9a5a14')),(1,('8a2c34','f4704c','ffa468','ffe0b4','fff4e4'))):
        rows=MINNOW[shape];col=dict(zip('omhld',ink));col['t']=ink[1];col['e']='182030'
        for cut in (0,1,2,1):
            a=np.zeros((h,w,4),np.uint8);y0=(h-len(rows))//2
            for y,r in enumerate(rows):
                for x,c in enumerate(r):
                    if c!='.' and x<w-cut:a[y0+y,x]=(*(C(col[c])*255+.5).astype(int),255)
            F.append(a)
    strip(F,'minnow',out)
# ── 우주 바다
def meteor(out,w=114,h=63):
    """별똥별. 머리 (9, 54), 꼬리는 오른쪽 위로 가늘어진다. 큰 것 둘, 작은 것 둘(하늘색, 금색)"""
    F=[];y,x=np.mgrid[0:h,0:w].astype(np.float32);d=np.array([.894,-.447])
    for L,W_,q in ((106.,3.7,4.2),(62.,2.1,2.5)):
        for c0,c1,c2 in (('ffffff','9cecff','2f7cff'),('ffffff','ffe08a','ff7a3c')):
            u=(x-9)*d[0]+(y-54)*d[1];v=-(x-9)*d[1]+(y-54)*d[0];t=np.clip(u/L,0,1);w_=np.where(u>=0,W_*(1-t)**1.1+.25,0);a=np.zeros((h,w,4),np.float32);m=(u>=0)&(np.abs(v)<w_)&(u<L);k=t[...,None];e=(np.abs(v)/np.maximum(w_,.1))[...,None];K=np.where(k<.22,C(c0)*(1-k/.22)+C(c1)*k/.22,C(c1)*(1-(k-.22)/.78)+C(c2)*(k-.22)/.78);a[...,:3]=K*(1-e*.45)+C(c2)*e*.45;a[...,3]=m*(1-t)**.8;r=np.hypot(x-9,y-54);a[r<q]=(*C(c0),1);gl=(r<q*2.1)&~m&(r>=q);a[gl,:3]=C(c1);a[gl,3]=(.7*(1-r/(q*2.1)))[gl];F.append(rgba(a,9))
    strip(F,'meteor',out)
def space(out):meteor(out)
def main(out,only=()):
    for f in (reservoir,valley,tile,rift,office,space):
        if not only or f.__name__ in only:f(out)
if __name__=='__main__':main(sys.argv[1],sys.argv[2:])
