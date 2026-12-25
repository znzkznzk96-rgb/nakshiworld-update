# 타일 벽, 기둥, 돔, 아치 문, 흰 집, 커튼
from crag import *
KEY=np.array([[1,1,1,1,1,1,1,0],[1,0,0,0,0,0,1,0],[1,0,1,1,1,0,1,0],[1,0,1,0,1,0,1,0],[1,0,1,0,0,0,1,0],[1,0,1,1,1,1,1,0],[1,0,0,0,0,0,0,0],[1,1,1,1,1,1,1,1]],bool)
def motif(name,x,y):
    """타일 한 장 안의 무늬. x,y=-1~1. 돌려주는 값: 무늬 1, 무늬 2"""
    r=np.hypot(x,y);t=np.arctan2(y,x);a=np.abs(x);b=np.abs(y)
    if name=='flower':return (r<.42+.42*np.abs(np.cos(4*t))**.8)&(r<.86),r<.24
    if name=='lily':return (r<.30+.62*np.abs(np.cos(2*t))**1.3)&(r>.10),(r<.26)|((np.abs(a-b)<.10)&(r>.55)&(r<.95))
    if name=='star':return ((np.maximum(a,b)<.58)|(a+b<.82))&~((np.maximum(a,b)<.34)&(a+b<.5)),(a+b<.30)
    if name=='diamond':return ((a+b<.92)&(a+b>.60)),(a+b<.30)
    if name=='key':i=np.clip(((x+1)*4).astype(int),0,7);j=np.clip(((y+1)*4).astype(int),0,7);return KEY[j,i],np.zeros(x.shape,bool)
    if name=='wave':return np.abs(y-.45*np.sin(x*math.pi))<.26,np.zeros(x.shape,bool)
    if name=='zig':return np.abs(b*0+y-(a*1.3-.65))<.30,np.zeros(x.shape,bool)
    if name=='check':return (x>0)^(y>0),np.zeros(x.shape,bool)
    return np.zeros(x.shape,bool),np.zeros(x.shape,bool)
def glaze(x,y,size,seed,alb='3cb4a8',alb2='1c8a9c',pat=None,c1='f2e2b8',c2='e8863c',grout='dce8dc',gr=.55,wear=.05,every=1,gloss=.35):
    """유약 바른 타일. 돌려주는 값: 색, 기울기(x,y), 틈"""
    sx,sy=size;i,j=np.floor(x/sx),np.floor(y/sy);fx,fy=(x/sx-i)*2-1,(y/sy-j)*2-1;c=h01(i*7.13+j*3.77+seed*1.7,1);d=h01(i*2.9+j*8.3+seed,2);A=mixc(alb,alb2,np.clip(c*.9+(fbm(x,y,sx*3,sy*3,seed+1,2)-.5)*.7,0,1))*(.90+.20*d)[...,None]
    if pat:
        p,q=motif(pat,fx,fy);on=((i+j)%every==0) if every>1 else np.ones(x.shape,bool);A=np.where((p&on)[...,None],C(c1)*(.93+.12*d)[...,None],A);A=np.where((q&on)[...,None],C(c2),A)
    ex,ey=(1-np.abs(fx))*sx/2,(1-np.abs(fy))*sy/2;e=np.minimum(ex,ey);k=1-sm(gr*.45,gr*1.25,e);g_=((fx>.15)&(fx<.62)&(fy<-.38)&(fy>-.74))*(d>.3)*gloss;A=A*(1-g_[...,None])+C('ffffff')*g_[...,None];A=A*(1-k[...,None])+C(grout)*.62*k[...,None];br=(h01(i*5.1+j*1.7+seed,4)<wear);A=np.where((br&(k<.5))[...,None],C('b0a488')*(.72+.4*fbm(x,y,1.8,1.6,seed+2,2))[...,None],A);bv=(e<1.05);nx=np.where(bv&(ex<ey),np.sign(fx)*.65,0)+(c-.5)*.10;ny=np.where(bv&(ey<=ex),np.sign(fy)*.65,0)+(d-.5)*.10;return A,nx,ny,np.where(br,.30,k*.45)
