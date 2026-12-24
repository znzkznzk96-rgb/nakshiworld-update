# 낚시터에 가끔 나타나는 고래와 괴물. 칸 크기는 게임 코드의 FRAMES, stamp()와 맞물린다(한 칸 = 4u... 연출 칸 1 = 2u)
import sys
from crag import *
from common import png
DAYL=Env((.34,-.80,.50),(.98,.95,.88),(.52,.64,.96),(.70,.78,.92),'000000',rim='fff4d8',rim_a=.40)
def spine(cx,cy,L,th,bend,n=40,wave=None):
    """머리에서 꼬리로 가는 등줄기. th=머리 쪽 방향(위가 +), bend=휘는 정도"""
    s=np.linspace(.5,-.5,n);a=th+bend*s*2
    if wave:amp,ph,k=wave;a=a+amp*np.sin(ph+(.5-s)*k)*(.12+(.5-s))**1.15
    dx,dy=-np.cos(a),np.sin(a);x=np.r_[0,np.cumsum((dx[1:]+dx[:-1])/2)]*L/(n-1);y=np.r_[0,np.cumsum((dy[1:]+dy[:-1])/2)]*L/(n-1);m=n//2;return np.c_[x-x[m]+cx,y-y[m]+cy]
def frame(P,t):
    """등줄기 위 자리: 원점, 꼬리 쪽 방향, 배 쪽 방향"""
    n=len(P)-1;i=min(n-1,int(t*n));f=t*n-i;o=P[i]*(1-f)+P[i+1]*f;j0,j1=max(0,i-1),min(n,i+2);T=P[j1]-P[j0];T=T/np.hypot(*T);return o,T,np.array([T[1],-T[0]])
def flesh(g,P,prof,z,belly=1):
    """몸통: 돌려주는 값은 조각, 앞뒤 위치 t, 등-배 위치 q(-1 등, 1 배), 면 방향, 반지름"""
    t=np.linspace(0,1,len(P));R_=np.interp(t,*zip(*prof));tb=tube(g,[(a,b,c) for (a,b),c in zip(P,R_)],1);r,L,Q,tx,ty,ra=tb;return r,L/L.max(),-Q*belly,round_n(Q,tx,ty),ra
def limb(g,P,t,pts,n,z,fill,sg=1,line=1.,thin=.15,tex=None):
    """등줄기 자리에 붙인 지느러미. pts=[(꼬리 쪽, 바깥 쪽)]"""
    o,T,B=frame(P,t);B=B*sg;p=[tuple(o+T*a+B*b) for a,b in pts];p=[tuple(q) for q in spline(p,5,True)];r=g.poly(p);x,y=r.X-o[0],r.Y-o[1];u,v=x*T[0]+y*T[1],x*B[0]+y*B[1];g.put(r,fill(u,v,r) if callable(fill) else fill,n,z,1,0,line=line,thin=thin);return r,u,v
