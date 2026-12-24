# 앞쪽 소품: 나무 기둥, 널빤지, 텐트, 등불, 상자, 갈대, 연잎, 배
from house import *
@njit(parallel=True,fastmath=True,cache=True)
def _tube(PX,PY,RR,LL,X,Y):
    h,w=X.shape;L=np.zeros((h,w),np.float32);Q=np.full((h,w),9.,np.float32);B=np.full((h,w),9.,np.float32);TX=np.zeros((h,w),np.float32);TY=np.zeros((h,w),np.float32);RA=np.ones((h,w),np.float32);n=len(PX)
    for j in prange(h):
        for i in range(w):
            x=X[j,i];y=Y[j,i]
            for k in range(n-1):
                ax=PX[k];ay=PY[k];dx=PX[k+1]-ax;dy=PY[k+1]-ay;l2=dx*dx+dy*dy+1e-9;t=((x-ax)*dx+(y-ay)*dy)/l2;t=min(1.,max(0.,t));qx=x-ax-dx*t;qy=y-ay-dy*t;r=RR[k]+(RR[k+1]-RR[k])*t;d=math.sqrt(qx*qx+qy*qy)/r
                if d<B[j,i]:l=math.sqrt(l2);B[j,i]=d;L[j,i]=LL[k]+l*t;Q[j,i]=d if (dx*qy-dy*qx)>0 else -d;TX[j,i]=dx/l;TY[j,i]=dy/l;RA[j,i]=r
    return L,Q,TX,TY,RA
def spline(p,n=8,closed=False):
    p=np.array(p,float);k=len(p);o=[]
    for i in range(k if closed else k-1):
        a,b,c,d=p[(i-1)%k] if closed or i>0 else 2*p[0]-p[1],p[i],p[(i+1)%k],p[(i+2)%k] if closed or i<k-2 else 2*p[-1]-p[-2]
        for t in np.linspace(0,1,n,endpoint=False):o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    if not closed:o.append(p[-1])
    return np.array(o)
def tube(g,pts,sm_=6):
    """pts=[(x,y,반지름)] 를 잇는 둥근 막대. 돌려주는 값: 조각, 길이, 가로 위치(-1~1), 방향, 반지름"""
    p=spline(pts,sm_) if sm_>1 and len(pts)>2 else np.array(pts,float);R=p[:,2].max()+1.5;r=g.box(p[:,0].min()-R,p[:,1].min()-R,p[:,0].max()+R,p[:,1].max()+R)
    if r is None:return None
    l=np.r_[0,np.cumsum(np.hypot(np.diff(p[:,0]),np.diff(p[:,1])))];L,Q,tx,ty,ra=_tube(p[:,0],p[:,1],np.maximum(p[:,2],.3),l,r.X.astype(np.float64),r.Y.astype(np.float64));r.m=np.abs(Q)<1;return r,L,Q,tx,ty,ra
