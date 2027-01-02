from core import *
from spec import *
from swim import at
STEEL=hx('0e1420 1e2a3c 364a60 587289 86a3b6 bcd3de f2fbff');DARKM=hx('0a0d16 141b29 222d3f 34435a 4c5f78 6c819a 93a8bc')
ORG=hx('3a1408 74280c b8480e ec7a1c ffae3c ffdc84 fff6d8');YEL=hx('3a2608 7a5008 c08a0c f0bc1c ffdc4a fff09a fffce0');RED=hx('300a14 64101e a01c28 d83838 ff6a50 ffae90 fff0e0')
CY=[np.array(c,float) for c in((10,70,110),(30,170,220),(110,240,255),(235,255,255))];PK=[np.array(c,float) for c in((110,10,70),(230,30,130),(255,120,190),(255,235,245))];GR=[np.array(c,float) for c in((20,90,40),(60,210,90),(150,255,140),(240,255,230))]
def chrome(v):
    """배의 옆면처럼 v(-1 등 ~ 1 배)에 따라 하늘·지평선·바닥이 비치는 금속"""
    return np.interp(v,[-1,-.86,-.62,-.44,-.2,.02,.1,.34,.62,.84,1],[.34,.62,.95,.84,.62,.44,.16,.24,.4,.5,.2])
def shell(c,ft,fb,x0,x1,ramp,sh=0.,clip=None,tex=None,gap=True):
    X,Y=c.X,c.Y;t,b=ft(np.clip(X,x0-3,x1+3)),fb(np.clip(X,x0-3,x1+3));m=(X>=x0+np.sin(0)*0)&(X<=x1)&(Y>t)&(Y<b);v=np.clip((Y-(t+b)/2)/np.maximum((b-t)/2,.1),-1,1)
    if clip is not None:m&=clip(X,Y,v)
    return c.put(m,chrome(v)+sh,ramp,True,.5),v
def rivets(c,P,hi=STEEL[6],lo=STEEL[1]):
    for x,y in P:c.dot(x,y,hi);c.dot(x,y+1,lo)
def blade(c,P,ramp,rays=0,base=None,bias=0.,glow=None):
    """판 지느러미: 앞 날은 밝고 안쪽은 어둡게, 접히는 금"""
    m=c.poly(P);P=np.array(P,float);L=P[:,0].min(),P[:,0].max();t=(c.X-L[0])/(L[1]-L[0]+.1);c.put(m,c.dome(m,1.6)*.75-.12+(1-t)*.28,ramp,True,.5,bias)
    return m
def mtail(c,T,ramp,glow):
    b,u,n,l=[np.array(T[k],float) for k in('b','u','n','l')]
    for e,s in((u,-1),(l,1)):
        d=e-b;P=[b+(0,s*1.2),b+d*.45+(-2.6,0),e+(-1.,0),e+(.8,-s*1.5),b+d*.55+(3.6,-s*.5),n+(1.,s*.6),b+(3,s*.3)];blade(c,P,ramp,bias=.06 if s<0 else -.1)
        for q in(.34,.58,.8):a=b+d*q+(-1.5,0);c.line([a,a+np.array([4.6-3*q,-s*1.6])],ramp[1])
        c.line([b+d*.2+(1.6,0),b+d*.9+(.6,0)],glow[2],em=glow[1],only=c.a)
    c.blob([b+(-3,-3),b+(1,-3.4),b+(3.4,-1.6),b+(3.4,1.6),b+(1,3.4),b+(-3,3)],2.2,DARKM);c.stroke([b+(-.6,-3.3),b+(-.6,3.3)],.8,.8,STEEL,edge=False);c.dot(*(b+(2,0)),glow[2],em=glow[1]);c.dot(*(b+(1,0)),glow[3],em=glow[1])
def mfin(c,f,ramp,glow,bias=0.):
    b0,b1,t=[np.array(f[k],float) for k in('b0','b1','t')];mid=(b0+b1)/2;ax=t-mid
    w=np.hypot(*(b1-b0));L=np.hypot(*ax);nn=np.array([-ax[1],ax[0]])/L;nn=nn if nn@(b1-b0)>0 else -nn;f_=max(0,min(1,(L/w-1.9)))*2.6
    P=[b0-nn*f_*.6,b0+(t-b0)*.5-nn*f_*1.1+np.array([-.8,0]),t,t+(b1-t)*.18+ax*.02,b1+(t-b1)*.42+nn*f_*1.3,b1+nn*f_*.4];blade(c,P,ramp,bias=bias)
    for q in np.linspace(.28,.74,3 if np.hypot(*ax)>11 else 1):a=b0+(t-b0)*q;e=b1+(t-b1)*min(.95,q*1.02);c.line([a,e],ramp[1]);
    c.line([mid+ax*.12,mid+ax*.78],glow[1],em=glow[0]);c.stroke([b0,b1],1.3,1.3,DARKM)