WH=[(0,.10),(.02,.34),(.07,.62),(.15,.86),(.26,1.),(.40,.98),(.55,.80),(.70,.52),(.84,.27),(.94,.16),(1.,.13)]
def whale(g,P,R0,z=0,pal=('24365a','4a6692','7c9cc4'),bel=('b8c8dc','f2f6fa'),fin=0.,star=None,seed=3):
    d,m,l=map(C,pal);b0,b1=map(C,bel);S_=R0/20.;em=lambda q:None if star is None else q
    def skin(u,v,r,k=0.):n=fbm(r.X,r.Y,7*S_+2,6*S_+2,seed+4,3);A=d+(m-d)*np.clip(n*1.5-.25+k,0,1)[...,None];return A
    def white(u,v,r):n=fbm(r.X,r.Y,5*S_+1.5,4*S_+1.5,seed+5,3);e=(n>.60)|(v<2*S_);A=np.where(e[...,None],m*.9,b1*(.88+.16*n)[...,None]);bn=(fbm(r.X,r.Y,1.8,1.6,seed+6,1)>.86);return np.where(bn[...,None],C('d8d0b0'),A)
    # 뒤쪽 가슴지느러미, 꼬리
    limb(g,P,.30,[(-3*S_,2),(7*S_,14*S_),(19*S_,(30+fin*6)*S_),(24*S_,(33+fin*6)*S_),(20*S_,22*S_),(12*S_,4)],(-.2,.3,.9),z-6,lambda u,v,r:white(u,v,r)*.62)
    o,T,B=frame(P,.985);k=.60+.40*abs(math.sin(fin*1.2+.6))
    for sg,q in ((-1,1.),(1,k*.82)):limb(g,P,.975,[(-2*S_,0),(8*S_,6*S_),(17*S_,19*S_*q),(27*S_,31*S_*q),(24*S_,17*S_*q),(19*S_,7*S_*q),(15*S_,0)],(0,-.45*(1 if sg<0 else .3),.8),z+(1 if sg<0 else -2),lambda u,v,r:skin(u,v,r,.12 if sg<0 else -.10),sg)
    r,t,q,n,ra=flesh(g,P,[(a,b*R0) for a,b in WH],z);nz=fbm(r.X,r.Y,9*S_+2,6*S_+2,seed,4)-.5;ed=.30+nz*.55-.55*sm(.50,.74,t)*-1;be=q>ed;pl=np.abs(((q*8.5+.35*np.sin(t*9))%1)-.5)<.17;A=d+(m-d)*np.clip(.45-q*.55+nz*1.1,0,1)[...,None];sp=(fbm(r.X,r.Y,2.6,2.2,seed+1,2)>.77)&(q<ed-.05);A=np.where(sp[...,None],l*.85+m*.15,A);W_=b1*(.90+.14*nz)[...,None];W_=np.where((pl&(t<.62))[...,None],b0*.80,W_);A=np.where(be[...,None],W_,A)
    jaw=np.abs(q-(.20+.18*sm(0,.2,t)))<.045;jaw&=t<.215;A=np.where(jaw[...,None],d*.55,A);bn=(fbm(r.X,r.Y,1.7,1.5,seed+7,1)>.885)&((t<.16)|(t>.9));A=np.where(bn[...,None],C('d8d0b0'),A);oc=(1-.35*(pl&be&(t<.62)))*(1-.16*sm(.4,1.,q));E=None
    if star is not None:
        c0,c1,c2=star;gx=fbm(r.X*.7+r.Y*.5,r.Y,20*S_+4,8*S_+3,seed+9,4);A=np.where(be[...,None],A,A*(1-np.clip(gx*2-.9,0,1)[...,None]*.6)+C(c0)*np.clip(gx*2-.9,0,1)[...,None]*.6);E=C(c1)*(np.clip(gx*2.2-1.05,0,1)*.42*(~be))[...,None]
    g.put(r,A,n,z+np.sqrt(np.clip(1-q*q,0,1))*ra*.55,oc,0,emis=E,line=1.,thin=0.)
    # 등지느러미, 주둥이 혹, 눈, 앞쪽 가슴지느러미
    o,T,B=frame(P,.63);h=float(np.interp(.63,*zip(*WH)))*R0;limb(g,P,.63,[(-7*S_,h-3*S_),(-1*S_,h+3*S_),(5*S_,h+7.5*S_),(6.5*S_,h+3*S_),(9*S_,h-3*S_)],(.1,-.4,.8),z+2,lambda u,v,r:skin(u,v,r,.05),-1)
    for i in range(9):a=.025+i*.017;o,T,B=frame(P,a);rr=float(np.interp(a,*zip(*WH)))*R0;c=o-B*rr*(.55+.30*(i%2));b_=g.box(c[0]-3,c[1]-3,c[0]+3,c[1]+3);dd=np.hypot(b_.X-c[0],b_.Y-c[1])/(1.15*S_+.3);g.put(b_.sub(dd<1),l,((b_.X-c[0])/2,(b_.Y-c[1])/2-.3,.6),z+R0*.6,1)
    o,T,B=frame(P,.205);rr=float(np.interp(.205,*zip(*WH)))*R0;c=o+B*rr*.30;b_=g.box(c[0]-5*S_,c[1]-4*S_,c[0]+5*S_,c[1]+4*S_);dd=np.hypot(b_.X-c[0],b_.Y-c[1]);g.put(b_.sub(dd<2.9*S_+.4),d*.6,(0,0,1),z+R0*.62,1);g.put(b_.sub(dd<1.7*S_+.3),'120c14',(0,0,1),z+R0*.63,1);g.put(b_.sub(np.hypot(b_.X-c[0]+.6*S_,b_.Y-c[1]+.8*S_)<.75*S_+.25),'ffffff',(0,-.3,1),z+R0*.64,1,emis=C('ffffff')*.5)
    limb(g,P,.29,[(-4*S_,5*S_),(0,15*S_),(5*S_,(28+fin*10)*S_),(13*S_,(44+fin*8)*S_),(18*S_,(50+fin*8)*S_),(17*S_,(38+fin*7)*S_),(14*S_,(22+fin*4)*S_),(10*S_,8*S_)],(.15,.05,.95),z+R0*.7,white)
    if star is not None:   # 별자리와 빛나는 점
        ra_=np.random.default_rng(12);K=[]
        for i in range(46):
            a,b=ra_.uniform(.06,.94),ra_.uniform(-.86,.12);o,T,B=frame(P,a);c=o+B*float(np.interp(a,*zip(*WH)))*R0*b;s_=ra_.choice([.7,1.1,1.7],p=[.55,.32,.13]);b_=g.box(c[0]-4,c[1]-4,c[0]+4,c[1]+4);dd=np.minimum(np.hypot(b_.X-c[0],b_.Y-c[1]),np.abs(b_.X-c[0])*3+np.abs(b_.Y-c[1])*.55 if s_>1.5 else 99);dd=np.minimum(dd,np.abs(b_.Y-c[1])*3+np.abs(b_.X-c[0])*.55 if s_>1.5 else 99);g.put(b_.sub(dd<s_),star[2],(0,0,1),z+R0*.9,1,emis=C(star[2])*.9);s_>1. and K.append(tuple(c))
        K=sorted(K)[::2];[g.put(tt[0],star[1],(0,0,1),z+R0*.88,1,emis=C(star[1])*.35) for a,b in zip(K[:-1:2],K[1::2]) if math.hypot(a[0]-b[0],a[1]-b[1])<46 for tt in (tube(g,[a+(.4,),b+(.4,)],1),)]