def bez(a,b,c,n=16):t=np.linspace(0,1,n)[:,None];a,b,c=map(lambda q:np.array(q,float),(a,b,c));return (1-t)**2*a+2*t*(1-t)*b+t*t*c
def round_n(Q,tx,ty,k=.95):return (-ty*Q*k,tx*Q*k,np.sqrt(np.clip(1-Q*Q,0,1))+.12)
def bark(g,pts,z,seed,alb='7a5a4a',dark='3c2c3a',lite='a88a6a',moss=0.,fog=0.,line=1.,scale=1.,relief=.7):
    """거친 나무껍질"""
    t=tube(g,pts)
    if t is None:return
    r,L,Q,tx,ty,ra=t;w=(fbm(r.X,r.Y,3.2,3.2,seed+9,2)-.5)*.35;Q2=Q+w*1.2/np.maximum(2,ra)*3;r.m=np.abs(Q2)<1;a=np.arcsin(np.clip(Q2,-1,1))*ra
    f1,ed,c,_,_,ex,ey=wor(a+(fbm(L,a,14,6,seed+1,2)-.5)*7,L,3.3*scale,12.*scale,seed,.95);ed=ed*3.3*scale;ck=1-sm(.25,1.15,ed*(.6+.9*fbm(a,L,4,9,seed+2,2)));n=round_n(Q2,tx,ty);b=(1-sm(0,1.5*scale,ed))*relief
    n=(n[0]-ty*0+ex*b*(-ty)*-1*1.0+(h01(c,1)-.5)*.45,n[1]+(h01(c,2)-.5)*.35+ey*b*.4,n[2]);n=(n[0]+ex*b*.6*np.abs(ty),n[1],n[2]);k=np.clip(.45+(h01(c,3)-.5)*.8+(fbm(a,L,2.2,7,seed+4,3)-.5)*1.0,0,1);al=np.where((k<.5)[...,None],mixc(dark,alb,k*2),mixc(alb,lite,k*2-1));th=0.
    if moss:m=(fbm(r.X,r.Y,7,9,seed+6,3)+(-Q2*.18)+(fbm(r.X,r.Y,1.8,1.8,seed+7,1)-.5)*.35)>(1.02-moss);al=np.where(m[...,None],mixc('3f7a34','98b03c',fbm(r.X,r.Y,2.2,2,seed+8,2)),al);ck=np.where(m,ck*.35,ck);th=m*.3
    g.put(r,al,n,z+np.sqrt(np.clip(1-Q2*Q2,0,1))*ra*.6,1-.75*ck,fog,line=line,thin=th)
def grain(X,Y,seed,wid=1.):
    """나뭇결: X=결 방향, Y=가로"""
    y=Y+(fbm(X,Y,22,5,seed,2)-.5)*5;g1=fbm(X,y,17*wid,1.15*wid,seed+1,2);kn=0.;return g1
def plank(g,O,U,V,n,z,alb,seed,fog=0.,line=1.,nails=0,edge=.9,wear=.5,wet=None,dark=.30,occ=1.,lite='ffd890'):
    """널빤지 하나. U=결 방향(긴 쪽), V=너비"""
    O,U,V=map(lambda q:np.asarray(q,float),(O,U,V));r=quad(g,O,U,V)
    if r is None:return
    a,b=para(r,O,U,V);lu,lv=np.hypot(*U),np.hypot(*V);x,y=a*lu,b*lv;R=np.random.default_rng(seed);x=x+R.uniform(0,900);t=grain(x,y,seed);base=C(alb)*R.uniform(.88,1.10);A=base*np.ones(r.X.shape+(3,),np.float32)
    A=A*(1-dark*sm(.60,.66,t)-dark*.55*sm(.44,.48,t)*(t<.60))[...,None];A=A*(1-(sm(.70,.72,t)*.28))[...,None];p=fbm(x,y,9,5,seed+3,2);A=A*(.90+.20*p)[...,None]
    for k in range(int(lu/26)+(R.random()<.4)):
        kx,ky=R.uniform(.1,.9)*lu+x.min()*0,R.uniform(.25,.75)*lv;q=((a*lu-kx)/2.2)**2+((b*lv-ky)/1.3)**2;A=np.where((q<1)[...,None],base*.52,np.where((q<1.9)[...,None],base*.80,A))
    e=np.minimum(y,lv-y);u=V/lv;d=1-sm(0,edge,y);d2=1-sm(0,edge,lv-y);N=(n[0]-u[0]*d*.8+u[0]*d2*.8,n[1]-u[1]*d*.8+u[1]*d2*.8,n[2]);A=np.where((d>.5)[...,None],A*(1-wear)+C(lite)*wear*.9,A)
    en=np.minimum(a*lu,(1-a)*lu);oc=occ*(1-.30*(1-sm(0,1.1,en)))
    if wet is not None:w=sm(wet-3,wet+2,r.Y+(fbm(r.X,r.Y,3,2,seed+7,2)-.5)*6);A=A*(1-.45*w)[...,None]+C('3f6a48')*(w*.22*(fbm(r.X,r.Y,2.5,2.5,seed+8,2)>.5))[...,None]
    g.put(r,A,N,z,oc,fog,line=line)
    for i in range(nails):
        for sx in ((.06,.94) if lu>16 else (.5,)):
            c=O+U*sx+V*((i+1)/(nails+1));nail(g,c[0],c[1],z+.6,fog)