def lens(c,x,y,r,glow,ramp=STEEL):
    an=np.linspace(0,2*np.pi,40);c.blob(np.c_[x+(r+1.5)*np.cos(an),y+(r+1.5)*np.sin(an)],1.6,ramp,sm=False);xx,yy=c.cx,c.cy;d=np.hypot(xx-x,yy-y)
    for q,k in((r+.35,None),(r*.82,0),(r*.58,1),(r*.34,2)):
        m=(d<q)&c.a;c.rgb[m]=DK if k is None else glow[k];c.em[m]=0 if k is None else glow[1]
    c.dot(x-1,y-1,glow[3],em=glow[1])
DK=np.array([10,8,16.])
def gear(c,x,y,r,ramp,n=8,ph=0.):
    an=np.linspace(0,2*np.pi,n*8,endpoint=False);R=r+.95*np.sign(np.sin(an*n+ph+(1 if r>3 else -1)*c.f/16*2*np.pi));c.put(c.poly(np.c_[x+R*np.cos(an),y+R*np.sin(an)]),np.clip(.72-((c.X-x)*.5+(c.Y-y)*.7)/r*.32,0,1),ramp,True,.5)
    xx,yy=c.cx,c.cy;d=np.hypot(xx-x,yy-y);m=(d<r*.34);c.rgb[m&c.a]=DK
def window(c,P,pipes=True):
    m=c.down(c.poly(smooth(P,60,True)).astype(float))>.5;m&=c.a;c.rgb[m]=(14,12,22);e=nd.binary_dilation(m)&~m&c.a;c.rgb[e]=STEEL[1];lo=nd.shift(m,(1,0),order=0)&~m&c.a;c.rgb[lo]=STEEL[5];return m
def inside(c,m,f):
    """창 안에만 그린다"""
    q=Cv(c.w,c.h,c.inv,c.f);q.a[:]=True;q.rgb[:]=(14,12,22);f(q);c.rgb[m]=q.rgb[m];c.em[m]=q.em[m]
def seam(c,x,ft,fb,col,em=None,bow=1.6,a=-.96,b=.96):
    y0,y1=ft(x),fb(x);P=[(x+bow*(1-(v*v)),(y0+y1)/2+v*(y1-y0)/2) for v in np.linspace(a,b,24)];c.line(P,col,em,only=c.a);return P
def mbody(s,c,ramp,acc,glow,plates,bands=()):
    T,B=np.array(s['top'],float),np.array(s['bot'],float);ft,fb=PchipInterpolator(*T.T),PchipInterpolator(*B.T);limbs(c,s,acc,glow)
    xs=[T[0,0]]+list(plates)+[T[-1,0]]
    for i in range(len(xs)-2,-1,-1):
        k=i in bands;g=.0 if i%2 else -.05;g1=i*.0
        ftp=(lambda x,e=(1.1 if 0<i<len(xs)-2 and i%2==0 else 0):ft(x)-e*.5);fbp=(lambda x,e=(1.1 if 0<i<len(xs)-2 and i%2==0 else 0):fb(x)+e*.5)
        bow=2.;cl=lambda X,Y,v,x1=xs[i+1],x0=xs[i],last=i==len(xs)-2,first=i==0:(last|(X<x1+bow*(1-v*v)-.6))&(first|(X>x0+bow*(1-v*v)-.6))
        shell(c,ftp,fbp,xs[i]-1 if i else xs[i],xs[i+1]+3,acc if k else ramp,g,cl)
    return c,ft,fb
def shark(c):
    c,ft,fb=mbody(SH,c,STEEL,STEEL,CY,[41,52,63,74,83])
    for x in(53.5,64.5,75.5):seam(c,x,ft,fb,CY[2],CY[1],2,-.8,.8)
    rivets(c,[(44,29),(50,29),(56,30),(61,31),(67,32),(71,33),(44,48),(50,48),(57,47),(61,46),(67,44),(71,43)])
    m=window(c,[(44.5,33.5),(51.5,33.5),(53,38),(51.5,43),(45,43),(43.5,38)])
    def g(q):gear(q,50.5,36,4.,ORG,8);gear(q,45.6,41,2.8,STEEL,7,1.)
    inside(c,m,g)
    for i in range(3):c.line([(36+i*2.2,31),(35.2+i*2.2,36),(36+i*2.2,41)],DK);c.line([(37+i*2.2,31),(36.2+i*2.2,36),(37+i*2.2,41)],CY[1],em=CY[0])
    # 턱: 따로 움직이는 쇠 턱과 톱니 이
    c.blob([(15,41),(24,42),(34,41),(38,43),(33,48),(24,49),(18,46)],2,np.repeat(DK[None],7,0))
    c.blob([(18,47),(24,48.4),(31,47.4),(37,42.4),(40,43),(38.5,48.4),(31,52.2),(24,51.6),(19.6,49.6)],2.2,STEEL,bias=-.08)
    W=np.full(c.X.shape,1.)
    for i in range(7):x=16.8+i*2.9;y=41.9+.5*np.sin(i/6*np.pi);c.put(c.poly([(x-1.4,y),(x+.1,y+3.6),(x+1.4,y)]),W*.97,STEEL,False,.42)
    for i in range(5):x=21+i*2.9;y=48.2-.9*(i>2)-.9*(i>3);c.put(c.poly([(x-1.3,y),(x+.2,y-2.9),(x+1.3,y)]),W*.84,STEEL,False,.42)
    gear(c,38.2,43.6,2.1,ORG,7);rivets(c,[(24,49),(29,49.6),(34,47.6)]);c.line([(14,31.4),(21,29.4),(33,28.6)],STEEL[1]);rivets(c,[(18,32),(24,30.6),(30,30)]);lens(c,26,35.6,3.1,PK,STEEL);mfin(c,SH['fins'][1],STEEL,CY);return c