def sheet(fr,key,out,e=DAYL,k=72,gain=1.,glow=None):
    """여러 장면을 가로로 이어 한 장으로. 색 수를 함께 맞춘다"""
    I=[];A=[]
    for g in fr:im=shade(g,e,jitter=.10,shadow_len=20);a=(g.Z>-9e5).astype(np.float32);A_=down(a);c=down((im*a[...,None]).astype(np.float32))/np.maximum(A_,1e-3)[...,None];m=A_>.5;I.append(crisp(np.clip(c*gain,0,1),m));A.append(m)
    im=np.concatenate(I,1);m=np.concatenate(A,1);q=quant(np.where(m[...,None],im,im[m].mean(0)),k);o=np.dstack([(q*255+.5).astype(np.uint8),(m*255).astype(np.uint8)]);png(o,'%s/fx_%s.png'%(out,key));return o
def cat(g,ph):
    """큰 메기"""
    P=spine(128,52,206,.02,0,wave=(.36,ph,3.6));PR=[(0,.55),(.03,.80),(.10,1.),(.22,1.),(.36,.86),(.55,.60),(.75,.36),(.92,.20),(1.,.17)];R0=19.;d,m,l=map(C,('2a2c2e','545a50','8a8c74'));f=lambda u,v,r:(d+(m-d)*np.clip(fbm(r.X,r.Y,5,4,3,3)*1.3-.2,0,1)[...,None])*(1-.30*(np.abs((u*.30+v*.10)%1-.5)<.14))[...,None]
    limb(g,P,.50,[(-8,8),(4,17),(28,19),(56,13),(74,8),(70,3),(0,4)],(0,.3,.9),-4,f);limb(g,P,.985,[(-6,-9),(6,-15),(20,-13),(24,0),(20,13),(6,15),(-6,9)],(.1,-.1,1),-2,f);limb(g,P,.32,[(-6,14),(0,28),(9,31),(16,19)],(0,-.4,.8),-2,f,-1)
    r,t,q,n,ra=flesh(g,P,[(a,b*R0) for a,b in PR],0);nz=fbm(r.X,r.Y,8,5,5,4)-.5;A=d+(m-d)*np.clip(.5-q*.4+nz*1.6,0,1)[...,None];bl=(fbm(r.X,r.Y,6,5,6,3)>.60)&(q<.4);A=np.where(bl[...,None],d*.8,A);b=q>.42+nz*.5;A=np.where(b[...,None],C('a8a48c')*(.86+.2*nz)[...,None],A);mo=(np.abs(q-.16-.25*t*4)<.055)&(t<.135);A=np.where(mo[...,None],d*.5,A);g.put(r,A,n,np.sqrt(np.clip(1-q*q,0,1))*9,1-.2*sm(.4,1,q),0,line=1.)
    o,T,B=frame(P,.10);c=o-B*7;b_=g.box(c[0]-4,c[1]-4,c[0]+4,c[1]+4);dd=np.hypot(b_.X-c[0],b_.Y-c[1]);g.put(b_.sub(dd<2.4),'e8c85c',(0,0,1),14,1,line=.8);g.put(b_.sub(dd<1.2),'141010',(0,0,1),15,1);limb(g,P,.24,[(-5,9),(2,20),(12,30),(17,24),(10,10)],(.2,.2,.9),14,f)
    o,T,B=frame(P,.012)
    for i,(a,L,s_) in enumerate(((-.5,34,-1),(-.1,42,-1),(.45,40,1),(.8,32,1),(1.05,26,1))):p=[(o[0]-T[0]*2+B[0]*(4 if s_>0 else -4),o[1]-T[1]*2+B[1]*(4 if s_>0 else -4),1.1)];x,y=p[0][:2];[p.append((x+j*L/6*math.cos(a+.2*math.sin(ph+j*.8+i)),y+j*L/6*math.sin(a+.3*math.sin(ph+j*.9+i)),1.1-.13*j)) for j in range(1,7)];tt=tube(g,p,3);g.put(tt[0],'6a6a5c',round_n(tt[2],tt[3],tt[4]),10+i,1,line=.6)