def nail(g,x,y,z,fog=0.,r=.75):q=g.box(x-r-1,y-r-1,x+r+1.5,y+r+1.5);d=np.hypot(q.X-x,q.Y-y);g.put(q.sub(d<r+.55),'3a2a30',(0,0,1),z,1,fog);g.put(q.sub(d<r),'b8b4b0',((q.X-x)/r*.9,(q.Y-y)/r*.9,.6),z+.2,1,fog)
def log(g,x0,y0,x1,y1,rad,z,seed,alb='a8683a',fog=0.,line=1.,cap=True,wet=None,bands=(),bolts=()):
    """통나무 기둥(세로든 가로든)"""
    r,L,Q,tx,ty,ra=tube(g,[(x0,y0,rad),(x1,y1,rad)],1);R=np.random.default_rng(seed);T=math.hypot(x1-x0,y1-y0);t_=((r.X-x0)*(x1-x0)+(r.Y-y0)*(y1-y0))/T;r.m&=(t_>=0)&(t_<=T);a=np.arcsin(np.clip(Q,-1,1))*ra;t=grain(L+R.uniform(0,500),a,seed);base=C(alb);A=base*(1-.30*sm(.60,.66,t)-.16*sm(.44,.48,t)*(t<.6)-.25*sm(.70,.72,t))[...,None]*(.9+.2*fbm(L,a,12,5,seed+3,2))[...,None];oc=np.ones(r.X.shape,np.float32)
    for k in range(int(T/34)+1):ky,ka=R.uniform(.1,.9)*T,R.uniform(-.5,.5)*rad;q=((L-ky)/1.9)**2+((a-ka)/1.3)**2;A=np.where((q<1)[...,None],base*.5,np.where((q<2)[...,None],base*.8,A))
    ck=(np.abs(a-(fbm(L,L*0,15,3,seed+5,2)-.5)*rad*2.4)<.38)&(fbm(L,L*0,22,3,seed+6,1)>.45);oc=np.where(ck,.45,oc)
    if wet is not None:w=sm(wet-4,wet+3,r.Y+(fbm(r.X,r.Y,3,3,seed+7,2)-.5)*7);A=A*(1-.46*w)[...,None]+C('3f7a48')*(w*.30*(fbm(r.X,r.Y,2.5,2.5,seed+8,2)>.48))[...,None]
    g.put(r,A,round_n(Q,tx,ty),z+np.sqrt(np.clip(1-Q*Q,0,1))*rad*.7,oc,fog,line=line)
    if cap:   # 잘린 윗면
        ry=rad*.36;q=g.box(x0-rad-1,y0-ry-1,x0+rad+1,y0+ry+1);d=np.hypot((q.X-x0)/rad,(q.Y-y0)/ry);ring=(d*rad/1.5)%1;g.put(q.sub(d<1),mixc('e8b878','b87a44',(ring>.6)*1.),(.05,-.9,.45),z+rad*.72,np.where(d>.86,.75,1),fog,line=line)
    for by in bands:
        rr,L2,Q2,a2,b2,_=tube(g,[(x0,by-1.6,rad+.7),(x0,by+1.6,rad+.7)],1);rr.m&=np.abs(rr.Y-by)<1.7;g.put(rr,mixc('6a6a80','3c3c52',(fbm(rr.X,rr.Y,2,1.5,seed+11,2)>.55)*1.),round_n(Q2,0,1),z+rad*.8,1,fog,line=line);nail(g,x0+rad*.25,by,z+rad+1.5,fog,.7)