def tuna(c):
    c,ft,fb=mbody(TU,c,STEEL,ORG,CY,[35,46,58,70,82],bands=(2,))
    for b,t,r in TU['cry']:coil(c,b,t,r)
    seam(c,71,ft,fb,CY[2],CY[1],2,-.8,.8);seam(c,83,ft,fb,CY[2],CY[1],1.4,-.7,.7);rivets(c,[(38,31),(43,30),(38,51),(43,52),(61,31),(67,34),(61,51),(67,49),(74,36),(79,38),(74,46),(79,45)])
    for i in range(5):c.line([(48+i*2.2,46),(46.6+i*2.2,50)],DK)
    m=window(c,[(38,36),(44.5,35.5),(46,41),(44,46.5),(38.5,46),(37,41)])
    def g(q):
        gear(q,42.,41,3.6,YEL,8);q.line([(37,37),(46,37)],RED[3]);q.line([(37,45),(46,45)],CY[1],em=CY[0])
    inside(c,m,g);c.line([(9,42.4),(15,43.4),(23,42.6),(25,41)],DK);c.line([(9,43.4),(15,44.4),(23,43.6)],STEEL[5])
    for x in range(11,23,3):c.dot(x,43,YEL[4]);
    P=seam(c,30,ft,fb,DK,None,3);c.line([(p[0]+1,p[1]) for p in P],STEEL[5],only=c.a);rivets(c,[(15,37.6),(27,30.6),(28,50),(20,48.6)]);lens(c,21.6,37,3,CY,ORG);return c
def coil(c,b,t,r):
    """수정 자리에 꽂힌 발전 기둥"""
    b,t=np.array(b,float),np.array(t,float);d=t-b;L=np.hypot(*d);u=d/L;n=np.array([-u[1],u[0]]);c.stroke([b,b+u*(L-2.6)],r*.72,r*.72,DARKM,edge=True)
    for q in np.arange(2.4,L-3,2.6):p=b+u*q;c.stroke([p-n*r*.78,p+n*r*.78],.75,.75,STEEL,edge=False)
    p=b+u*(L-2.4);c.stroke([p-u*.6,p+u*1.6],r*.62,r*.3,hx('0a466e 1e8cc8 46c8f0 8cf0ff d2fcff ffffff'),em=CY[1],bias=.15);return