def eel(g,ph):
    """이빨 난 심해 장어"""
    P=spine(188,56,352,0,0,60,wave=None);s=np.linspace(0,1,60);P=np.c_[368-s*352,56+np.sin(s*7.2-ph)*(7+17*s)];PR=[(0,.80),(.03,1.),(.10,.94),(.3,.86),(.6,.66),(.85,.34),(1.,.06)];R0=12.5;d,m=map(C,('10262c','2c5a58'));f=lambda u,v,r:(d+(m-d)*np.clip(fbm(r.X,r.Y,5,4,3,3)*1.4-.2,0,1)[...,None])*(1-.42*(np.abs((r.X*.20+v*.06)%1-.5)<.13))[...,None]
    top=[];bot=[]
    for a in np.linspace(.10,.99,40):o,T,B=frame(P,a);h=float(np.interp(a,*zip(*PR)))*R0;q=h+7.5*math.sin(math.pi*min(1,(a-.08)*1.12))**.7+1.3*math.sin(a*70+ph*2);top.append(tuple(o-B*q));bot.append(tuple(o))
    r=g.poly(top+bot[::-1]);g.put(r,f(r.X,r.Y,r)*1.15,(0,-.3,.9),-3,1,line=.8,thin=.35);r,t,q,n,ra=flesh(g,P,[(a,b*R0) for a,b in PR],0);nz=fbm(r.X,r.Y,7,4,5,4)-.5;A=d+(m-d)*np.clip(.55-q*.5+nz*1.4,0,1)[...,None];A=np.where((q>.38+nz*.4)[...,None],C('7a9a88')*(.8+.3*nz)[...,None],A);g.put(r.sub(t>.055),A,n,np.sqrt(np.clip(1-q*q,0,1))*8,1,line=1.)
    for i in range(26):a=.12+i*.032;o,T,B=frame(P,a);h=float(np.interp(a,*zip(*PR)))*R0;c=o+B*h*.10;b_=g.box(c[0]-3,c[1]-3,c[0]+3,c[1]+3);dd=np.hypot(b_.X-c[0],b_.Y-c[1]);k=.6+.4*math.sin(ph*2-i*.7);g.put(b_.sub(dd<1.5),'8affea',(0,0,1),12,1,emis=C('60ffdc')*(.9*k))
    # 머리: 벌린 턱과 바늘 이빨
    o,T,B=frame(P,.06);F=lambda a,b:tuple(o-T*a+B*b);j=2.4+1.6*math.sin(ph)
    up=[F(-6,-12),F(6,-13.5),F(18,-9),F(27,-3.4),F(29,.4),F(20,.8),F(8,1.5),F(-4,4)];lo=[F(-6,2),F(6,4),F(18,5+j),F(25,6.4+j*1.5),F(26,9+j*1.6),F(16,11.5+j),F(2,12.5),F(-8,11)];r=g.poly([F(-2,0),F(22,0),F(24,8+j*1.4),F(2,8)]);g.put(r,'4a1a2c',(0,0,1),5,.6)
    for p,n_ in ((up,(.1,-.35,.9)),(lo,(.1,.35,.9))):r=g.poly([tuple(q) for q in spline(p,5,True)]);nz=fbm(r.X,r.Y,5,4,9,3)-.5;g.put(r,(d+(m-d)*np.clip(.62+nz*1.5,0,1)[...,None]),n_,9,1,line=1.1)
    for i in range(7):a=8+i*3.;b=1.2-i*.12;g.put(g.poly([F(a,b),F(a+1.9,b),F(a+.8,b+5.4-(i%2)*1.8)]),'f0fff4',(0,.1,1),11,1,line=.5);b2=5.6+(a-4)*.16+j*(.4+a*.045);g.put(g.poly([F(a,b2),F(a+1.9,b2),F(a+1.1,b2-5.+(i%2)*1.8)]),'e4f4ec',(0,-.2,1),11,1,line=.5)
    c=F(12,-7);b_=g.box(c[0]-6,c[1]-6,c[0]+6,c[1]+6);dd=np.hypot(b_.X-c[0],b_.Y-c[1]);g.put(b_.sub(dd<3.9),'0c1a1c',(0,0,1),12,1);g.put(b_.sub(dd<2.9),'eaffb0',(0,0,1),13,1,emis=C('d0ff80')*.9);g.put(b_.sub((np.abs(b_.X-c[0])<.7)&(np.abs(b_.Y-c[1])<2.4)),'0c1008',(0,0,1),14,1)
