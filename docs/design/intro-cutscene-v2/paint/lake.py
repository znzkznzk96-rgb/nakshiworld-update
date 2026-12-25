# 3컷 하늘에서 내려다본 밤 저수지 마을. 높은 것일수록 화면 가운데에서 바깥으로 기운다(내려다본 눈). python3 lake.py
from base import *
from house import tiles,quad,para,window
CX,CY,RL=184.,322.,140.;KH=.0042
NIGHT=Env((-.46,-.62,.62),(.40,.52,.86),(.20,.26,.50),(.12,.15,.27),'0c1836',steps=(.10,.34,.60,.86),tones=(0.,.36,.68,.94,1.14),rim='b8d0ff',rim_a=.22)
C0=np.array([CX,CY]);up=lambda p,h:C0+(np.asarray(p,float)-C0)*(1+h*KH)
def land(g):
    r=g.box(0,0,360,640);X,Y=r.X,r.Y;n=fbm(X,Y,40,40,3,4);f=fbm(X,Y,4,4,5,3);A=mixc('2c4a40','4a6242',sm(.35,.7,n))*(.82+.36*f)[...,None];d=np.hypot(X-CX,Y-CY);A=A*(1-.35*sm(215,300,d))[...,None];g.put(r,A,((f-.5)*.8,(fbm(X,Y,4,4,6,3)-.5)*.8,1),-6,1)
    # 길: 저수지를 두르는 길과 위아래로 나가는 길
    w=9.+2.6*(fbm(X,Y,16,16,8,2)-.5)*2;ring=np.abs(d-165-5*np.sin(np.arctan2(Y-CY,X-CX)*3+1));m=ring<w
    for p in ([(247,176),(262,150),(252,118),(270,80),(296,46),(300,-12)],[(224,486),(214,520),(232,560),(226,600),(236,652)],[(30,392),(4,420),(-14,430)]):
        q=np.array(spline(np.array(p,float),10));dd=np.full(X.shape,1e9)
        for a,b in zip(q[:-1],q[1:]):e=b-a;l=e@e;t=np.clip(((X-a[0])*e[0]+(Y-a[1])*e[1])/l,0,1);dd=np.minimum(dd,np.hypot(X-a[0]-t*e[0],Y-a[1]-t*e[1]))
        m|=dd<w*.72
    f2=fbm(X,Y,2.2,2.2,9,2);P=mixc('8a6a4c','6a4c3a',sm(.35,.7,fbm(X,Y,12,12,10,3)))*(.80+.40*f2)[...,None];pb=wor(X,Y,4.2,4.2,11);P=np.where(((pb[0]<.20)&(pb[2]>.84))[...,None],C('9a8a76'),P);g.put(r.sub(m),P,((f2-.5)*.7,(fbm(X,Y,2.2,2.2,12,2)-.5)*.7,1),-5.5,1);e=cv2.dilate(m.astype(np.uint8),np.ones((5,5),np.uint8))>0;g.tint(r.sub(e&~m),'2a2a26',.35)
    return m
def shore_r(a):return RL+3.2*np.sin(a*5+.7)+2.4*np.sin(a*9+2.1)+1.6*np.sin(a*17+.4)
def water(g):
    r=g.box(CX-RL-9,CY-RL-9,CX+RL+9,CY+RL+9);X,Y=r.X,r.Y;d=np.hypot(X-CX,Y-CY);a=np.arctan2(Y-CY,X-CX);R_=shore_r(a)+1.6*(fbm(X,Y,5,5,14,2)-.5)*2;b=d<R_+6;g.put(r.sub(b),mixc('6f6458','4c4640',fbm(X,Y,3,3,15,2)),(-(X-CX)/d*.35,-(Y-CY)/d*.35,1),-5.4,1)      # 물가 흙
    m=d<R_;k=np.clip(d/RL,0,1);c=mixc('0a1438','10265a',sm(0,.55,k));c=c*(1-sm(.55,1.,k))[...,None]+C('1f4a86')*sm(.55,1.,k)[...,None]
    w1=fbm(a*RL,d,21,2.3,16,3);w2=fbm(((a+2*math.pi)%(2*math.pi)-math.pi)*RL+900,d,21,2.3,17,3);t=sm(.35,.65,np.abs(a)/math.pi);w=w1*(1-t)+w2*t;g_=fbm(X,Y,7,7,18,2);f=sm(.42,.95,k);l=w>.62;l2=w<.40;c=np.where(l[...,None],c+C('2c4f8c')*(.30+.35*f)[...,None],np.where(l2[...,None],c*.74,c));c=np.where((w>.71)[...,None],c+C('3a66a4')*(.25+.3*f)[...,None],c)
    ed=np.clip((R_-d),0,99);c=np.where((ed<1.4)[...,None],C('8fb4dc'),np.where(((ed>3.4)&(ed<4.6)&(g_>.42))[...,None],C('4f7cb4'),c))
    g.put(r.sub(m),'000000',(0,0,1),-9,1,emis=c.astype(np.float32),zt=3.);return X,Y,m