def puffer(c):
    cx,cy=PU['c'];rx,ry=PU['r'];mtail(c,PU['tail'],RED,CY)
    for a in np.deg2rad([-152,-128,-104,-80,-56,-32,150,126,102,78,54,30]):
        u=np.array([np.cos(a),np.sin(a)]);p=np.array([cx,cy])+u*[rx-.5,ry-.5];n=u/np.array([rx,ry]);n/=np.hypot(*n);k=np.array([-n[1],n[0]]);m=c.poly([p+k*2.4,p+n*12.5,p-k*2.4]);c.put(m,np.clip(.5-((c.X-p[0])*k[0]+(c.Y-p[1])*k[1])*(.17 if k[1]>0 or k[0]>0 else -.17)*1.,.1,1),STEEL,True,.5);c.stroke([p-k*2.7+n*.4,p+k*2.7+n*.4],1.5,1.5,DARKM);tp=p+n*11;c.dot(*tp,RED[5]);c.dot(*(p+n*10),RED[3])
    m=((c.X-cx)/rx)**2+((c.Y-cy)/ry)**2<1;v=(c.Y-cy)/ry;h=(c.X-cx)/rx;nz=np.sqrt(np.maximum(0,1-v*v-h*h));sh=chrome(np.clip(v/np.maximum(.45,np.sqrt(np.maximum(0,1-h*h))),-1,1))*.72+np.clip(h*L0[0]+v*L0[1]+nz*L0[2],0,1)*.3;yel=np.abs(v+.0*h)<2
    c.put(m,sh+.03,YEL,True,.5)
    fl=lambda f:[(cx+f*rx+np.cos(t)*(6*(.35+f)),cy+np.sqrt(1-f*f)*ry*.97*np.sin(t)) for t in np.linspace(-np.pi/2,np.pi/2,50)]
    b=(c.X>np.interp(c.Y,[q[1] for q in fl(.2)],[q[0] for q in fl(.2)]))&(c.X<np.interp(c.Y,[q[1] for q in fl(.52)],[q[0] for q in fl(.52)]))&m
    st=((c.X+c.Y)%7)<3.5;c.put(b&st,sh*.55,DARKM,False,.5)
    for f in(.2,.52,-.3):c.line(fl(f),YEL[0],only=c.a);c.line([(x-1,y) for x,y in fl(f)],YEL[5],only=c.a) if f<0 else None
    rivets(c,[(cx+f*rx+np.cos(t)*(6*(.35+f))+2,cy+np.sqrt(1-f*f)*ry*.97*np.sin(t)) for f in(-.3,) for t in np.linspace(-1.1,1.1,6)]+[(70,40),(73,46),(73,60),(70,66)],YEL[6],YEL[1])
    w=window(c,[(41,43),(50,42),(52.4,50),(51.6,61),(42,62),(39.6,53)])
    def g(q):gear(q,47.5,49,4.6,STEEL,9);gear(q,42.6,57.6,3.4,RED,8,.8);q.line([(50,56),(50,63)],CY[2],em=CY[1]);q.line([(51,56),(51,63)],CY[1],em=CY[0])
    inside(c,w,g);c.blob([(11.5,53),(16,50.6),(20,52.6),(20.4,56.6),(18,59.8),(12,59)],2,RED);c.line([(11,56),(19,56)],DK)
    lens(c,26.4,48,4.6,CY,STEEL);c.line([(20,42),(24,39.4),(30,39.6)],YEL[0]);return c

BLU=hx('0a1030 14245c 1c4494 2f74cc 5aa8ee a0d8ff f0fbff');TEA=hx('06201e 0c3e3c 14665e 1f9a88 46ccb0 94f0d4 f0fff8');GRN=hx('12200c 243a14 3e5c20 5e8430 8cb04a c4dc84 f8ffe0');VIO=hx('180c30 2e1858 4c2c8c 7448bc a078e0 d0b4fc faf4ff');WHT=hx('1c2230 424c60 76849a a8b6c8 d2dce8 eef4fa ffffff');GLD=hx('2c1606 5a320a 965c10 cc9020 f0c048 ffe898 fffbe8');NAV=hx('080c1c 10182e 1c2a4a 30446c 52688e 88a0bc d0e4f0');COP=hx('26100c 4e2014 80381e b05a30 d88850 f4bc8c ffeede')
LEM=[np.array(c,float) for c in((110,60,0),(240,160,20),(255,226,100),(255,252,224))];VT=[np.array(c,float) for c in((60,20,130),(140,70,250),(196,150,255),(248,240,255))]
PNL=hx('04101e 08203c 0e3a68 165e9c 2e90d0 74ccf4 e8fbff')
def limbs(c,s,acc,glow):
    for j,P in enumerate(s.get('whip',[])):cable(c,P,glow,j)
    for j,(q,T_) in enumerate(s.get('stems',[])):
        g=glow if j==0 else PK;mtail(c,T_,acc if j==0 else VIO,g);q=smooth(q,24);c.stroke(q,1.7,1.5,DARKM)
        for i in range(1,24,4):c.stroke([q[i],q[i]+np.array([.2,.1])],2.1,2.1,STEEL,edge=False)
    if s.get('tail'):(mfan if s.get('tfan') else mtail)(c,s['tail'],acc,glow)
    for f in s.get('low',[]):limb(c,f,acc,glow,-.06)
    if s is SH:fs=[s['fins'][0]]+s['fins'][2:]
    elif s is TU:fs=s['fins'][:3]
    else:fs=s['fins']
    for f in fs:limb(c,f,acc,glow,-.08 if f['t'][1]>f['b0'][1] else 0)
    for a,b in s.get('spikes',[]):spike(c,a,b,acc,glow)
    for a,b in s.get('horn',[]):
        a,b=np.array(a,float),np.array(b,float);c.stroke([a+(a-b)*.1,b],1.5,.7,DARKM)
        for q in(.3,.55,.8):p=a+(b-a)*q;c.stroke([p+(-1.3,0),p+(1.3,0)],.6,ramp=STEEL,edge=False)
        c.stroke([b+(0,.6),b+(0,1.2)],1.9,ramp=ORG);on=c.f%8<5;c.dot(b[0],b[1]+1,(LEM if on else RED)[3] if on else RED[3],em=LEM[1])