def tiled(g,p,n,z,size,seed,fog=0.,line=.6,holes=(),frame=None,streak=.25,occ=None,**kw):
    """평평한 타일 벽. frame=(원점,가로,세로)면 비스듬한 면에 맞춘다"""
    r=g.poly(p,holes)
    if r is None:return None
    if frame:O,U,V=frame;a,b=para(r,O,U,V);x,y=a*math.hypot(*U),b*math.hypot(*V)
    else:x,y=r.X,r.Y
    A,nx,ny,k=glaze(x,y,size,seed,**kw);s=sm(.56,.72,fbm(r.X,r.Y,2.2,22,seed+8,3))*streak;A=A*(1-s[...,None])+C('3a5a5c')*s[...,None];oc=(1-k) if occ is None else (1-k)*occ(r.X,r.Y);g.put(r,A,(n[0]+nx,n[1]+ny,n[2]),z,oc,fog,line=line);return r
def trim(g,x0,y0,x1,y1,z,fog=0.,alb='ecd8ac',line=.6,n=(.05,0,1),bead=0.,seed=0,joint=26.):
    """크림색 돌 테두리: 위는 밝고 아래는 어둡게 둥근 턱"""
    r=g.box(x0,y0,x1,y1)
    if r is None:return
    v=(r.Y-y0)/max(.1,y1-y0)*2-1;A=C(alb)*(.90+.18*fbm(r.X,r.Y,7,3,seed+3,3))[...,None];k=((r.X+seed*7)%joint<.7);oc=1-.45*k
    if bead:q=np.abs(((r.X/bead)%1)-.5);A=np.where((q<.26)[...,None],A,A*.74)
    g.put(r,A,(n[0],v*.75-.12,.8),z+(1-v*v)*1.2,oc,fog,line=line)
def edge_trim(g,x0,y0,x1,y1,z,fog=0.,alb='ecd8ac',line=.6):
    """세로 테두리: 타일 띠의 끝을 마감하는 모서리 돌"""
    r=g.box(x0,y0,x1,y1);u=(r.X-x0)/max(.1,x1-x0)*2-1;g.put(r,C(alb)*(.90+.18*fbm(r.X,r.Y,3,7,5,3))[...,None],(u*.8,-.05,.7),z+(1-u*u)*1.2,1,fog,line=line)
def ring(g,x,y,rad,h,z,fog=0.,alb='ecd8ac',line=.6,seed=0):
    r=g.box(x-rad,y-h/2,x+rad,y+h/2);u=(r.X-x)/rad;v=(r.Y-y)/(h/2);m=np.abs(u)<1-.10*np.abs(v)**3;A=C(alb)*(.90+.18*fbm(r.X,r.Y,5,3,seed+3,3))[...,None];g.put(r.sub(m),A,(u*.95,v*.70-.10,np.sqrt(np.clip(1-u*u,0,1))+.1),z+np.sqrt(np.clip(1-u*u,0,1))*rad*.6,1,fog,line=line)