def rope(g,pts,rad,z,alb='c8a878',fog=0.,line=.7,sag=0.):
    p=[tuple(q)+(rad,) for q in pts]
    if sag:a,b=np.array(pts[0],float),np.array(pts[-1],float);p=[tuple(a+(b-a)*t+[0,sag*4*t*(1-t)])+(rad,) for t in np.linspace(0,1,9)]
    r,L,Q,tx,ty,ra=tube(g,p,4);k=((L/ (rad*2.2)+Q*.35)%1);g.put(r,C(alb)*(.72+.34*(k<.6))[...,None],round_n(Q,tx,ty),z+(1-Q*Q)*rad*.5,1-.4*(k>.82),fog,line=line)
def cloth(g,p,n,z,alb,seed,fold=(0,1),stripe=None,fog=0.,line=1.,amp=.5,scale=6.,alb2=None,thin=.25,seam=None):
    """천: 접힌 결과 바느질 선"""
    r=g.poly(p)
    if r is None:return None
    fx,fy=fold;l=math.hypot(fx,fy);u=(r.X*fy-r.Y*fx)/l;v=(r.X*fx+r.Y*fy)/l;h=fbm(u,v,scale,scale*5,seed,3);gu=np.gradient(h,axis=1)*S*scale*1.5;A=C(alb)*(.94+.12*fbm(r.X,r.Y,10,10,seed+2,2))[...,None]
    if stripe:w,c2,off=stripe;A=np.where((((u+off)%(w*2))<w)[...,None],C(c2)*(.94+.12*fbm(r.X,r.Y,10,10,seed+2,2))[...,None],A)
    oc=1-.25*(h<.38);g.put(r,A,(n[0]+gu*amp,n[1],n[2]),z+h*1.2,oc,fog,line=line,thin=thin);return r
def lantern(g,x,y,s,z,seed=1,lit=1.0,fog=0.,frame='4a3a44',brass='b88a44',on=None):
    """매단 등: x,y=고리 자리, s=크기(유리 높이). on=불빛 색(밤)"""
    k=s/14.;gl=y+9*k;P=lambda q:[(x+a*k,y+b*k) for a,b in q]
    r,L,Q,tx,ty,_=tube(g,[(x-2.6*k,y+3*k,.55*k),(x-2.2*k,y-.2*k,.55*k),(x,y-1.6*k,.55*k),(x+2.2*k,y-.2*k,.55*k),(x+2.6*k,y+3*k,.55*k)],5);g.put(r,brass,round_n(Q,tx,ty),z,1,fog,line=1)
    g.put(g.poly(P([(-1.8,1.5),(1.8,1.5),(3.,4.),(-3.,4.)])),brass,(.2,-.5,.8),z+2,1,fog,line=1)
    r=g.poly(P([(-3.,4),(3.,4),(7.2,8.6),(-7.2,8.6)]));u=(r.X-x)/(7*k);g.put(r,mixc(frame,'7a6a78',(np.abs((u*3+.5)%1-.5)<.10)*1.),(u*1.1,-.65,.6),z+3,1,fog,line=1);g.put(g.box(x-7.8*k,y+8.4*k,x+7.8*k,y+10.*k),brass,(.1,-.3,.9),z+4,1,fog,line=1)
    r=g.box(x-5.6*k,gl+.8*k,x+5.6*k,gl+15*k);u=(r.X-x)/(5.6*k);v=(r.Y-gl)/(15*k);A=mixc('5a7a90','cfe8f0',(np.abs(u+.35-v*.25)<.16)*.8+.1);em=None
    if on is not None:em=C(on)*np.clip(1.25-np.hypot(u*1.1,(v-.55)*1.5)*1.15,.25,1.25)[...,None];A=A*.3
    fl=(np.hypot(u*5.6/1.5,(v-.62)*15/3.2)<1);A=np.where(fl[...,None],C('fff0c0'),A);g.put(r,A,(u*.9,-.1,.8),z+1,1,fog,emis=em)
    for q in (-1,-.36,.36,1):xx=x+q*5.4*k;w=.62*k if abs(q)==1 else .42*k;r=g.box(xx-w,gl+.4*k,xx+w,gl+15*k);g.put(r,frame if abs(q)<1 else brass,(q*.8,0,.7),z+3,1,fog,line=.8)
    r=g.box(x-5.6*k,gl+6.8*k,x+5.6*k,gl+7.6*k);g.put(r,brass,(0,-.4,.9),z+3.4,1,fog)
    g.put(g.box(x-7.4*k,gl+14.6*k,x+7.4*k,gl+16.6*k),brass,(.1,-.2,.95),z+4,1,fog,line=1);g.put(g.poly([(x-6*k,gl+16.4*k),(x+6*k,gl+16.4*k),(x+3.6*k,gl+19*k),(x-3.6*k,gl+19*k)]),frame,(0,.3,.9),z+3,1,fog,line=1);g.put(g.box(x-1.2*k,gl+18.8*k,x+1.2*k,gl+20.6*k),brass,(0,.2,1),z+3,1,fog,line=1)