def cable(c,P,glow,j=0):
    P=smooth(P,64);c.stroke(P,1.25,1.05,DARKM)
    for i in range(64):
        if (i-c.f*2-j*5)%16<5 and 2<i<61:c.dot(*P[i],glow[2 if (i-c.f*2-j*5)%16 in(2,3) else 1],em=glow[1])
    e=P[-1];c.stroke([e,e+(.3,.3)],2.,1.9,STEEL);c.dot(*e,glow[3],em=glow[1])
def spike(c,a,b,ramp,glow):
    a,b=np.array(a,float),np.array(b,float);d=b-a;L=np.hypot(*d);n=np.array([-d[1],d[0]])/L;w=min(2.5,1.2+L*.1);a=a-d/L*2;c.put(c.poly([a-n*w,b-n*.5,b+n*.5,a+n*w]),np.clip(.55-((c.X-a[0])*n[0]+(c.Y-a[1])*n[1])*.22*np.sign(n[0]+n[1]*.3),0,1),ramp,True,.42)
    if L>7:c.line([a+d*.35,a+d*.8],glow[1],em=glow[0],only=c.a);c.dot(*(a+d*.97),glow[2],em=glow[1])
def mfan(c,T,ramp,glow):
    b,u,n,l=[np.array(T[k],float) for k in('b','u','n','l')];E=smooth([u,(u+n)/2+np.array([3.2,0]),n,(l+n)/2+np.array([3.2,0]),l],71)
    for i in(0,6,1,5,2,4,3):
        e0,e1=E[i*10],E[min(70,i*10+12)];d=(e0+e1)/2-b;blade(c,[b+(0,(i-3)*.9-1),b+d*.5+(-.3,-1.4),e0,e1,b+d*.5+(.3,1.8),b+(0,(i-3)*.9+1)],ramp,bias=.1-.03*i);c.line([b+d*.35,b+d*.86],glow[1],em=glow[0],only=c.a)
    an=np.linspace(0,2*np.pi,20);c.blob(np.c_[b[0]+3.6*np.cos(an),b[1]+5*np.sin(an)],2.4,DARKM,sm=False);c.dot(*(b+(1,0)),glow[3],em=glow[1]);c.dot(*(b+(0,0)),glow[2],em=glow[1])