def pillar(g,x,y0,y1,rad,z,seed,style='spiral',fog=0.,line=.8,a='34aaa8',b='ece0c0',c='1a6c80',cap='ecd8ac'):
    """기둥: 타일을 감은 몸통, 받침과 머리"""
    r=g.box(x-rad,y0,x+rad,y1);u=(r.X-x)/rad;s=np.arcsin(np.clip(u,-1,1))*rad;y=r.Y-y0
    if style=='spiral':w=rad*1.05;q=(s*1.15+y*.62)/w;k=np.floor(q);f=q-k;A=np.where((k%2==0)[...,None],C(a),C(b));t=np.floor((y*.8-s*.5)/(w*.8));A=A*(.86+.26*h01(k*3.1+t*7.7+seed,1))[...,None];gk=(np.abs(f-.5)>.44)|(np.abs(((y*.8-s*.5)/(w*.8))%1-.5)>.45);A=np.where(gk[...,None],C(c)*.8,A);oc=1-.35*gk;nx=(f-.5)*.35
    elif style=='flute':q=s/(rad*.42);f=q-np.floor(q)-.5;A=C(b)*(.86+.2*fbm(r.X,r.Y,3,12,seed,3))[...,None];oc=1-.45*(np.abs(f)>.40);nx=f*1.2
    else:A,nx,_,k=glaze(s,y,(rad*.62,rad*.62),seed,a,c,style,b);oc=1-k
    lo=sm(.55,.72,fbm(r.X,r.Y,2.,18,seed+4,3))*.25;A=A*(1-lo[...,None])+C('3a5a5c')*lo[...,None];g.put(r,A,(u*.95+nx,0,np.sqrt(np.clip(1-u*u,0,1))+.1),z+np.sqrt(np.clip(1-u*u,0,1))*rad*.7,oc,fog,line=line)
    for yy,rr,h in ((y1-rad*.22,1.55,rad*.46),(y1-rad*.62,1.30,rad*.42),(y0+rad*.20,1.62,rad*.44),(y0+rad*.62,1.34,rad*.44),(y0+rad*1.02,1.12,rad*.32),(y1-rad*1.0,1.12,rad*.30)):ring(g,x,yy,rad*rr,h,z+1,fog,cap,line,seed+int(yy))
def dome(g,x,y,rx,ry,z,seed,fog=0.,alb='2f8cc4',alb2='1f5fa4',ribs=9,rib='ecd8ac',finial=True,line=.7,row=None,gold='f0b83c'):
    """타일 돔(밑변 y). ribs=세로 띠 수"""
    r=g.box(x-rx-1,y-ry-1,x+rx+1,y);u,v=(r.X-x)/rx,(y-r.Y)/ry;vv=np.clip(v,0,1);hw=np.sqrt(np.clip(1-vv**2.1,0,1))*(1+.06*np.sin(vv*math.pi));m=(np.abs(u)<hw)&(v>0)&(v<1);lon=np.arcsin(np.clip(u/np.maximum(hw,1e-3),-1,1));q=lon/math.pi*ribs+.5;f=q-np.floor(q);la=vv**1.15*ry/(row or max(2.4,ry/9.));li=np.floor(la);c=h01(np.floor(q*3)*3.3+li*7.7+seed,1);A=mixc(alb,alb2,c)*(.9+.2*fbm(r.X,r.Y,8,8,seed,2))[...,None];rb=(np.abs(f-.5)>.40)&(vv<.96);A=np.where(rb[...,None],C(rib),A);oc=1-.30*((la-li)>.80)*(~rb);g.put(r.sub(m),A,(u*.95,-vv*.95+.05,np.sqrt(np.clip(1-u*u-vv*vv*.8,0,1))+.08),z+np.sqrt(np.clip(1-u*u,0,1))*rx*.5,oc,fog,line=line)
    if finial:
        k=max(.5,rx/22.);t=tube(g,[(x,y-ry+1,.9*k),(x,y-ry-9*k,.6*k)],1);g.put(t[0],gold,round_n(t[2],t[3],t[4]),z+rx*.5,1,fog,line=.5)
        for o,s in ((-3.,2.),(-6.6,1.4)):b=g.box(x-3*k,y-ry+(o-3)*k,x+3*k,y-ry+(o+3)*k);d=np.hypot(b.X-x,b.Y-(y-ry+o*k))/(s*k);g.put(b.sub(d<1),gold,((b.X-x)/(s*k),(b.Y-(y-ry+o*k))/(s*k),.7),z+rx*.5+1,1,fog,line=.5)
def shoe(x,y,w,h,k=1.12,n=22):
    """말굽 모양 문(밑변 가운데 x, y)"""
    R=w/2*k;cy=y-h+R;a0=math.asin(min(1,1/k));p=[(x+R*math.cos(t),cy-R*math.sin(t)) for t in np.linspace(-(math.pi/2-a0),math.pi+(math.pi/2-a0),n)];return [(x+w/2,y)]+p+[(x-w/2,y)]