def nessie(g,i):
    """목 긴 녀석. 물선은 위에서 100u"""
    ph=i/7*2*math.pi;bl=i==6;d,m,l=map(C,('1c4238','3a7a5c','86b87c'));w=100
    def skin(r,q,nz):A=d+(m-d)*np.clip(.62-q*.35+nz*1.5,0,1)[...,None];sp=(fbm(r.X,r.Y,3.4,3,21,2)>.66)&(q<.25);A=np.where(sp[...,None],l*.55+m*.45,A);return np.where((q>.36+nz*.4)[...,None],C('c0cc96')*(.84+.24*nz)[...,None]*np.where(np.abs((r.Y*.22)%1-.5)<.10,.80,1.)[...,None],A)
    for x,rx,ry,z in ((98,23,24,-4),(134,14,13,-6)):   # 등
        r=g.box(x-rx-1,w-ry-1,x+rx+1,w+10);u,v=(r.X-x)/rx,(r.Y-w)/ry;nz=fbm(r.X,r.Y,8,6,int(x),4)-.5;q=u*u+v*v;g.put(r.sub((q<1)&(v<.35)),skin(r,v*.9+.35,nz)*(1-.35*sm(-.35,.1,v))[...,None],(u*.9,v*.9,np.sqrt(np.clip(1-q,0,1))+.1),z+(1-q)*8,1,line=1.)
        for k in range(5):a=-.72+k*.36;y=w-ry*math.sqrt(max(0,1-a*a));g.put(g.poly([(x+a*rx-3.4,y+2),(x+a*rx+2.8,y+2),(x+a*rx+.8,y-5.6*(ry/24)**.4)]),m*.8,(.1,-.4,.8),z-1,1,line=.9)
    sw=math.sin(ph)*2.4;p=[(26+0,w+12,11.5),(23,w-8,10.2),(20+sw*.3,w-30,8.4),(24+sw*.7,w-52,7.),(33+sw,w-68,6.6),(42+sw,w-74,6.8)]
    for k in range(9):a=k/8.6;q=spline(p,8);j=int(a*(len(q)-1));o=q[j];T=q[min(len(q)-1,j+1)]-q[max(0,j-1)];T=T[:2]/np.hypot(*T[:2]);B=np.array([T[1],-T[0]]);B=B if B[0]<0 else -B;c=o[:2]+B*o[2]*.86;c[1]<w-3 and g.put(g.poly([tuple(c-T*3.4),tuple(c+T*3.4),tuple(c+B*6.2-T*2.2)]),C('c87a4a')*.9,(-.5,-.2,.8),-1,1,line=.9)
    r,L,Q,tx,ty,ra=tube(g,p,8);nz=fbm(r.X,r.Y,7,6,23,4)-.5;g.put(r.sub(r.Y<w+8),skin(r,Q,nz)*(1-.30*sm(w-14,w,r.Y))[...,None],round_n(Q,tx,ty),np.sqrt(np.clip(1-Q*Q,0,1))*6,1,line=1.1)
    hx_,hy=44+sw,w-76;hd=[(hx_-9,hy-6),(hx_-2,hy-10),(hx_+8,hy-9),(hx_+20,hy-3.5),(hx_+29,hy-1),(hx_+31,hy+3.6),(hx_+24,hy+7.4),(hx_+10,hy+9.6),(hx_-4,hy+9)];r=g.poly([tuple(q) for q in spline(hd,5,True)]);v=(r.Y-hy)/9;nz=fbm(r.X,r.Y,6,5,24,4)-.5;A=skin(r,v*.62,nz);mo=np.abs(r.Y-hy-4.4-np.sin((r.X-hx_)*.16)*1.1)<.62;A=np.where((mo&(r.X>hx_+9))[...,None],d*.55,A);g.put(r,A,((r.X-hx_-10)/34,v*.75-.1,.72),7,1,line=1.1)
    b_=g.box(hx_+24,hy-3,hx_+30,hy+3);g.put(b_.sub(np.hypot(b_.X-hx_-26.6,(b_.Y-hy-.2)*1.4)<1.1),d*.4,(0,0,1),9,1);[g.put(g.poly([(hx_+a,hy-7.6),(hx_+a+4,hy-8.4),(hx_+a-1.6,hy-15)]),'c87a4a',(-.2,-.4,.8),6,1,line=.9) for a in (-4,2)]
    c=(hx_+9,hy-3.4);b_=g.box(c[0]-5,c[1]-5,c[0]+5,c[1]+5);dd=np.hypot(b_.X-c[0],b_.Y-c[1])
    if bl:g.put(b_.sub((np.abs(b_.Y-c[1])<.8)&(np.abs(b_.X-c[0])<3)),d*.4,(0,0,1),10,1)
    else:g.put(b_.sub(dd<3.5),'ffe07a',(0,0,1),10,1,emis=C('ffd860')*.25,line=.9);g.put(b_.sub((np.abs(b_.X-c[0]-.5)<.95)&(np.abs(b_.Y-c[1])<2.7)),'16140c',(0,0,1),11,1);g.put(b_.sub(np.hypot(b_.X-c[0]+.9,b_.Y-c[1]+1.3)<.75),'ffffff',(0,0,1),12,1)