def limb(c,f,ramp,glow,bias=0.):
    b0,b1,t=[np.array(f[k],float) for k in('b0','b1','t')]
    if f.get('wing'):
        d=t-(b0+b1)/2;L=np.hypot(*d);nn=np.array([-d[1],d[0]])/L;nn=nn if nn[0]>0 else -nn;w=np.hypot(*(b1-b0));P=[b0,b0+(t-b0)*.45-nn*L*.045,t-nn*.3,t+nn*1.5,b1+(t-b1)*.5+nn*L*.07,b1]
        blade(c,P,ramp,bias=.05+bias);lead=lambda q:(b0+(t-b0)*q)-nn*L*.045*np.sin(np.pi*min(1,q*1.1))
        if f.get('wing')==1 and ramp is PNL:pass
        for q in np.arange(.2,.93,.13 if L>40 else .18):a=lead(q);e=b1+(t-b1)*q+nn*L*.07*np.sin(np.pi*q);c.line([a,e],ramp[1],only=c.a)
        k=(c.f/16*1.5)%1;S=[lead(q)+nn*min(2.6,w*.28) for q in np.linspace(.08,.94,40)];c.line(S,glow[1],em=glow[0],only=c.a)
        for i,p in enumerate(S):
            if (i-c.f*2.5)%20<4:c.dot(*p,glow[3],em=glow[1])
        c.stroke([lead(0),lead(.3),lead(.62)],1.25,.9,STEEL);c.stroke([b0,b1],1.9,1.9,DARKM);c.dot(*((b0+b1)/2),STEEL[6]);return
    if f.get('sail'):
        P=np.array(f['sail'],float);blade(c,P,ramp,bias=-.05);top=smooth(P[1:-1],60)
        for i in range(8):a=b0+(b1-b0)*(.04+.92*i/7);e=top[int(3+i/7*55)];c.stroke([a,a+(e-a)*1.02],.85,.6,STEEL,edge=False);g=a+(e-a)*.5+(2,0);c.line([a+(e-a)*.2+(2,0),a+(e-a)*.75+(2,0)],glow[2 if (i+c.f//2)%8<3 else 1],em=glow[0],only=c.a)
        c.stroke([b0,b1],1.3,1.3,DARKM);return
    if f.get('ridge'):
        n=f['n']
        for i in range(n):
            u=(i+.2)/n;a=b0+(b1-b0)*u;h=(t-(b0+b1)/2)[1];q=np.sin(np.pi*min(1,u*.9+.1))**.7;w=(b1-b0)[0]/n
            blade(c,[a+(0,-np.sign(h)*3),a+(1.2,h*(.4+.7*q)),a+(w*.95+2.,h*(.3+.55*q)),a+(w+.6,-np.sign(h)*3)],ramp,bias=.1*(i%2)+bias)
        return
    mfin(c,f,ramp,glow,bias)
# 종마다: 몸 색, 덧댄 색, 빛, 어두운 띠, 창 안의 색
MC={0:(BLU,BLU,CY,()),1:(NAV,ORG,CY,(2,)),2:(WHT,PNL,CY,()),3:(GRN,DARKM,LEM,(2,)),5:(TEA,ORG,LEM,(1,)),6:(VIO,GLD,LEM,()),7:(WHT,STEEL,CY,()),8:(NAV,GLD,CY,()),9:(BLU,WHT,PK,()),10:(DARKM,RED,PK,()),11:(VIO,COP,PK,(2,)),13:(STEEL,PNL,VT,()),15:(DARKM,VIO,LEM,()),16:(YEL,BLU,CY,(3,)),17:(BLU,VIO,CY,()),19:(DARKM,RED,CY,(2,))}
def common(c,k):
    s=at(k,c.f);ramp,acc,glow,bands=MC[k];h=s['head'];xe=s['top'][-1][0];n=4 if xe-h>50 else 3
    if k==10:n=8
    pl=[h+2]+[h+2+(xe-h-2)*(i+1)/(n+1)*1. for i in range(n)];c,ft,fb=mbody(s,c,ramp,acc,glow,pl,bands);H=lambda x:fb(x)-ft(x);ml=lambda x:(ft(x)+fb(x))/2
    for b,t_,r_ in s.get('cry',[]):coil(c,b,t_,r_)
    for i,x in enumerate(pl[2 if k!=10 else 1:]):
        if H(x)>6:on=(c.f//2-i)%8<3;seam(c,x+1.5,ft,fb,glow[3 if on and k==10 else 2],glow[1],2,-.78,.78)
    for i,x in enumerate(pl[1:]):
        if H(x)>11 and k not in(8,):rivets(c,[(x-1.6,ft(x)+2.6),(x-1.6,fb(x)-3)],ramp[6],ramp[1])
    ex,ey,er=s['eye'];mx,my,qx,qy=s['mouth'];x0=s['top'][0][0];jy=lambda x:my+(qy-my)*np.clip((x-mx)/(qx-mx),0,1.3)
    # 쇠 턱
    X=np.linspace(mx+1,h-4,6);J=[(x,jy(x)+.7) for x in X]+[(h-2.5,jy(h-4)+(fb(h-2.5)-jy(h-4))*.5)]+[(x,fb(x)-.1) for x in X[::-1]];c.blob(J,2.4,acc if acc is not PNL else DARKM,sm=False,bias=-.04);c.line([(x,jy(x)) for x in np.linspace(mx-.5,qx,12)],DK,only=c.a);c.line([(x,jy(x)+1) for x in np.linspace(mx+1,qx-1,12)],STEEL[5],only=c.a)
    if qx-mx>12:
        W=np.ones(c.X.shape)
        for i in range(int((qx-mx)/2.7)):x=mx+2+i*2.7;c.put(c.poly([(x-1.3,jy(x)-.6),(x+.1,jy(x)+2.6),(x+1.3,jy(x)-.6)]),W*.97,STEEL,False,.42)
    gear(c,min(qx+1.6,h-4.5),jy(qx)+.9,1.9 if H(h)<24 else 2.4,ORG if acc is not ORG else YEL,7)
    P=seam(c,h-.4,ft,fb,DK,None,2.6);c.line([(p[0]+1,p[1]) for p in P],ramp[5],only=c.a);lens(c,ex,ey,er-.35 if er<3.6 else er-.4,glow if k not in(8,13) else ORGL,STEEL if ramp is not STEEL else GLD)
    a=ex+1;c.line([(a-3,ft(a-3)+2),(a+3,ft(a+3)+2)],ramp[1],only=c.a)
    TRAIT.get(k,lambda *_:None)(c,s,ft,fb,pl,glow,ramp)
    if s.get('pec'):mfin(c,s['pec'],acc,glow)
    for i,(x,y,a,b) in enumerate(s.get('rings',[])):hoop(c,x,y,a,b,glow,i)
    return c
ORGL=[np.array(c,float) for c in((110,30,0),(240,90,10),(255,180,60),(255,246,210))]
def hoop(c,x,y,a,b,glow,i):
    u=np.linspace(0,2*np.pi,50);P=np.c_[x+a*np.cos(u),y+b*np.sin(u)];c.stroke(P[12:38],1.35,1.35,RED);c.line(P[14:36],RED[5],only=c.a)
    for j in range(13,37):
        if (j*2+c.f*3+i*12)%24<5:c.dot(*P[j],glow[3],em=glow[1])
def vents(c,x,y,n,w=2.2,h=4):
    for i in range(n):c.line([(x+i*w,y),(x-1.2+i*w,y+h)],DK,only=c.a);c.line([(x+1+i*w,y),(x-.2+i*w,y+h)],STEEL[5],only=c.a)
def gears(c,x,y,w,h,A=ORG,B=STEEL,g=CY):
    m=window(c,[(x-w,y-h*.9),(x+w*.8,y-h),(x+w,y),(x+w*.7,y+h),(x-w,y+h),(x-w*1.15,y)])
    def f(q):gear(q,x+w*.32,y-h*.25,min(w,h)*.62,A,8);gear(q,x-w*.55,y+h*.42,min(w,h)*.45,B,7,1.);q.line([(x+w*.5,y+h*.6),(x+w,y+h*.6)],g[2],em=g[1])
    inside(c,m,f)
def jag(c,s,ft,fb,pl,glow,ramp):       # 갈라진 금은 전선으로
    for P in([(36,25),(38,31),(42,34),(47,33.4)],[(47,33.4),(49,38),(50,42)],[(47,33.4),(58,33),(61,38)],[(58,33),(70,32.6)]):c.line(P,glow[1],em=glow[0],only=c.a);c.dot(*P[-1],glow[3],em=glow[1])
    P=smooth([(36,25),(38,31),(42,34),(47,33.4),(58,33),(70,32.6)],32)
    for i in range(3):c.dot(*P[(c.f*2+i)%32],glow[3],em=glow[1])
def tube(c,s,ft,fb,pl,glow,ramp):       # 몸을 가로지르는 빛 대롱
    P=[(x,ft(x)+(fb(x)-ft(x))*.5) for x in np.linspace(36,86,50)];c.stroke(P,1.9,1.1,PNL,edge=False)
    for i in range(50):c.dot(*P[i],glow[3 if (i-c.f*3)%24<8 else 2],em=glow[1])
    for x in(44,54,64,74):c.stroke([(x,ft(x)+(fb(x)-ft(x))*.3),(x,ft(x)+(fb(x)-ft(x))*.7)],.8,ramp=STEEL,edge=False)
def glass(c,s,ft,fb,pl,glow,ramp):      # 방어의 방패 판
    for i,((x,y),(a,b),k) in enumerate(s['plate']):
        P=[(x-a-b*.0+b*k,y-b),(x+a+b*k,y-b),(x+a*1.05,y),(x+a-b*k,y+b),(x-a-b*k,y+b),(x-a*1.05,y)];c.blob([(x+(p-x)*1.18,y+(q-y)*1.14) for p,q in P],1.6,GLD,sm=False);c.blob(P,3.2,hx('08304c 0c5a80 1490b4 24c8d8 78f0ec d8fffc ffffff'),sm=False,bias=-.05)
        q=(c.f*1.6+i*5)%16-4
        if abs(q)<a+2:c.line([(x+q+b*k-.5,y-b*.8),(x+q-b*k-3,y+b*.8)],CY[3],em=CY[1],only=c.near(x,y)<b)
def bolt(c,s,ft,fb,pl,glow,ramp):       # 번개 이빨 무늬
    P=[];x=47.;i=0
    while x<103:P.append((x,ft(x)+(fb(x)-ft(x))*(.40 if i%2 else .62)));x+=3.6;i+=1
    L=c.cx*0;Q=np.array(P+[(P[-1][0],140),(P[0][0],140)]);m=c.down(c.poly(Q).astype(float))>.5;m&=c.a&(c.cy<fb(np.clip(c.cx,47,103))-.5)&(c.cy>ft(np.clip(c.cx,47,103)));v=(c.cy-P[0][1])/12;c.rgb[m]=DARKM[np.clip((3.6-v*2.).round(),1,5).astype(int)][m];c.line(P,glow[1],em=glow[0],only=c.a);n=len(P)
    for j in range(3):c.line([P[(c.f+j*5)%(n-1)],P[(c.f+j*5)%(n-1)+1]],glow[3],em=glow[1],only=c.a)
def eclipse(c,s,ft,fb,pl,glow,ramp):    # 달이 가려지는 빛 고리
    x,y=52,65;an=np.linspace(0,2*np.pi,60);c.blob(np.c_[x+19*np.cos(an),y+19.5*np.sin(an)],3,VIO,sm=False,bias=-.1);c.blob(np.c_[x+15.6*np.cos(an),y+16*np.sin(an)],2.,GLD,sm=False);c.blob(np.c_[x+13.2*np.cos(an),y+13.6*np.sin(an)],9,hx('06040e 0c0a1c 16122c 221c40 342c5a 4c4278 6a5e98'),sm=False)
    u=c.f/16*2*np.pi;r=c.near(x,y);g=np.arctan2(c.cy-y,c.cx-x);m=(r<15.4)&(r>12.6)&c.a;d=np.abs((g-u+np.pi)%(2*np.pi)-np.pi);c.rgb[m&(d<1.5)]=LEM[2];c.rgb[m&(d<.7)]=LEM[3];c.em[m&(d<1.5)]=LEM[1]
    gear(c,x-2,y+1,6.4,STEEL,9);c.blob(np.c_[x-2+2.4*np.cos(an),y+1+2.4*np.sin(an)],1.4,ORG,sm=False)
def lance(c,s,ft,fb,pl,glow,ramp):
    b=np.array(s['bill'],float);a=np.array([s['mouth'][0]+4,s['mouth'][1]-2.6]);c.stroke([a,a+(b-a)*.96],2.3,1.,STEEL);P=[a+(b-a)*q for q in np.linspace(.16,1,30)];c.line(P,glow[1],em=glow[0],only=c.a)
    for i in range(30):
        if (i-c.f*2)%15<6:c.dot(*P[i],glow[3],em=glow[1])
    for q in(.1,.3):p=a+(b-a)*q;c.stroke([p+(-.5,-1.9),p+(.5,1.9)],1.,ramp=DARKM)
    vents(c,72,62,4)
def storm(c,s,ft,fb,pl,glow,ramp):
    gears(c,47,48,6.2,7,RED,STEEL);P=[(40,35),(43,38),(41,41),(44,44)];Q=[(54,36),(57,40),(55,44),(59,47),(57,52)]
    for j,p in enumerate((P,Q)):c.line(p,glow[3 if (c.f//2+j*3)%7<2 else 1],em=glow[0],only=c.a)
TRAIT={0:lambda c,s,ft,fb,pl,g,r:vents(c,31,33,4,2.2,3),1:lambda c,s,ft,fb,pl,g,r:gears(c,46,33,5.4,6),2:lambda c,s,ft,fb,pl,g,r:vents(c,41,48.5,4),3:lambda c,s,ft,fb,pl,g,r:gears(c,62,45,6,7.4,YEL,STEEL,GR),5:lambda c,s,ft,fb,pl,g,r:gears(c,62,46,7,8,ORG,STEEL),6:jag,7:tube,8:glass,9:lambda c,s,ft,fb,pl,g,r:gears(c,44,43,5,5.4,RED,STEEL,PK),11:lambda c,s,ft,fb,pl,g,r:gears(c,60,40,7,8.4,COP,STEEL,PK),13:lambda c,s,ft,fb,pl,g,r:vents(c,57,66,5),15:eclipse,16:bolt,17:lance,19:storm}
def squid(c):
    s=SQ;ramp,acc,glow=RED,DARKM,CY
    for f in s['fins']:mfin(c,f,STEEL,glow)
    for i,P in enumerate(s['arms']):
        P=smooth(P,40);c.stroke(P,1.75,1.05,RED if i not in(3,4) else DARKM)
        for j in range(3,39,5):c.stroke([P[j],P[j]+(.1,.1)],1.85-.8*j/40,ramp=DARKM if i not in(3,4) else STEEL,edge=False)
        e=P[-1];c.dot(*e,glow[3 if (c.f//2+i)%8<4 else 1],em=glow[1])
    T=[(48,15.4),(60,15.4),(72,17),(84,20),(96,24),(106,26)];B=[(48,36.4),(60,36.4),(72,35),(84,32),(96,29),(106,27)];ft,fb=PchipInterpolator(*np.array(T).T),PchipInterpolator(*np.array(B).T);xs=[48,58,68,78,90,106]
    for i in range(4,-1,-1):cl=lambda X,Y,v,x1=xs[i+1],x0=xs[i]:((X<x1+2*(1-v*v)-.6)|(x1>100))&((X>x0+2*(1-v*v)-.6)|(x0<50));shell(c,ft,fb,xs[i]-1,xs[i+1]+3,STEEL if i in(2,4) else ramp,0,cl)
    for j,x in enumerate((59.5,69.5,79.5)):seam(c,x,ft,fb,glow[3 if (c.f//2-j)%8<3 else 2],glow[1],2,-.8,.8)
    gears(c,64.6,26,3.8,5.6,YEL,STEEL);x,y,a,b=s['collar'];an=np.linspace(0,2*np.pi,24)[:-1];c.blob(np.c_[x+a*np.cos(an),y+b*np.sin(an)],2.6,DARKM);rivets(c,[(x,y+v) for v in(-11,-6,5,10)])
    c.blob([(36,21),(40,18.4),(44.6,20),(45.6,26),(44.6,31.6),(40,33),(36,30.6),(33.6,26)],3.4,ramp);lens(c,40.4,26.4,3.3,LEM,STEEL);return c
def draw(k,w,h,inv=None,f=0):
    c=Cv(w,h,inv,f);return {4:squid,12:puffer,14:tuna,18:shark}.get(k,lambda q:common(q,k))(c)