def around(g,p0,w,z,fog,seed,pat='flower',alb='2f9ca8',alb2='1a7890',c1='f0e2bc',c2='e8863c',tile=11.,line=.5,occ=None,cut=None):
    """길을 따라 두른 모자이크 띠"""
    t=tube(g,[(a,b,w/2) for a,b in p0],1)
    if t is None:return
    r,L,Q,tx,ty,ra=t
    if cut is not None:r.m&=cut(r.X,r.Y)
    A,nx,ny,k=glaze(L,(Q+1)*w/2,(tile,w),seed,alb,alb2,pat,c1,c2,gr=.4,wear=.03);e=np.abs(Q);A=np.where((e>.80)[...,None],C('ecd8ac')*(.92+.12*fbm(L,Q,6,3,seed,2))[...,None],A);g.put(r,A,(np.where(e>.80,-ty*np.sign(Q)*.5,0),np.where(e>.80,tx*np.sign(Q)*.5,0)-.05,1),z+(e>.80)*1.2,1-k*(e<.80),fog,line=line)
def whitehouse(g,x,y,w,h,z,seed,fog,lit=None,d=0.,top='flat',door=None,win=2,wallc='e8e2d6',blue='2f78b8',awn=None,floors=1):
    """지중해풍 흰 집. (x,y)=앞벽 왼쪽 아래"""
    R=np.random.default_rng(seed);nf=(.22,-.02,.97)
    if d:wall(g,[(x-d,y-d*.22),(x,y),(x,y-h),(x-d,y-h-d*.22)],(-.9,0,.45),z-.4,wallc,seed+1,fog,.35,y,'a8a088',.35)
    wall(g,[(x,y),(x+w,y),(x+w,y-h),(x,y-h)],nf,z,wallc,seed,fog,.35,y,'a8a088',.35)
    g.put(g.poly([(x-.8,y-h-1.6),(x+w+.8,y-h-1.6),(x+w+.8,y-h+.4),(x-.8,y-h+.4)]),wallc,(.1,-.45,.85),z+1.6,1,fog,line=.35)
    if d:g.put(g.poly([(x-.8,y-h-1.6),(x-.8,y-h+.4),(x-d,y-h-d*.22+.4),(x-d,y-h-d*.22-1.6)]),wallc,(-.8,-.3,.45),z+1.2,1,fog,line=.35)
    fh=h/floors;ws=min(4.6,w/(win*2+.8));dk=win//2 if door is None else door
    for fl in range(floors):
        for i in range(win):
            cx=x+w*(i+.5)/win;y0=y-fl*fh
            if fl==0 and i==dk:
                q=shoe(cx,y0,ws*1.15,min(fh*.72,ws*2.4),1.02,9);g.put(g.poly(q),blue,nf,z+.4,1,fog,line=.5);g.put(g.box(cx-ws,y0-1.2,cx+ws,y0+.2),'d8d0c0',(0,-.7,.7),z+2,1,fog,line=.3)
                if awn:g.put(g.poly([(cx-ws*1.3,y0-fh*.70),(cx+ws*1.3,y0-fh*.70),(cx+ws*1.6,y0-fh*.70+3.4),(cx-ws*1.6,y0-fh*.70+3.4)]),(lambda r:mixc(awn,'fff6e4',((r.X/1.7)%2<1)*1.))(g.poly([(cx-ws*1.3,y0-fh*.70),(cx+ws*1.3,y0-fh*.70),(cx+ws*1.6,y0-fh*.70+3.4),(cx-ws*1.6,y0-fh*.70+3.4)])),(0,-.6,.8),z+3,1,fog,line=.4)
            else:window(g,(cx-ws/2,y0-fh*.76),(ws,0),(0,min(ws*1.45,fh*.46)),nf,z,seed+i+fl*5,fog,'fff8ec','2f5f94',lit if lit and (i+fl+seed)%3 else None,blue if w/win>ws*2.2 and (seed+i)%2 else None,('ff6a8a' if (seed+i+fl)%3==0 else None),False,.45)
    if top=='dome':g.put(g.box(x+w*.5-min(w,h*1.4)*.40,y-h-4.4,x+w*.5+min(w,h*1.4)*.40,y-h-1.2),wallc,(.1,0,1),z+1,1,fog,line=.35);dome(g,x+w*.5,y-h-4,min(w,h*1.4)*.42,min(w,h*1.4)*.40,z+1.2,seed,fog,'3f8ccc','2f6cb0',0,row=99,line=.4)
    elif top=='gable':tiles(g,(x-1.4,y-h-w*.24),(w+2.8,0),(0,w*.24),(.05,-.72,.68),z+2.6,'d8703c',seed,1.9,2.4,fog,.4)
    elif top=='rail':[g.put(g.box(q-.3,y-h-5,q+.3,y-h-1.4),'e8e4dc',(0,0,1),z+1,1,fog) for q in np.arange(x+1,x+w,2.4)];g.put(g.box(x,y-h-5.6,x+w,y-h-4.8),'f4f0e8',(0,-.4,.9),z+1.2,1,fog)