def tent_(g,ph):
    """빨판 달린 촉수. 밑동은 x=38u"""
    n=16;x=y=0;p=[];a=math.pi/2
    for i in range(n):t=i/(n-1);p.append((38+x,150-y,11.5*(1-t)**.82+1.1));a=math.pi/2+(.62*math.sin(ph+t*3.4)*t**.8+.9*math.sin(ph*1.+.6)*t**3);x+=math.cos(a)*9.9;y+=math.sin(a)*9.9
    r,L,Q,tx,ty,ra=tube(g,p,4);nz=fbm(r.X,r.Y,7,6,31,4)-.5;t=L/L.max();A=mixc('4a1a78','9a3ac8',np.clip(.55+Q*.4+nz*1.5,0,1));sp=(fbm(r.X,r.Y,4,3.4,32,2)>.66)&(Q>-.1);A=np.where(sp[...,None],C('d070f0'),A);A=np.where((Q<-.30+nz*.2)[...,None],C('f0a0c8')*(.86+.24*nz)[...,None],A);g.put(r,A,round_n(Q,tx,ty),np.sqrt(np.clip(1-Q*Q,0,1))*8,1-.3*(np.abs((L*.16)%1-.5)<.07),line=1.1,emis=C('c050ff')*(.10*sp)[...,None])
    q=spline(p,4);l=np.r_[0,np.cumsum(np.hypot(*np.diff(q[:,:2],axis=0).T))];s=5.
    while s<l[-1]-8:
        o=np.array([np.interp(s,l,q[:,k]) for k in range(3)]);e=np.array([np.interp(s+1,l,q[:,k]) for k in range(2)])-o[:2];e/=np.hypot(*e);B=np.array([-e[1],e[0]]);c=o[:2]+(B if B[0]>0 else -B)*o[2]*(.66 if B[0]>0 else -.66)*1.;c=o[:2]+np.array([e[1],-e[0]])*o[2]*.62*(-1);R_=max(.9,o[2]*.27);b_=g.box(c[0]-R_-2,c[1]-R_-2,c[0]+R_+2,c[1]+R_+2);dd=np.hypot(b_.X-c[0],b_.Y-c[1])/R_;g.put(b_.sub(dd<1),np.where((dd<.50)[...,None],C('6a2050'),C('ffd8ea')),((b_.X-c[0])/R_*.6,(b_.Y-c[1])/R_*.6-.1,.7),12,1,line=.8);s+=max(3.4,o[2]*.78)