def moon_tex(x,y,seed=3):
    """달 무늬. x,y는 -1~1. 바다(어두운 얼룩), 밝은 구덩이와 뻗은 줄기"""
    q=np.hypot(x,y);wx,wy=x+(fbm(x,y,.26,.26,seed,4)-.5)*.30,y+(fbm(x,y,.26,.26,seed+1,4)-.5)*.30;sea=np.zeros(x.shape,np.float32)
    for a,b,r in ((-.36,-.36,.36),(.08,-.50,.25),(.36,-.22,.27),(-.52,.06,.30),(-.20,.10,.24),(.50,.10,.17),(-.36,.40,.20),(.10,.28,.12)):sea=np.maximum(sea,sm(1.12,.55,np.hypot(wx-a,(wy-b)*1.1)/r))
    v=.90-.25*sea*(.75+.5*fbm(x,y,.16,.16,seed+7,3))+.17*(fbm(x,y,.10,.10,seed+3,4)-.5)*(1+.8*sea)
    for a,b,r in ((-.10,.66,.085),(-.30,-.02,.055),(.22,.52,.05),(-.62,-.14,.05),(.30,-.62,.05),(.62,.36,.06),(-.08,-.18,.035)):
        d=np.hypot(x-a,y-b)/r;v=v+.13*np.exp(-((d-1.)/.32)**2)-.12*sm(.9,.3,d);t=np.arctan2(y-b,x-a);v=v+.07*np.exp(-np.clip(d-1,0,99)/2.6)*(np.abs(((t*3.3+seed)%1)-.5)>.34)*(d>1)*(r>.052)
    return v*(1-.10*q*q)
def moon_big(x,y,seed=3):
    """화면을 채우는 달: 작은 구덩이와 밝은 줄기까지"""
    q=np.random.default_rng(seed);d0=np.hypot(x,y);x2=x+.075*(fbm(x,y,.085,.085,seed+11,4)-.5);y2=y+.075*(fbm(x,y,.085,.085,seed+12,4)-.5);v=moon_tex(x2,y2,seed);n=fbm(x2,y2,.060,.060,seed+9,4);v=v+.10*(n-.5)-.045*sm(.55,.60,n)+.035*sm(.42,.38,n);v=v-.07*sm(.50,.56,fbm(x2,y2,.17,.13,seed+14,4))*(d0>.45)
    for i in range(130):
        a,k=q.uniform(0,6.283),math.sqrt(q.random())*.96;cx,cy=math.cos(a)*k,math.sin(a)*k;r=q.choice([.016,.024,.036,.055],p=[.45,.30,.17,.08])*q.uniform(.8,1.25);sq=math.sqrt(max(.12,1-k*k));u=((x-cx)*math.cos(a)+(y-cy)*math.sin(a))/sq;w=-(x-cx)*math.sin(a)+(y-cy)*math.cos(a);d=np.hypot(u,w)/r;m=d<2.6;lt=(-(x-cx)*.5-(y-cy)*.85)/r;v=v+np.where(m,.052*np.exp(-((d-1)/.30)**2)*(1+.9*np.clip(-lt,-1,1))-.060*sm(1.,.5,d)*(1+.9*np.clip(lt,-1,1)),0)
    for cx,cy,r,n,L in ((-.12,.68,.060,17,1.1),(-.33,-.02,.042,13,.42),(-.58,-.08,.030,9,.28),(.26,.40,.026,8,.24)):
        t=np.arctan2(y-cy,x-cx);d=np.hypot(x-cx,y-cy);v=v+.10*np.exp(-d/L*2.2)*(d>r)*(np.abs(((t*n/6.283+fbm(d,t,.2,.5,seed+30,2)*.7)%1)-.5)<.13+.10*np.exp(-d/L*3))+.10*np.exp(-((d/r-1)/.35)**2)
    return v*(1-.05*d0**3)