def palm(g,x,y,h,z,seed,fog=0.,cols=('1f6a4c','4c9a48','a8c85c')):
    r=np.random.default_rng(seed);b=r.uniform(-.2,.2)*h;p=[(x,y,h*.040+.5),(x+b*.3,y-h*.5,h*.032+.4),(x+b,y-h,h*.028+.35)];t=tube(g,p,6);k=(t[1]/(h*.045+.8))%1;g.put(t[0],C('a07a54')*(.75+.4*(k<.6))[...,None],round_n(t[2],t[3],t[4]),z,1,fog,line=.4)
    for i in range(11):
        a=math.pi*(-.12+1.24*i/10)+r.normal(0,.08);L=h*r.uniform(.42,.60);ex,ey=x+b+math.cos(a)*L,y-h-math.sin(a)*L*.62+L*.42*abs(math.cos(a));q=bez((x+b,y-h),(x+b+math.cos(a)*L*.55,y-h-math.sin(a)*L*.75-L*.10),(ex,ey),12);n=len(q);T=np.gradient(q,axis=0);an=np.arctan2(T[:,1],T[:,0]);w=np.interp(np.linspace(0,1,n),[0,.25,1],[.5,1.,.45])*h*.046+.5
        for s in (-1,1):col=np.tile(C(cols[1] if s>0 else cols[0])*(1.05 if math.sin(a)>.3 else .85),(n,1));col[::3]=C(cols[2]);dabs(g,np.c_[q[:,0],q[:,1],w*1.5,np.full(n,.55+h*.006),an+s*(.9),np.full(n,math.cos(a)*.4),np.full(n,-.5+s*.2),np.full(n,.8),col,np.full(n,z+2+i*.05),np.ones(n),np.full(n,fog),np.full(n,.35),np.full(n,.4),np.full(n,.3)])
def sailboat(g,x,y,s,z,fog=0.,sail='fbf6ea',strip='e8763c',flip=False):
    k=-1 if flip else 1;boat(g,x,y,26*s,z,3,'a0603a','f0e0c0',fog,flip,.5);t=tube(g,[(x,y-2*s,.55*s),(x,y-30*s,.4*s)],1);g.put(t[0],'8a5c3c',round_n(t[2],t[3],t[4]),z+1,1,fog)
    for q,c in (([(x+k*1.2*s,y-28*s),(x+k*13*s,y-7*s),(x+k*1.2*s,y-6*s)],1.),([(x-k*1.*s,y-26*s),(x-k*9*s,y-6*s),(x-k*1.*s,y-6*s)],.94)):
        r=g.poly(q)
        if r is not None:v=(y-r.Y)/s;u=(r.X-x)/(13*s);A=np.where((((v+1)%7)<2.)[...,None],C(strip),C(sail)*c);g.put(r,A,(k*.35+u*.8*c,-.15,.85),z+1.6,1,fog,line=.5,thin=.2)