def eye(g,op,lk):
    """하늘 틈으로 내다보는 눈. op=뜬 정도, lk=보는 쪽"""
    cx,cy=74,68;a=-.46;ca,sa=math.cos(a),math.sin(a);r=g.box(0,0,148,136);x,y=r.X-cx,r.Y-cy;u,v=(x*ca+y*sa)/64,(-x*sa+y*ca)/64;h=.05+.44*op;lim=h*np.clip(1-np.abs(u)**2.0,0,1);lid=lim+.055*np.clip(1-np.abs(u)**3,0,1);m=(np.abs(v)<lid)&(np.abs(u)<1);inn=(np.abs(v)<lim)&(np.abs(u)<.985);sc=fbm(r.X,r.Y,3,3,41,2);A=mixc('8a3a9a','f0a0ff',sc);g.put(r.sub(m&~inn),A,(u*.4,np.sign(v)*.5,.7),6,1,line=1.,emis=C('d060ff')*(.30+.3*sc)[...,None])
    px,py=u-lk*.26,v;d=np.hypot(px,py)/.36;an=np.arctan2(py,px);W_=mixc('f8b070','c0506a',np.clip(np.abs(u)*.9+np.abs(v)*.5,0,1));ve=(np.abs(fbm(u*9+v*3,v*16,1.,1.,43,3)-.5)<.030)&(d>1.15);W_=np.where(ve[...,None],C('b02a4a'),W_);fi=fbm(an*9.,d*2.2,1.,1.,44,3);I=mixc('1a3cc0','60f0ff',np.clip((1-d)*1.1+(fi-.5)*1.5+.15,0,1));I=np.where((d>.88)[...,None],C('10206a'),I);I=np.where((np.abs(d-.46)<.05)[...,None],C('d8ffff'),I);A=np.where((d<1)[...,None],I,W_);sl=np.hypot(px/.052,py/.33)<1;A=np.where(sl[...,None],C('05030c'),A);hl=(np.hypot(px+.12,py+.12)<.062)|(np.hypot(px-.10,py-.10)<.030);A=np.where(hl[...,None],C('ffffff'),A);sh=np.clip((lim-v*0-np.abs(v))/.10,0,1);A=A*(.50+.50*sh)[...,None];g.put(r.sub(inn),A*.30,(u*.5,v*.5,.8),0,1,emis=A*.80)
def koi(g,ph):
    """거슬러 오르는 황금 잉어(머리가 위)"""
    P=spine(52,48,74,1.30,0,wave=(.95,ph,3.8));PR=[(0,.22),(.05,.52),(.14,.84),(.30,1.),(.46,.96),(.64,.66),(.82,.36),(.94,.24),(1.,.22)];R0=13.5;f=lambda c0,c1:(lambda u,v,r:mixc(c0,c1,np.clip(np.hypot(u,v)/24+(np.abs((np.arctan2(v,u)*4.2)%1-.5)<.16)*.45,0,1)))
    limb(g,P,.97,[(-2,0),(5,-7),(17,-15),(26,-14),(18,-3),(17,0),(18,4),(27,13),(17,14),(5,7)],(0,-.2,.95),-3,f('f07818','ffe08a'),thin=.5);limb(g,P,.40,[(-8,8),(0,19),(12,21),(20,14),(18,6)],(.1,-.3,.9),-2,f('f07818','ffd870'),-1,thin=.5)
    r,t,q,n,ra=flesh(g,P,[(a,b*R0) for a,b in PR],0);L_=t*74;s=q*ra;row=np.floor(L_/3.3);fx=((s/3.6+(row%2)*.5)%1)-.5;fy=(L_/3.3)%1;sc=np.hypot(fx*1.7,fy-.1)>.86;nz=fbm(r.X,r.Y,8,7,51,3);A=mixc('e85c10','ffc030',np.clip(.62-q*.5+(nz-.5)*1.1,0,1));A=np.where((nz>.62)[...,None],C('fff4e0'),A);A=np.where((sc&(t>.24)&(t<.94))[...,None],A*.74,A);A=np.where((q>.55)[...,None],C('fff0c8'),A);ch=np.abs(np.hypot((t-.13)*4.6,q*.8)-.52)<.045;A=np.where((ch&(t>.16))[...,None],A*.6,A);g.put(r,A,(n[0]+fx*.4,n[1]+(fy-.5)*.35,n[2]),np.sqrt(np.clip(1-q*q,0,1))*7,1,line=1.1)
    limb(g,P,.28,[(-4,7),(1,17),(11,24),(16,17),(9,7)],(.2,.1,.9),8,f('f07818','ffe08a'),thin=.5);o,T,B=frame(P,.115);c=o+B*3.4;b_=g.box(c[0]-4,c[1]-4,c[0]+4,c[1]+4);dd=np.hypot(b_.X-c[0],b_.Y-c[1]);g.put(b_.sub(dd<2.5),'fff4d8',(0,0,1),10,1,line=.8);g.put(b_.sub(dd<1.5),'1a1010',(0,0,1),11,1);g.put(b_.sub(np.hypot(b_.X-c[0]-.5,b_.Y-c[1]+.6)<.6),'ffffff',(0,0,1),12,1);o,T,B=frame(P,.015)
    for sg in (-1,1):tt=tube(g,[tuple(o+B*sg*2.4)+(.9,),tuple(o+B*sg*6-T*3)+(.7,),tuple(o+B*sg*7+T*2)+(.4,)],4);g.put(tt[0],'f8b040',round_n(tt[2],tt[3],tt[4]),9,1,line=.6)