MR=np.stack([hx(q) for q in '10214a 24407c 456aa8 7397c8 a4c0e2 cfe0f4 f0f7ff ffffff'.split()])
def moon(g,R_=57.,x0=CX,y0=CY):
    """물에 비친 달: 물결에 가장자리가 가로로 흩어진다"""
    q=g.box(x0-R_*2.2,y0-R_*2.2,x0+R_*2.2,y0+R_*2.2);s=(slice(q.y0,q.y1),slice(q.x0,q.x1));X,Y=np.floor(q.X)+.5,np.floor(q.Y)+.5;d=np.hypot(X-x0,Y-y0);wm=g.Z[s]<-8;gl=np.exp(-np.clip(d-R_,0,999)/19.);bt=np.tile(B4,(q.X.shape[0]//(4*S)+2,q.X.shape[1]//(4*S)+2));bt=np.kron(bt,np.ones((S,S)))[:q.X.shape[0],:q.X.shape[1]]+.5;st=np.floor(gl*7+bt)/7;g.E[s]+=C('2b5cb4')*.62*(st*wm)[...,None]
    r1=fbm(Y*0,Y,1,1.3,23,1)-.5;r2=fbm(X,Y,9,1.15,24,2)-.5;e=sm(.35,1.05,d/R_);dx=(r1*10+r2*9)*e;x,y=(X-x0+dx)/R_,(Y-y0)/R_;m=(np.hypot(x,y)<1)&~((r2>.17)&(e>.5)|(r2>.23)&(e>.12));v=np.clip((moon_tex(x,y)-.44)*1.45+.18+(r2<-.14)*.10,0,1);v=np.floor(v*7+.25+bt*.5)/7;i=np.clip((v*(len(MR)-1)).round().astype(int),0,len(MR)-1);g.E[s]=np.where((m&wm)[...,None],MR[i],g.E[s]).astype(np.float32)
def house(g,x,y,w,d,h,rh,seed,ang=0.,roof='6a4a72',wallc='8a6a52'):
    """위에서 본 집: 호수를 바라보는 벽과 두 쪽 지붕"""
    c=np.array([x,y],float);v=C0-c;v/=np.hypot(*v);ca,sa=math.cos(ang),math.sin(ang);e2=np.array([v[0]*ca-v[1]*sa,v[0]*sa+v[1]*ca]);e1=np.array([-e2[1],e2[0]]);zb=2.;q=np.random.default_rng(seed)
    P=lambda a,b,hh:up(c+e1*a*w/2+e2*b*d/2,hh);zz=lambda hh:zb+hh
    sh=g.poly([P(-1.05,-1.05,0),P(1.05,-1.05,0),P(1.05,1.12,0),P(-1.05,1.12,0)]);g.tint(sh,'10141c',.45)
    # 벽: 가운데를 향한 면과 옆면
    for (a0,b0),(a1,b1),n in (((-1,1),(1,1),e2),((1,1),(1,-1),e1),((-1,-1),(-1,1),-e1)):
        O,Q=P(a0,b0,h),P(a1,b1,h);O2,Q2=P(a0,b0,0),P(a1,b1,0);area=(Q-O)[0]*(O2-O)[1]-(Q-O)[1]*(O2-O)[0]
        vis=((C0-(c+n*10))@n)>0
        if not vis:continue
        front=n is e2;p=[O,Q,Q2,O2]
        if not front:g_=P(a0,0,h+rh);p=[O,g_,Q,Q2,O2]
        r=g.poly(p);a,b=para(r,O,Q-O,O2-O);A=C(wallc)*(.84+.22*(((b*4.)%1)>.18))[...,None]*(.92+.16*fbm(r.X,r.Y,3,3,seed+3,2))[...,None];g.put(r,A,(n[0]*.8,n[1]*.8,.45),zz(h*.5),1.-.35*np.clip(b,0,1),line=.8)
        L=np.hypot(*(Q-O))
        if front:
            for t,ww,k in ((.24,.17,0),(.50,.15,1),(.77,.17,0)):
                b0_,b1_=(.26,.70) if k==0 else (.22,1.0);r2=r.sub((np.abs(a-t)<ww/2+.022)&(b>b0_-.07)&(b<b1_+.05));g.put(r2,'3a2a28',(n[0]*.8,n[1]*.8,.45),zz(h*.5)+.4,1);on=q.random()<.8 if k==0 else False
                r2=r.sub((np.abs(a-t)<ww/2)&(b>b0_)&(b<b1_));g.put(r2,'5a3a28' if k else ('000000' if on else '2c3c5c'),(n[0]*.8,n[1]*.8,.45),zz(h*.5)+.6,1,emis=(C('ffca62')*np.where((np.abs(a-t)<.010)|(np.abs(b-(b0_+b1_)/2)<.045),.55,1.)[...,None]).astype(np.float32) if on else None)
                if on:m_=O+(Q-O)*t+(O2-O)*1.3;g.lit.append((m_[0]+n[0]*5,m_[1]+n[1]*5,None,C('ff9a3c')*1.05,20))
    # 지붕 두 쪽
    ov=1.16
    for s_ in (-1,1):
        R0,R1=P(-ov,0,h+rh),P(ov,0,h+rh);E0=P(-ov,s_*ov,h-1.2);n=(e2[0]*s_*.60,e2[1]*s_*.60,.78);tiles(g,R0,R1-R0,E0-R0,n,zz(h+rh*.5)+(1 if s_>0 else 0),roof,seed+(7 if s_>0 else 0),row=2.6,col=3.4,line=.9,worn='8a9ac0')
    r0,r1=P(-ov,0,h+rh),P(ov,0,h+rh);body(g,[(*r0,1.3,0,*r1,1.3,0)],zz(h+rh)+1,C(roof)*1.25,1.,line=.8)
    t=q.uniform(-.6,.6);p0,p1=P(t,-.35,h+rh*.6),P(t,-.35,h+rh+6);body(g,[(*p0,2.5,0,*p1,2.7,0)],zz(h+rh)+3,'7a5a54',1.,line=.9);k=g.box(p1[0]-2,p1[1]-2,p1[0]+2,p1[1]+2);g.put(k.sub(np.hypot(k.X-p1[0],k.Y-p1[1])<1.5),'181420',(0,0,1),zz(h+rh)+9,1);return tuple(p1)
def pine(g,x,y,R_,H,seed,z,cols):
    """위에서 본 침엽수: 층층이 뻗은 가지"""
    r=np.random.default_rng(seed);c0,c1,c2=map(C,cols);D=[];L=6;b=g.box(x-R_-2,y-R_-2,x+R_+2,y+R_+2);g.put(b.sub(np.hypot(b.X-x,b.Y-y)+1.6*np.sin(np.arctan2(b.Y-y,b.X-x)*9+seed)<R_*.92),c0*.6,(0,0,1),z,.5)
    for k in range(L):
        f=k/(L-1);p=up((x,y),H*f);rr=R_*(1-f)**.85+.8;n=int(9+rr*1.5);a=np.sort(r.uniform(0,6.283,n)+0);ln=rr*r.uniform(.75,1.1,n);t=np.clip(.20+.62*f-.24*np.cos(a-math.atan2(-.62,-.46)+math.pi)+r.normal(0,.10,n),0,1);col=np.where(t[:,None]<.5,c0+(c1-c0)*t[:,None]*2,c1+(c2-c1)*(t[:,None]*2-1));D.append(np.c_[p[0]+np.cos(a)*ln*.55,p[1]+np.sin(a)*ln*.55,ln*.52,np.full(n,1.15),a,np.cos(a)*.65,np.sin(a)*.65,np.full(n,.7),col,np.full(n,z+H*f*.8+.5),np.full(n,.65+.35*f),np.zeros(n),np.full(n,.5),np.full(n,.2),np.full(n,.4)])
    dabs(g,np.concatenate(D))
def leafy(g,x,y,R_,H,seed,z,cols):
    """위에서 본 잎나무"""
    r=np.random.default_rng(seed);p=up((x,y),H);cl=[(p[0]*.45+x*.55,p[1]*.45+y*.55,R_*.96,0)];n=r.integers(5,8);a0=r.uniform(0,6.28)
    for i in range(n):a=a0+i*6.283/n;cl.append((p[0]+math.cos(a)*R_*.52,p[1]+math.sin(a)*R_*.52,R_*r.uniform(.42,.56),3+r.uniform(0,2)))
    cl.append((p[0],p[1],R_*.55,7));crown(g,cl,seed,z,cols,leaf=(1.7,1.15),dens=.75,line=.4,thin=.15,flat=1.,core=.86)
def dock(g,a,l,w,seed,lamp=True):
    """물 위로 뻗은 나무 다리"""
    d=np.array([math.cos(a),math.sin(a)]);n=np.array([-d[1],d[0]]);p0=C0+d*(shore_r(a)+7);p1=p0-d*l;s=g.poly([p0+n*w/2+[2.5,3.5],p1+n*w/2+[2.5,3.5],p1-n*w/2+[2.5,3.5],p0-n*w/2+[2.5,3.5]]);b=(slice(s.y0,s.y1),slice(s.x0,s.x1));g.E[b]*=np.where(s.m&(g.Z[b]<-8),.45,1)[...,None]
    k=int(l/3.3)
    for i in range(k):q=p0-d*l*i/k;plank(g,q-n*w/2,n*w,-d*(l/k-.45),(0,0,1),1.,'a87a56',seed+i,line=.9,lite='c8a888',dark=.25)
    for i in range(0,k+1,3):
        for s_ in (-1,1):q=p0-d*l*min(i/k,1)+n*s_*w/2;body(g,[(*q,1.7,0,*(q+[-.4,-.6]),1.7,2)],3,'7a5842',1.,line=.9)
    if lamp:q=p1+n*w/2;lampost(g,*q)
    return p1
def lampost(g,x,y,R_=26,k=1.):
    p=up((x,y),6);body(g,[(x,y,1.1,0,*p,1.0,0)],5,'3a2c2c',1.,line=.8);r=g.box(p[0]-3,p[1]-3,p[0]+3,p[1]+3);d=np.hypot(r.X-p[0],r.Y-p[1]);g.put(r.sub(d<2.5),'000000',(0,0,1),14,1,emis=mixc('fff2b8','ff9a30',sm(.6,2.4,d)).astype(np.float32),line=.4);g.lit.append((x,y,None,C('ff9436')*1.25*k,R_))
def rowboat(g,x,y,a,l,seed,alb='8a5638'):
    """위에서 본 나룻배"""
    ca,sa=math.cos(a),math.sin(a);r=g.box(x-l,y-l,x+l,y+l);u=((r.X-x)*ca+(r.Y-y)*sa)/(l/2);v=(-(r.X-x)*sa+(r.Y-y)*ca)/(l*.20);b=1-np.abs(np.clip(u,-1,1))**2.6;m=(np.abs(u)<1)&(np.abs(v)<b);s=(slice(r.y0,r.y1),slice(r.x0,r.x1));u2=((r.X-2-x)*ca+(r.Y-2.6-y)*sa)/(l/2);v2=(-(r.X-2-x)*sa+(r.Y-2.6-y)*ca)/(l*.20);g.E[s]*=np.where((np.abs(u2)<1)&(np.abs(v2)<1-np.abs(np.clip(u2,-1,1))**2.6)&(g.Z[s]<-8),.45,1)[...,None]
    g.put(r.sub(m),alb,(v*(-sa)*.5,v*ca*.5,.8),2,1,line=.9);inn=m&(np.abs(v)<b-.30)&(np.abs(u)<.86);g.put(r.sub(inn),C(alb)*.50,(-v*(-sa)*.5,-v*ca*.5,.8),2.1,.8);st=inn&((np.abs(u-.30)<.10)|(np.abs(u+.34)<.10));g.put(r.sub(st),C(alb)*1.25,(0,0,1),2.6,1,line=.6)
def village():
    g=G(360,640);path=land(g);water(g);moon(g);q=np.random.default_rng(12);smoke=[]
    for i in range(46):       # 물가 바위
        a=q.uniform(0,6.283);r_=shore_r(a)+q.uniform(-3,5);s=q.uniform(1.8,5.2)*(1.25 if q.random()<.2 else .8);x,y=CX+math.cos(a)*r_,CY+math.sin(a)*r_;body(g,[(x-s*.4,y,s,0,x+s*.4,y+q.uniform(-1,1),s*.85,0)],0,cloth_c('8c8a90','626068',50+i,(5.,5.)),1.,lambda X,Y,h,i=i:1.6*fbm(X,Y,3,3,60+i,2),flat=.8,line=1.)
    for i in range(70):       # 갈대
        a=q.uniform(0,6.283);r_=shore_r(a)+q.uniform(0,4);x,y=CX+math.cos(a)*r_,CY+math.sin(a)*r_;n=7;an=q.uniform(0,6.283,n);dabs(g,np.c_[x+np.cos(an)*2,y+np.sin(an)*2,q.uniform(1.8,3.6,n),np.full(n,.65),an,np.cos(an)*.4,np.sin(an)*.4,np.full(n,.8),np.tile(C('6a8a48'),(n,1))*q.uniform(.7,1.2,n)[:,None],np.full(n,1.),np.ones(n),np.zeros(n),np.full(n,.3),np.full(n,.2),np.full(n,.3)])
    for a,l,w,s,lp in ((-2.02,40,10,3,1),(-.86,38,10,4,1),(2.10,38,10,5,1),(.72,42,11,6,1),(3.25,30,9,7,0)):dock(g,a,l,w,s*40,lp)
    for x,y,a,l,s in ((96,236,.5,26,1),(152,200,1.35,24,2),(236,200,.35,25,3),(290,262,2.2,24,4),(141,436,1.1,25,5),(246,430,-.25,26,6),(72,330,1.45,23,7)):rowboat(g,x,y,a,l,s,('9a5e3c','7a7466','a8483a')[s%3])
    H=[(-2.62,206,34,22,-.12),(-2.30,214,30,21,.15),(-1.98,226,32,22,0),(-1.72,212,28,20,-.2),(-1.40,212,31,21,.16),(-.80,222,32,22,.1),(-.50,214,30,21,-.16),(-.17,206,28,20,.1),(.20,205,30,21,-.1),(.52,212,32,22,.12),(.88,214,30,21,0),(1.18,205,28,20,.2),(1.72,204,33,22,-.1),(2.03,212,30,21,.16),(2.34,214,32,22,0),(2.66,208,28,20,-.18),(3.08,200,27,20,.1),(1.40,268,28,20,.3),(-1.55,268,28,20,-.3),(1.86,262,27,20,-.2)];used=[]
    RC=('8a4a48','6e6a7c','7a5a3e','5f7076','8a5a34')
    for i,(a,d,w,dp,t) in enumerate(H):
        x,y=CX+math.cos(a)*d,CY+math.sin(a)*d
        if -20<x<380 and -20<y<660:smoke.append(house(g,x,y,w,dp,13,9,300+i*11,t,RC[i%5],('a8886a','9a9aa0','8a6a54')[i%3]));used.append((x,y,w*.72))
    for i in range(17):
        a=i*6.283/17+.12;r_=165+5*math.sin(a*3+1)+(8 if i%2 else -9);x,y=CX+math.cos(a)*r_,CY+math.sin(a)*r_;lampost(g,x,y,25)
    pts=[]
    for i in range(6000):
        x,y=q.uniform(-10,370),q.uniform(-10,650);d=math.hypot(x-CX,y-CY);R_=q.uniform(8.5,14.5)
        if d<186+R_*.4:continue
        j,k=int(min(max(y,0),639)*S),int(min(max(x,0),359)*S)
        if path[j,k] or any((x-a)**2+(y-b)**2<(R_*.82+c)**2 for a,b,c in used) or any((x-a)**2+(y-b)**2<((R_+c)*.68)**2 for a,b,c in pts):continue
        if cv2.countNonZero(path[max(0,j-18):j+18,max(0,k-18):k+18].astype(np.uint8))>40:continue
        pts.append((x,y,R_))
    for x,y,R_ in sorted(pts,key=lambda p:-math.hypot(p[0]-CX,p[1]-CY)):
        d=math.hypot(x-CX,y-CY);s=abs(int(x*7+y*13))+9
        if (x*3.7+y*1.9)%1<.62 or d>300:pine(g,x,y,R_,9+R_*.45,s,3+(400-d)*.01,(('24504e','3f7a66','86ac78') if s%3 else ('28484e','46706e','8aa890')))
        else:leafy(g,x,y,R_*.86,11,s,3+(400-d)*.01,(('2c5244','568050','a0b060') if s%4 else ('5a3e4a','8c5a4c','bc8c58')))
    for i in range(60):   # 길가 풀꽃
        a=q.uniform(0,6.283);r_=q.choice([152,180])+q.uniform(-3,3);x,y=CX+math.cos(a)*r_,CY+math.sin(a)*r_;n=6;an=q.uniform(0,6.283,n);dabs(g,np.c_[x+np.cos(an)*1.8,y+np.sin(an)*1.8,np.full(n,1.8),np.full(n,.8),an,np.cos(an)*.4,np.sin(an)*.4,np.full(n,.8),np.tile(C('4f7a48'),(n,1)),np.full(n,-4.),np.ones(n),np.zeros(n),np.full(n,.3),np.full(n,.2),np.full(n,.3)])
    im=shade(g,NIGHT,shadow_len=30,jitter=.05,ka=1.12);X,Y=g.X,g.Y;vg=1-.30*sm(230,390,np.hypot((X-CX)*1.15,Y-CY));im=im*vg[...,None];return out(im,None,150,Z=np.where(g.Z<-8,-9,g.Z),step=3.6,a=.5,dk=.45),g,smoke
def clouds(w=440,h=720):
    """연구원과 마을 사이에 뜬 밤구름(위에서 본 모습). 가장자리에만 걸친다"""
    Y,X=np.mgrid[0:h,0:w].astype(np.float32);x0,y0=w/2+4,h/2+2;wx=X+26*(fbm(X,Y,60,44,81,3)-.5)*2;wy=Y+18*(fbm(X,Y,60,44,82,3)-.5)*2;f=fbm(wx,wy,74,40,83,5,.55);d=np.hypot((X-x0)*1.18,(Y-y0)*.86);H=f+.30*sm(190,330,d)-.46*sm(250,150,d)-.10;m=H-.56;gy,gx=np.gradient(cv2.GaussianBlur(H,(0,0),2.2));b=np.tile(B4,(h//4+1,w//4+1))[:h,:w]
    l=np.clip(.46+(gx*.62+gy*.72)*15+m*1.1,0,1);rp=np.stack([hx(c) for c in '26355f 36497c 4c639c 6d86bc 93abd8 c2d4f2'.split()]);i=np.clip(np.floor(l*6+b*.9),0,5).astype(int);a=np.clip(m*9,0,1);on=(a*4.2+b*.9)>1.;im=np.zeros((h,w,4),np.uint8);im[...,:3]=(rp[i]*255).astype(np.uint8);im[...,3]=np.where(on,np.where(a>.55,226,150),0);return im
if __name__=='__main__':
    import time;t=time.time();im,g,sm_=village();write(im,'cut3/img/lake.png');c=clouds();write(c,'cut3/img/clouds.png');im2=Image.fromarray(im).copy();im2.alpha_composite(Image.fromarray(c),(0,0),(40,40,400,680));print(time.time()-t,[(int(a),int(b)) for a,b in sm_]);show([im,im2,Image.open(HERE.parents[1]/'intro-cutscene/cut3/proj/img/c.png').convert('RGBA')],'/tmp/z/lake.png',2)