def curtain(g,x0,x1,y0,y1,z,seed,alb='e8603c',tie=None,on=None):
    """젖혀 묶은 커튼"""
    yt=tie or y0+(y1-y0)*.62;r=g.box(min(x0,x1)-14,y0,max(x0,x1)+14,y1);t=np.where(r.Y<yt,(r.Y-y0)/(yt-y0),(r.Y-yt)/(y1-yt));L=np.where(r.Y<yt,x0+0*t,x0-6*sm(0,1,t));W_=np.where(r.Y<yt,(x1-x0)*(1-.72*sm(0,1,t)**1.1),(x1-x0)*(.28+.34*sm(0,.8,t)));c=np.where(r.Y<yt,x0+W_*.5+5*np.sin(t*math.pi),x0+(x1-x0)*.14+0*t);u=(r.X-c)/(W_*.5);m=np.abs(u)<1;fo=np.sin(u*8.+np.sin(r.Y*.03)*1.2)
    A=C(alb)*(.90+.14*fo+.08*fbm(r.X,r.Y,6,12,seed,2))[...,None];st=(np.abs(u)>.82);A=np.where(st[...,None],C('f8d890'),A);g.put(r.sub(m),A,(np.cos(u*8.+np.sin(r.Y*.03)*1.2)*.75+.1,-.05,.75),z+fo*1.2+2,1-.28*(fo<-.55),0,line=.8,thin=.3);t2=tube(g,[(x0-3,yt-2,1.5),(x0+(x1-x0)*.14,yt+1,1.7),(x0+(x1-x0)*.30,yt-2,1.5)],5);g.put(t2[0],'f0b83c',round_n(t2[2],t2[3],t2[4]),z+6,1,0,line=.8)
def pot(g,x,y,w,h,z,seed,alb='c86a3c',pat='zig',plant=True,flower='ff6aa0'):
    r=g.box(x-w,y-h,x+w,y);v=(r.Y-y+h)/h;hw=w*np.interp(v,[0,.12,.13,.45,1.],[.80,.80,.66,.82,.50]);u=(r.X-x)/hw;A=C(alb)*(.88+.2*fbm(r.X,r.Y,5,4,seed,3))[...,None];b=(v>.34)&(v<.60);p,_=motif(pat,((np.arcsin(np.clip(u,-1,1))*w/4.)%1)*2-1,(v-.47)/.13);A=np.where((b&p)[...,None],C('f6e4bc'),A);A=np.where((np.abs(v-.33)<.022)[...,None]|(np.abs(v-.61)<.022)[...,None],C('2f7ca8'),A);g.put(r.sub(np.abs(u)<1),A,(u*.95,-.05+(v<.12)*-.3,np.sqrt(np.clip(1-u*u,0,1))+.1),z+np.sqrt(np.clip(1-u*u,0,1))*w*.4,1-.35*((v>.12)&(v<.17)),0,line=.9)
    if plant:
        q=masses([(x,y-h-w*.55,w*1.15,w*.85,0)],seed,(w*.28,w*.45));crown(g,q,seed,z+w*.3,('1f5a3c','3f8a3c','94bc48'),(2.2,1.4),1.,0.,.5)
        if flower:R=np.random.default_rng(seed);n=int(w*2.2);a=R.uniform(0,6.28,n);k=np.sqrt(R.random(n));dabs(g,np.c_[x+np.cos(a)*k*w*1.1,y-h-w*.6+np.sin(a)*k*w*.8,np.full(n,1.3),np.full(n,1.1),a,np.cos(a)*.3,np.full(n,-.4),np.ones(n),np.where(R.random(n)[:,None]<.7,C(flower),C('ffd0e4')),np.full(n,z+w*.3+8),np.ones(n),np.zeros(n),np.full(n,.4),np.full(n,.4),np.full(n,.4)])