def ufo(g,k):
    x,y=34,20;r=g.box(0,0,68,36);u,v=(r.X-x)/13.5,(r.Y-y+3)/12.5;q=u*u+v*v;m=(q<1)&(v<.2);A=mixc('3a90b0','c8fff8',np.clip(.62-u*.5-v*.4,0,1));al=(np.hypot((r.X-x)/4.6,(r.Y-y+6)/5.)<1)|((np.abs(r.X-x)<3.4)&(r.Y>y-4)&(r.Y<y));A=np.where(al[...,None],C('78d05a'),A);ey=(np.hypot((np.abs(r.X-x)-2.)/1.2,(r.Y-y+6.4)/1.8)<1);A=np.where(ey[...,None],C('101018'),A);hl=np.hypot(u+.42,v+.52)<.17;A=np.where(hl[...,None],C('ffffff'),A);g.put(r.sub(m),A,(u*.8,v*.8,.6),6,1,line=1.,emis=C('50e8d8')*.16)
    d=((r.X-x)/32.)**2+((r.Y-y-1.5)/8.2)**2;v=(r.Y-y-1.5)/8.2;A=mixc('d4dcec','7a88a8',np.clip(.5+v*.7+(fbm(r.X,r.Y,7,2.4,61,2)-.5)*.6,0,1));A=np.where((np.abs(v+.02)<.09)[...,None],C('4a5674'),A);g.put(r.sub(d<1),A,((r.X-x)/40,v*.95-.05,.55),2+(1-d)*2,1,line=1.1);d=((r.X-x)/14.)**2+((r.Y-y-8.4)/4.2)**2;g.put(r.sub((d<1)&(r.Y>y+7)),'9afce4',(0,.5,.6),3,1,line=.9,emis=C('60ffd8')*.7)
    for i in range(7):a=-1.18+i*.393;lx,ly=x+27*math.sin(a),y+3.6+2.*math.cos(a);on=(i+k)%3==0;b_=g.box(lx-3,ly-3,lx+3,ly+3);dd=np.hypot(b_.X-lx,b_.Y-ly);c=C(('ff6a5a','ffe070','70f0ff')[(i+k)%3]);g.put(b_.sub(dd<2.1),c,(0,-.2,.9),7,1,line=.8,emis=c*(.8 if on else .35))
def main(out):
    fr=[]
    for i in range(10):u=(i+.5)/10;g=G(168,168);whale(g,spine(84,84,128,1.28-2.42*u,-.62+.30*abs(u-.5)),18.,fin=math.sin(u*5));fr.append(g)
    sheet(fr,'whale',out);sw=lambda k,W_,H_,L,R0,**a:[(lambda g:(whale(g,spine(W_/2+4,H_/2-14,L,.0,0,wave=(.42,i/10*2*math.pi,3.0)),R0,fin=math.sin(i/10*2*math.pi)*.5,**a),g)[1])(G(W_,H_)) for i in range(k)]
    sheet(sw(10,352,184,280,35.),'whale_swim',out,k=84);sheet(sw(10,300,144,238,28.,pal=('241a6a','4a3cb4','a098ff'),bel=('7a78d0','d0d8ff'),star=('b04ae8','70d8ff','ffffff'),seed=13),'space_whale',out,Env((.30,-.75,.58),(.70,.70,.92),(.56,.54,.98),(.60,.58,.96),'000000',rim='b0f0ff',rim_a=.7),k=84)
    def run(key,n,W_,H_,f,**k):q=[];[(lambda g:(f(g,i),q.append(g)))(G(W_,H_)) for i in range(n)];sheet(q,key,out,**k)
    cyc=lambda n:(lambda i:i/n*2*math.pi)
    run('monster',8,152,116,nessie);run('catfish',8,264,104,lambda g,i:cat(g,cyc(8)(i)));run('tentacle',10,92,148,lambda g,i:tent_(g,cyc(10)(i)));run('eel',10,392,112,lambda g,i:eel(g,cyc(10)(i)));run('carp',6,104,104,lambda g,i:koi(g,cyc(6)(i)));run('ufo',3,68,36,ufo,k=40);run('eye',6,148,136,lambda g,i:eye(g,(0.,.34,.70,1.,1.,1.)[i],(0,0,0,0,-1,1)[i]),k=64)
if __name__=='__main__':main(sys.argv[1])