def box3(g,x,y,w,d,h,z,right=True,k=.42):
    """비스듬한 상자의 세 면 꼭짓점: 앞, 옆, 위. d는 안쪽으로 들어간 만큼 옆으로 밀린 거리"""
    s=1 if right else -1;D=np.array([s*d,-d*k]);O=np.array([x,y-h],float);return O,np.array([w,0.]),np.array([0.,h]),D
def crate(g,x,y,w,d,h,z,seed,alb='b87a44',fog=0.,rows=3,cross=False,lid=True):
    """나무 상자"""
    O,U,V,D=box3(g,x,y,w,d,h,z);b=h/rows;R=np.random.default_rng(seed)
    for i in range(rows):plank(g,O+V*(i/rows)+[0,.25],U,[0,b-.4],(.05,-.03,1),z,alb,seed+i,fog,.8,wear=.4);plank(g,O+U+V*(i/rows)+[0,.25],D,[0,b-.4],(.85,-.03,.5),z-.2,alb,seed+10+i,fog,.8,wear=.4)
    n=max(2,int(round(w/7)))
    for i in range(n):plank(g,O+U*(i/n),D,U/n*.96,(.05,-.92,.4),z+.2,alb,seed+20+i,fog,.8,wear=.2)
    c=C(alb)*.80
    for q in (0.,1.-2.6/w):plank(g,O+U*q,V,[2.6,0],(.05,0,1),z+1.2,c,seed+30,fog,.8,wear=.5);nail(g,*(O+U*q+[1.3,1.8]),z+2,fog,.6);nail(g,*(O+U*q+[1.3,h-1.8]),z+2,fog,.6)
    if cross:a=O+[2.6,1];v=np.array([w-5.2,h-2]);l=np.hypot(*v);m=np.array([-v[1],v[0]])/l*2.2;plank(g,a-m/2,v,m,(.05,0,1),z+1.0,c,seed+40,fog,.7,wear=.5)
def reeds(g,x0,x1,y,z,seed,n=22,h=(16,34),fog=0.,cols=('3d6a34','a8b84a'),tail=.35,lean=.25):
    """갈대와 부들"""
    r=np.random.default_rng(seed);xs=r.uniform(x0,x1,n);H=r.uniform(*h,n)
    grass(g,np.repeat(xs,3)+r.normal(0,1.2,n*3),np.full(n*3,y)+r.uniform(-1.5,1.5,n*3),np.full(n*3,z)+r.uniform(0,3,n*3),seed+1,(h[0]*.6,h[1]*.95),cols,1.9,fog,.35,lean*1.6)
    for x,hh in zip(xs,H):
        if r.random()<tail:
            b=r.normal(0,lean)*hh*.35;p=[(x,y,.5),(x+b*.3,y-hh*.5,.5),(x+b,y-hh,.42)];t=tube(g,p,4);g.put(t[0],'8a8a3c',round_n(t[2],t[3],t[4]),z+4,1,fog,line=.4);t=tube(g,[(x+b*.80,y-hh*.80,1.25),(x+b*.97,y-hh*.98,1.25)],1);g.put(t[0],'8a5030',round_n(t[2],t[3],t[4]),z+5,1,fog,line=.8)
def lily(g,x,y,rx,z,seed,flower=False,cols=('2f7a48','8ab848')):
    """물 위의 연잎"""
    r=np.random.default_rng(seed);ry=rx*.34;q=g.box(x-rx-1,y-ry-2,x+rx+1,y+ry+2);u,v=(q.X-x)/rx,(q.Y-y)/ry;a=np.arctan2(v,u);d=np.hypot(u,v)*(1+.05*np.sin(a*7+seed));c0=r.uniform(0,6.28);da=np.abs((a-c0+math.pi)%(2*math.pi)-math.pi);m=(d<1)&~((da<.22)&(d>.12));ve=(np.abs(((a-c0)*9/math.pi)%1-.5)<.10)&(d>.15);g.put(q.sub((np.hypot(u,(q.Y-y-1.)/ry)*(1+.05*np.sin(a*7+seed))<1)&~((da<.22)&(d>.12))),'1c4a3c',(0,.2,1),z-.2,.7,line=.6);g.put(q.sub(m),mixc(cols[0],cols[1],np.clip(.55-v*.35+(fbm(q.X,q.Y,3,2,seed,2)-.5)*.7+ve*.35,0,1)),(u*.35,-.75+v*.25,.6),z,np.where(d>.88,1.1,1),line=.6)
    if flower:
        for i in range(9):an=math.pi*(1.0+i/8)+0;dabs(g,[[x+math.cos(an)*rx*.20,y-ry*.4+math.sin(an)*rx*.16-1,rx*.24,rx*.10,an,math.cos(an)*.7,-.5,.6,*(C('ff9ac0') if i%2 else C('ffd8ea')),z+2+(.5 if i%2 else 0),1,0,.6,.4,.4]])
        g.put((lambda q:q.sub(np.hypot(q.X-x,q.Y-(y-ry*.4-1.4))<rx*.10+.5))(g.box(x-4,y-8,x+4,y+4)),'ffd84a',(0,-.5,.8),z+3)
def boat(g,x,y,l,z,seed,alb='a8623a',stripe='3f78b0',fog=0.,flip=False,line=.6):
    """작은 나룻배(물에 뜬 옆모습)"""
    s=-1 if flip else 1;h=l*.17;f=lambda q:[(x+s*a*l,y-b*h) for a,b in q];top=[(-.5,1.35),(-.3,1.02),(0,.9),(.3,1.05),(.52,1.7)];r=g.poly(f([(-.5,1.35),(-.3,1.45),(0,1.35),(.3,1.5),(.52,1.7),(.3,1.05),(0,.9),(-.3,1.02)]));g.put(r,C(alb)*.45,(0,-.2,1),z-1,.6,fog);p=f(top+[(.42,.2),(.30,-.2),(-.34,-.2),(-.44,.2)]);r=g.poly(p);v=(y-r.Y)/h;A=C(alb)*(.85+.25*(grain(r.X,r.Y*1.2,seed)>.5))[...,None];cv=.9+.6*((r.X-x)/l*2)**2*.5;A=np.where((np.abs(v-cv+.32)<.16)[...,None],C(stripe),A);A=np.where(((r.Y%2.2)<.45)[...,None],A*.72,A);g.put(r,A,(.15*s+(r.X-x)/l*.6,.15,.95),z,1,fog,line=line);t=tube(g,[(a,b,.75*l/40) for a,b in f(top)],5);g.put(t[0],C(alb)*1.25,round_n(t[2],t[3],t[4]),z+1.5,1,fog,line=line)
