# 4번 균열 해역: 하늘이 갈라진 보랏빛 바다. 기운 등대 섬, 거꾸로 뜬 산, 빛나는 수정, 물속의 거대한 뼈. 배는 등불 돛단배
from crag import *
from scene import *
import common
W,H,HZ,WL,DECK=540,1320,546,658,598
ZF=1000.
HIDE=((150,216,600,658,1.),)   # 뱃머리 뒤에 작은 균열의 비침이 삐져나오지 않게
RK=dict(alb='8078b8',dark='38306e',warm='b888b8',stain=.25)
def crystal(g,x,y,w,h,z,lean=0.,pal='c',seed=0,fog=0.,glow=.0,line=.7):
    """육각 수정 기둥: 면마다 밝기가 다르고 속이 비친다"""
    lo,mi,hi,wh=[C(q) for q in {'c':('1a4aa8','3aa0e0','8ceaff','e8ffff'),'p':('5a1c9a','a848dc','f090ff','fff0ff'),'v':('3a2a9a','6a5ce0','b0a8ff','f4f0ff'),'a':('7a2c06','e07a14','ffc448','fff4c8'),'e':('5a1408','b83a10','ff8a30','ffe0a0'),'n':('0a3a6a','1a90d0','60f0ff','f0ffff'),'m':('5a0a50','d02a98','ff80d0','fff0fc')}[pal]];R=np.random.default_rng(seed);sh=h*R.uniform(.74,.84);a,b=-w*R.uniform(.18,.26),w*R.uniform(.16,.26);tip=R.uniform(-.14,.14)*w;P=lambda u,v:(x+u+lean*v,y-v);ax=np.array([lean,-1.]);ax/=np.hypot(*ax)
    F=[([P(-w/2,0),P(a,0),P(a,sh*.97),P(-w/2,sh*.88)],(-.80,-.05,.58),.62),([P(a,0),P(b,0),P(b,sh),P(a,sh*.97)],(.05,-.05,1),.92),([P(b,0),P(w/2,0),P(w/2,sh*.90),P(b,sh)],(.82,-.05,.55),.50),([P(-w/2,sh*.88),P(a,sh*.97),P(tip,h)],(-.62,-.62,.5),.95),([P(a,sh*.97),P(b,sh),P(tip,h)],(.05,-.72,.7),1.15),([P(b,sh),P(w/2,sh*.90),P(tip,h)],(.70,-.50,.5),.78)]
    for i,(p,n,k) in enumerate(F):
        r=g.poly(p)
        if r is None:continue
        v=np.clip((y-r.Y)/h,0,1);u=(r.X-x-lean*(y-r.Y))/w;t=fbm(u*w+r.Y*.12,r.Y,2.2+w*.10,9+h*.10,seed+i,3);q=np.clip(.12+v*.62+(t-.5)*.9+(k-.8)*.5,0,1);A=np.where((q<.5)[...,None],lo+(mi-lo)*(q*2)[...,None],mi+(hi-mi)*((q-.5)*2)[...,None]);s=(np.abs(((u*w*1.0+(y-r.Y)*.42)/(w*.62))%1-.5)<.07)&(t>.40);A=np.where(s[...,None],A*.4+wh*.6,A);g.put(r,A,n,z+i*.02,1,fog,emis=A*(glow*(.35+.65*v))[...,None] if glow else None,line=line,thin=.25)
    for p,q in ((P(a,0),P(a,sh*.97)),(P(b,0),P(b,sh)),(P(a,sh*.97),P(b,sh)),(P(-w/2,sh*.88),P(a,sh*.97)),(P(b,sh),P(w/2,sh*.90)),(P(a,sh*.97),P(tip,h)),(P(b,sh),P(tip,h))):
        t=tube(g,[p+(max(.36,w*.030),),q+(max(.36,w*.026),)],1)
        if t:g.put(t[0],wh*.55+hi*.45,(.1,-.35,.9),z+.6,1,fog,emis=wh*(glow*.55) if glow else None)
def cluster(g,x,y,s,z,seed,n=6,fog=0.,glow=0.,pal='cpv',spread=1.):
    R=np.random.default_rng(seed);q=sorted([(float(np.clip(R.normal(0,.55),-.90,.90))*s*spread,R.uniform(.35,1.)) for _ in range(n)],key=lambda a:a[1],reverse=True)
    for i,(dx,k) in enumerate(q):h=s*(1.55*k+.25)*(1-.35*min(1,abs(dx)/s));crystal(g,x+dx,y+R.uniform(0,2),max(3.,s*.30*(.5+.6*k)),h,z+i*.8,dx/s*.42+R.uniform(-.06,.06),pal[int(R.integers(len(pal)))],int(R.integers(1e6)),fog,glow)
    for i in range(int(n*.9)):dx=float(np.clip(R.normal(0,.7),-.95,.95))*s*spread;crystal(g,x+dx,y+1.5,max(2.,s*.10),s*R.uniform(.18,.38),z+6+i*.1,dx/s*.6,pal[int(R.integers(len(pal)))],int(R.integers(1e6)),fog,glow)
def flipped_mountain(g,x,y,w,h,z,fog,on):
    """거꾸로 뜬 산: 산을 그려 위아래를 뒤집는다"""
    t=G(int(w+40),int(h+34));X,Z=np.meshgrid(np.arange(0,t.W,.5),np.arange(0,w*.7,.5));wx,wz=(fbm(X,Z,26,26,61,3)-.5)*24,(fbm(X,Z,26,26,62,3)-.5)*24;e=np.zeros(X.shape,np.float32)
    for a,b,k,r_ in ((.50,.40,1.,.46),(.30,.34,.62,.30),(.72,.36,.70,.32),(.16,.30,.34,.20),(.87,.32,.38,.20)):q=np.hypot((X+wx-20-a*w)/(r_*w),(Z+wz-b*w)/(r_*w));e=np.maximum(e,h*k*np.clip(1-q,0,1)**1.12)
    e=e+ridged(X+wx*.4,Z+wz*.4,41,(28,14,7),.34)*np.clip(e/30,0,1)-3;e=cv2.GaussianBlur(erode(e,70000,8,ero=.24),(0,0),.9);L=Land(t,e,.5,0,h+24,10,0);r,D,V,N=L.region();r.m&=V>-1.5;f=fbm(r.X,V,9,7,31,3);a=mixc('8a80c8','4a3f8a',f);sn=(V+(f-.5)*40-np.abs(N[...,0])*12)>h*.60;a=np.where(sn[...,None],C('e4dcff'),a);t.put(r,a,(N[...,0],N[...,1],N[...,2]),-D*.6,1,0.)
    ox,oy=int((x-t.W/2)*S),int(y*S);m=np.flipud(t.Z>-9e5)[int((34-24)*S*0):];hh,ww=m.shape;A,N_,Zz=np.flipud(t.A),np.flipud(t.N).copy(),np.flipud(t.Z);N_[...,1]*=-1;o0=int(10*S);A,N_,Zz,m=A[o0:],N_[o0:],Zz[o0:],m[o0:];hh=m.shape[0]
    y0,y1,x0,x1=max(0,oy),min(g.h,oy+hh),max(0,ox),min(g.w,ox+ww);b=(slice(y0,y1),slice(x0,x1));c=(slice(y0-oy,y1-oy),slice(x0-ox,x1-ox));q=R(y0,y1,x0,x1,m[c],g.X[b],g.Y[b]);n=N_[c];g.put(q,A[c],(n[...,0],n[...,1]*.8+.06,n[...,2]),z+Zz[c],1,fog,line=.4)
    # 윗면: 바위 턱과 수정, 부서진 기둥
    top=[(x-w*.50+i*w/16,y-3-6*math.sin(i*1.7)*.4-(2 if i%3 else 0)) for i in range(17)];cliff(g,top+[(x+w*.50,y+8),(x-w*.50,y+8)],z+6,51,(13.,9.),fog,.7,2.2,moss=.18,mossc=('5a48a8','a880e0'),**RK)
    for a,s,n in ((-.34,17,5),(.05,30,8),(.32,15,5)):cluster(g,x+a*w,y-2,s,z+10,int(a*100+99),n,fog,.55 if on else .16)
    for a,hh_ in ((-.16,22),(-.10,13)):t_=tube(g,[(x+a*w,y-2,3),(x+a*w,y-2-hh_,2.7)],1);k=np.arcsin(np.clip(t_[2],-1,1))*3/1.3;g.put(t_[0],C('b8b0dc')*(.8+.2*((k%1)<.7))[...,None],round_n(t_[2],t_[3],t_[4]),z+9,1,fog,line=.6);ring_(g,x+a*w,y-3,4.4,2.2,z+10,fog)
def ring_(g,x,y,rad,h,z,fog,alb='c8c0e8'):r=g.box(x-rad,y-h/2,x+rad,y+h/2);u=(r.X-x)/rad;g.put(r.sub(np.abs(u)<1),alb,(u*.9,-.3,.6),z,1,fog,line=.5)
def lighthouse(g,x,y,an,h,z,fog,on):
    """기울어진 등대"""
    ca,sa=math.cos(an),math.sin(an);T=lambda u,v:(x+u*ca+v*sa,y-v*ca+u*sa);wb,wt=17.,11.
    r=g.poly([T(-wb,-10),T(wb,-10),T(wt,h),T(-wt,h)]);dx,dy=r.X-x,r.Y-y;v=dx*sa-dy*ca;u_=dx*ca+dy*sa;hw=wb+(wt-wb)*np.clip(v/h,0,1);u=u_/hw;s=np.arcsin(np.clip(u,-1,1))*hw;row=v/4.4;ri=np.floor(row);k=s/7.5+(ri%2)*.5;ci=np.floor(k);st=(np.floor(v/(h/7.))%2<1);A=np.where(st[...,None],C('e6def4'),C('c04a80'))*(.84+.24*h01(ci*3.3+ri*7.1,1))[...,None];p=(fbm(s,v,6,8,71,3)>.62);A=np.where(p[...,None],C('8a80a8')*(.8+.3*h01(ci*1.3+ri*4.1,2))[...,None],A);d=sm(.56,.72,fbm(s,v,1.8,20,72,3))*.35;A=A*(1-d[...,None])+C('4a3a68')*d[...,None];nx,ny=u*.95*ca,u*.95*sa;g.put(r,A,(nx,ny-.02,np.sqrt(np.clip(1-u*u,0,1))+.1),z+np.sqrt(np.clip(1-u*u,0,1))*9,1-.42*((row-ri>.84)|(k-ci>.93)),fog,line=.8)
    def q(u0,u1,v0,v1,c,n,zz,em=None,ln=.7):r=g.poly([T(u0,v0),T(u1,v0),T(u1,v1),T(u0,v1)]);uu=((r.X-x)*ca+(r.Y-y)*sa)/max(abs(u0),abs(u1));g.put(r,c,(uu*.9*ca+n[0],n[1],n[2]),zz,1,fog,emis=em,line=ln)
    for v0 in (h*.22,h*.52):q(-3.4,3.4,v0-1.4,v0+13,C('b8b0d0'),(.1,0,.9),z+10);r=g.poly([T(-2.2,v0),T(2.2,v0),T(2.2,v0+10),T(0,v0+12),T(-2.2,v0+10)]);g.put(r,'2a1c50',(.1,0,1),z+9,.7,fog,emis=None if not on else C('ffb860'),zt=z+12)
    q(-3.8,3.8,-4,14,C('6a3c5a'),(.1,0,.9),z+10);q(-wt-6,wt+6,h-1,h+3.6,C('a89cd0'),(0,-.3,.7),z+12)
    for i in range(-5,6):t=tube(g,[T(i*3.2,h+3)+(.42,),T(i*3.2,h+10)+(.42,)],1);g.put(t[0],'c8c0e8',round_n(t[2],t[3],t[4]),z+13,1,fog)
    t=tube(g,[T(-wt-5.4,h+10)+(.7,),T(wt+5.4,h+10)+(.7,)],1);g.put(t[0],'dcd4f4',round_n(t[2],t[3],t[4]),z+13.4,1,fog,line=.4);r=g.poly([T(-8.4,h+3),T(8.4,h+3),T(8.4,h+21),T(-8.4,h+21)]);uu=((r.X-x)*ca+(r.Y-y)*sa)/8.4;bar=np.abs(((uu*2.+.5)%1)-.5)>.39;A=np.where(bar[...,None],C('5a4a8a'),mixc('7a6ab0','fff4d0',(np.abs(uu+.2)<.3)*.8));em=None if not on else np.where(bar[...,None],0,C('ffe49a')*1.1);g.put(r,A,(uu*.8,0,.7),z+4,1,fog,emis=em,line=.6);q(-10.4,10.4,h+20,h+23,C('a89cd0'),(0,-.3,.7),z+13);r=g.poly([T(-10.6,h+23),T(10.6,h+23),T(6,h+31),T(0,h+37),T(-6,h+31)]);uu=((r.X-x-(h+23)*sa)*ca)/10.6;k=(uu*4)%1;g.put(r,C('8a3a78')*(.85+.25*(k<.55))[...,None],(uu*.9,-.5,.6),z+12,1-.3*(k>.86),fog,line=.8);t=tube(g,[T(0,h+36)+(.9,),T(0,h+47)+(.5,)],1);g.put(t[0],'f0c860',round_n(t[2],t[3],t[4]),z+12,1,fog,line=.4)
    if on:c=T(0,h+12);g.lit.append((c[0],c[1],z+30,C('ffd880')*1.8,70))
def far(g,on=None):
    X,Z=np.meshgrid(np.arange(0,W,1.),np.arange(0,120,1.));wx=(fbm(X,Z,26,26,61,3)-.5)*22;h=np.zeros(X.shape,np.float32)
    for px,pz,ph,pr in ((50,60,74,56),(96,50,58,44),(150,70,46,40),(196,50,40,34),(20,50,60,50),(420,60,54,46),(470,70,76,60),(530,60,84,62),(370,60,30,30),(300,70,20,26)):q=np.hypot((X+wx-px)/pr,(Z-pz)/pr);h=np.maximum(h,ph*np.clip(1-q,0,1)**.94)
    h=h+ridged(X,Z,17,(30,15,8),.34)*np.clip(h/26,0,1)-4;h=cv2.GaussianBlur(erode(h,50000,7,ero=.22),(0,0),.8);L=Land(g,h,1.,0,HZ,7,-3000);r,D,V,N=L.region();r.m&=V>-1;f=fbm(r.X,V,10,6,31,3);g.put(r,mixc('8a78c0','5a4a9c',f),(N[...,0]+(f-.5)*.4,N[...,1],N[...,2]),-3000-D,1,.42+.16*sm(0,110,D))
    gl=.62 if on else .18
    flipped_mountain(g,440,206,150,88,-300,.12,on)
    # 등대 섬
    Rr=np.random.default_rng(5)
    for i,(x,rx,ry,zz) in enumerate(((452,58,30,-30),(410,34,19,-24),(500,42,24,-22),(380,20,11,-16),(536,30,22,-14),(436,26,16,-12),(476,30,15,-10),(520,20,11,-6),(362,10,6,-8),(404,16,9,-4),(456,18,8,-2))):rock(g,x,HZ-ry*.26,rx,ry,60+i,zz,fog=.06,line=.7,floor=HZ,wet=HZ-2,moss=.12,mossc=('5a48a8','a880e0'),**{k:v for k,v in RK.items() if k!='stain'})
    lighthouse(g,452,HZ-24,.17,132,-34,.05,on)
    for x,y,s,sd,n,z in ((508,HZ-16,40,71,7,-16),(394,HZ-10,20,72,5,-14),(540,HZ-10,30,73,5,-8),(424,HZ-6,13,74,4,-5),(484,HZ-5,14,75,5,-1),(372,HZ-2,12,76,4,-3)):cluster(g,x,y,s,z,sd,n,.05,gl)
    # 배 뒤쪽과 가운데 물 위의 수정
    for x,y,s,sd,n,z,f in ((112,HZ+1,54,81,8,-60,.14),(24,HZ+1,60,82,7,-70,.18),(270,HZ+2,24,83,6,-40,.12),(318,HZ+1,13,84,4,-50,.18),(168,HZ+1,20,85,5,-56,.16)):cluster(g,x,y,s,z,sd,n,f,gl);[rock(g,x+dx*s*.5,HZ-s*.04,s*.26,s*.14,sd+int(dx*7)+30,z+8,fog=f,floor=HZ,wet=HZ-1,line=.4,**{k:v for k,v in RK.items() if k!='stain'}) for dx in (-1.1,.1,1.2)]
def bone(g,pts,z,seed,fog,alb='e8e4f8',dark='8a84c0'):
    t=tube(g,pts)
    if t is None:return
    r,L,Q,tx,ty,ra=t;a=np.arcsin(np.clip(Q,-1,1))*ra;A=mixc(alb,dark,np.clip((fbm(L,a,14,3,seed,3)-.36)*1.5,0,1));k=(fbm(L,a,24,1.4,seed+1,2)>.70);g.put(r,A,round_n(Q,tx,ty),z+np.sqrt(np.clip(1-Q*Q,0,1))*ra*.8,1-.4*k,fog,line=1.)
def walls(g,on):
    """양쪽 물속 벽. 돌려주는 값: 빛나는 틈이 있는 자리"""
    v=np.zeros(g.Z.shape,bool);f=lambda r:np.clip(.10+(1300-r.Y)/560.*.55,0,.92)
    for p,sd,z in (([(-10,930),(14,940),(26,990),(18,1050),(40,1100),(34,1150),(58,1190),(54,1230),(78,1270),(80,1330),(-10,1330)],5,-10),([(550,900),(530,930),(520,980),(530,1040),(508,1086),(514,1130),(490,1190),(496,1240),(470,1290),(466,1330),(550,1330)],6,-12)):
        r=g.poly(p);wobble(r,sd,5.);A,n,k,h,th=stone_tex(r.X,r.Y,sd+20,(30.,24.),moss=.20,mossc=('5a48a8','b088e8'),**RK);g.put(r,A,n,z+h,1-.8*k,f(r),line=1.,thin=th);v[r.y0:r.y1,r.x0:r.x1]|=glow_crack(g,r,k,sd+20,on,'a4d8ff',(46.,34.),.50)>.35
    return v
def under(s,on):
    g=s.u;K={k:v for k,v in RK.items() if k!='stain'};gl=.50 if on else .22
    f=lambda r,a=.10,b=560.:np.clip(a+(1300-r.Y)/b*.55,0,.92)
    vein_=walls(g,.55 if on else .40);Z0=g.Z.copy()
    r=g.box(-1,1200,541,H);t=1246-10*(fbm(r.X,r.X*0,60,1,95,3)-.5)*2-22*sm(150,-10,r.X)-26*sm(400,550,r.X);d=r.Y-t;N=((fbm(r.X,r.Y,34,8,96,3)-.5)*1.7,-.78-(fbm(r.X,r.Y,12,3.,97,2)-.5)*1.4,.62);A=mixc('9a88d0','5a4a98',np.floor(np.clip(fbm(r.X,r.Y,24,7,98,3)*1.4-.2,0,.99)*4)/3);g.put(r.sub(d>0),A,N,0,1,.10+.44*sm(40,0,d))
    # 거대한 뼈
    fo=.26;R=np.random.default_rng(4)
    for i in range(8):   # 갈비
        x=262+i*24;h=[58,86,104,110,106,92,70,46][i];bone(g,[(x,1262,5.),(x-10,1262-h*.45,5.4),(x-4,1262-h*.82,4.6),(x+15,1262-h,3.2),(x+26,1262-h*.96,1.8)],6-i*.2,200+i,fo);bone(g,[(x+14,1250,3.6),(x+6,1250-h*.40,3.8),(x+12,1250-h*.72,3.2),(x+28,1250-h*.86,2.)],-4,220+i,fo+.26)
    for i in range(16):   # 등뼈
        x=236+i*15.5;y=1258+3*math.sin(i*.9);q=g.box(x-9,y-11,x+9,y+9);dq=np.hypot((q.X-x)/7.6,(q.Y-y)/7.);g.put(q.sub(dq<1),mixc('e8e4f8','a8a0d8',(dq>.55)*1.),((q.X-x)/8,(q.Y-y)/8-.2,.7),10+(1-dq)*3,np.where(np.abs(dq-.55)<.08,.6,1),fo,line=1.);bone(g,[(x,y-5,2.6),(x+3,y-15,1.4)],9,240+i,fo)
    sk=g.poly([(126,1282),(128,1262),(142,1246),(168,1230),(198,1214),(222,1212),(240,1226),(246,1248),(236,1264),(214,1270),(196,1278),(176,1286),(146,1290)]);u,v=(sk.X-196)/60,(sk.Y-1248)/36;A=mixc('ece8fa','9a94cc',np.clip((fbm(sk.X,sk.Y,12,9,250,3)-.36)*1.6+np.clip(v,0,1)*.4,0,1));g.put(sk,A,(u*.7,v*.8-.15,.7),16,1-.35*(fbm(sk.X,sk.Y,16,2.,251,2)>.70),fo-.04,line=1.2)
    for x,y,a,b in ((214,1238,12,11),(162,1254,6,4)):q=g.box(x-a-1,y-b-1,x+a+1,y+b+1);dq=np.hypot((q.X-x)/a,(q.Y-y)/b);g.put(q.sub(dq<1),'160e34',(0,0,1),17,.5,fo-.06,emis=None if not on else C('a060ff')*np.clip(1-dq*1.5,0,1)[...,None]*.9,line=1.,zt=30)
    for i in range(11):x=134+i*7.6;y=1286-i*1.2;q=g.poly([(x,y),(x+5.4,y-.6),(x+2.4,y+10-(i%3))]);g.put(q,'f4f0ff',(.2,.1,.9),18,1,fo-.06,line=1.)
    bone(g,[(130,1306,5),(170,1312,6),(208,1302,6),(238,1278,5)],15,252,fo-.02);[g.put(g.poly([(142+i*8,1306+i*.2),(147+i*8,1306+i*.2),(145+i*8,1296)]),'f4f0ff',(.2,-.1,.9),16,1,fo-.06,line=1.) for i in range(8)]
    for x,y,s_,sd,n,z,fo_ in ((44,1184,30,301,6,4,.24),(16,1096,24,302,5,2,.40),(70,1262,40,303,8,20,.10),(500,1196,34,304,6,4,.24),(526,1086,24,305,5,2,.42),(486,1272,46,306,8,20,.10),(104,1290,20,307,6,24,.10),(440,1292,22,308,6,24,.10),(262,1300,14,309,5,26,.12),(20,992,16,310,4,1,.60),(528,984,16,311,4,1,.62)):cluster(g,x,y,s_,z,sd,n,fo_,gl,spread=.5 if y<1150 else 1.)
    for x,y,s_,sd,fo_ in ((40,1184,30,1,.24),(12,1096,24,2,.40),(508,1196,36,3,.24),(532,1086,25,4,.42),(16,992,17,5,.60),(532,984,17,6,.62)):rock(g,x,y+s_*.34,s_*1.15,s_*.46,400+sd,24,fog=fo_,line=1.,**K)   # 벽에 붙은 수정이 딛고 선 턱
    s.vein=vein_&(g.Z==Z0)
def boat(on=None):
    """등불 돛단배 256x242칸(반 칸 단위). 갑판 152, 물선 214, 배 밑 234"""
    g=G(256,242);dk=152;x=g.X;y=g.Y
    top=lambda a:dk+4-52*np.clip((a-172)/74,0,1)**1.9;bot=lambda a:233.-126*np.clip((a-128)/119,0,1)**1.75-3*np.clip((30-a)/40,0,1)
    r=g.box(-1,96,256,242);T,Bt=top(r.X),bot(r.X);v=(r.Y-T)/np.maximum(3,Bt-T);m=(v>0)&(v<1)&(r.X<247);n=8;k=v*n+.12*np.sin(r.X*.05);ki=np.floor(k);kf=k-ki;pl=np.floor((r.X+ki*37)/62);A=np.where((ki==1)[...,None],C('4a78b0'),np.where((ki==2)[...,None],C('ece4f0'),np.where((ki>=5)[...,None],C('8a3a44'),C('a8683c'))))*(.84+.26*h01(ki*3.1+pl*7.7,1))[...,None];t=grain(r.X+ki*91,k*9,5);A=A*(1-.30*sm(.58,.64,t)-.16*sm(.44,.48,t)*(t<.58))[...,None];ch=((ki==1)|(ki==2)|(ki>=5))&(fbm(r.X,r.Y,7,3.2,6,3)>.60);A=np.where(ch[...,None],C('8a5a3c')*(.8+.3*fbm(r.X,r.Y,3,2,7,2))[...,None],A);wet=sm(204,214,r.Y+(fbm(r.X,r.Y,6,3,8,2)-.5)*7);A=A*(1-.40*wet)[...,None]+C('4a6a78')*(wet*.16)[...,None];se=(kf<.10)|(((r.X+ki*37)%62)<.8);bw=sm(150,246,r.X);g.put(r.sub(m),A,(.10+.80*bw,(v-.45)*.9+(kf>.86)*.4-(kf<.22)*.3,.80),20+(1-v)*6,1-.62*se,0,line=1.)
    for i,a in enumerate(range(14,196,26)):yy=float(top(a)+6);nail(g,a,yy,26,0,1.5);nail(g,a+13,float(top(a)+(bot(a)-top(a))*.55),23.5,0,.8)
    for i in range(20):a=-4+i*10;plank(g,(a,dk+4),(8,-10),(9.6,0),(0,-.93,.36),18,'c08a58',400+i,line=.7,wear=.1,dark=.2)
    p=[(a,float(top(a)),3.6) for a in np.linspace(-6,244,26)];t=tube(g,p,3);g.put(t[0],C('d09a5c')*(.82+.26*(grain(t[1],t[2]*3.6,9)<.55))[...,None],round_n(t[2],t[3],t[4]),30+(1-t[2]**2)*3,1,0,line=1.)
    p=[(a+.5,float(bot(a)),q_) for a,q_ in ((247.5,3.4),(243,3.7),(236,3.9),(226,4.),(213,4.),(197,4.),(180,3.9),(160,3.7),(138,3.5),(110,3.3),(70,3.2),(30,3.1),(-8,3.))];t=tube(g,p,5);g.put(t[0],C('8f5a38')*(.8+.3*(grain(t[1],t[2]*4,10)<.55))[...,None],round_n(t[2],t[3],t[4]),23,1,0,line=.9)
    # 뱃머리: 휘어 오른 쇠고리와 작은 등
    t=tube(g,[(246,106,3.),(252,92,2.4),(247,80,1.9),(236,77,1.5),(230,82,1.2)],6);g.put(t[0],'c89a48',round_n(t[2],t[3],t[4]),33,1,0,line=1.);rope(g,[(230,82),(230,88)],.5,33,'4a3a44');lantern(g,230,88,8.5,34,on=on)
    # 돛대와 돛
    log(g,46,8,46,dk+2,4.8,8,11,'8a5a3c',cap=True,bands=(120,60));t=tube(g,[(-6,112,2.7),(52,106,2.7)],1);g.put(t[0],C('9a6a44')*(.8+.3*(grain(t[1],t[2]*3,12)<.55))[...,None],round_n(t[2],t[3],t[4]),13,1,0,line=1.);t=tube(g,[(-6,30,2.2),(50,16,2.2)],1);g.put(t[0],C('9a6a44')*(.8+.3*(grain(t[1],t[2]*3,13)<.55))[...,None],round_n(t[2],t[3],t[4]),13,1,0,line=1.)
    r=cloth(g,[(-6,32),(42,20),(43,104),(-6,110)],(.10,-.05,.95),10,'a84cc0',14,(.05,1),scale=9.,amp=1.0,alb2=None,line=1.,thin=.35);b=(slice(r.y0,r.y1),slice(r.x0,r.x1));w=((r.Y+r.X*.24)%17)<5.5;g.tint(r.sub(w),'e8a0f0',.55);d=np.hypot(r.X-20,r.Y-64);moon=(d<13)&(np.hypot(r.X-25,r.Y-60)>11);g.tint(r.sub(moon),'ffe08a',.95);[g.tint(r.sub((np.abs(r.X-a)+np.abs(r.Y-c_)<q)),'ffe08a',.95) for a,c_,q in ((29,56,3.),(34,72,2.),(8,46,2.2),(30,42,1.8))];g.tint(r.sub((np.abs(r.X-31)<6)&(np.abs(r.Y-90)<6)),'6a3a9a',.8);g.tint(r.sub((np.abs(np.abs(r.X-31)-6)<.5)&(np.abs(r.Y-90)<6.5)&((r.Y%2)<1)|(np.abs(np.abs(r.Y-90)-6)<.5)&(np.abs(r.X-31)<6.5)&((r.X%2)<1)),'f0e0ff',.9)
    for q in np.linspace(24,100,8):rope(g,[(41,q),(46,q-1.4),(51,q)],.7,18,'e0c898',line=.6)
    r=cloth(g,[(48,9),(78,13),(66,17.5),(79,23),(48,24)],(.1,-.1,.9),9,'f06a5a',15,(1,.2),scale=4.,amp=1.,line=1.);rope(g,[(47,12),(248,101)],.95,6,'8a7a68',sag=5,line=.4);rope(g,[(45,14),(-6,96)],.95,6,'8a7a68',line=.4)
    for i,q in enumerate(np.linspace(.14,.93,9)):   # 줄에 단 작은 등
        a=47+201*q;c_=12+89*q+20*q*(1-q);g.put(g.box(a-.8,c_,a+.8,c_+2.4),'4a3a44',(0,0,1),8,1,0);r=g.box(a-4,c_-1,a+4,c_+8);d=np.hypot(r.X-a,(r.Y-c_-3.4)*.9);col=C(('ffd070','ff9ad0','8ad8ff')[i%3]);g.put(r.sub(d<2.7),col,((r.X-a)/3,(r.Y-c_-3.4)/3-.2,.7),7,1,0,emis=None if on is None else col*np.clip(1.25-d/3.2,0,1)[...,None],line=.8);on is None or g.lit.append((a,c_+3,14,col*.7,16))
    # 가로대에 매단 큰 등
    t=tube(g,[(48,31,2.2),(74,27,1.9)],1);g.put(t[0],C('9a6a44')*(.8+.3*(grain(t[1],t[2]*3,16)<.55))[...,None],round_n(t[2],t[3],t[4]),14,1,0,line=1.);rope(g,[(72,28),(72,36)],.6,14,'4a3a44');lantern(g,72,36,17,16,on=on)
    # 갑판 물건
    crate(g,-6,dk+1,26,9,22,21,31,'a87848',cross=True);r=g.box(4,dk-20,40,dk+2)
    q=masses([(28,dk-5,13,9,0)],33,(4,6));D=np.random.default_rng(34);r=g.box(12,dk-18,46,dk+3);u,v=(r.X-28)/15,(r.Y-dk-1)/15;m=(u*u+v*v<1)&(v<0);nt=((r.X+r.Y)%3.2<.7)|((r.X-r.Y)%3.2<.7);g.put(r.sub(m),np.where(nt[...,None],C('8ad0c0'),C('2c5a68')),(u,v-.2,.7),26+(1-u*u-v*v)*4,1-.3*(~nt),0,line=1.);[g.put((lambda b:b.sub(np.hypot(b.X-a,b.Y-c_)<2.4))(g.box(a-3,c_-3,a+3,c_+3)),'f08a4a',(.2,-.4,.8),31,1,0,line=.8) for a,c_ in ((20,dk-7),(32,dk-11),(39,dk-4))]
    return g
BT=[dict(L=(-.62,-.46,.60),k=('f8b0a0','8a80d8','706890')),dict(),dict(),dict()]
def float_rock(g,x,y,w,d,z,seed,on,pal='cpv',flip=1,fog=0.,glow=(.80,1.1),bright=(.25,.60)):
    """뜬 바위와 그 위에 돋은 수정"""
    islet(g,x,y,w,d,z,seed,flip,fog,('4a2c98','8a64d8','d0a8ff'),glow[bool(on)],**{k:v for k,v in RK.items() if k!='stain'});cluster(g,x-flip*w*.06,y+.5,w*.24,z+12,seed+30,6,fog,bright[bool(on)],pal,.75);cluster(g,x+flip*w*.28,y+1,w*.13,z+11,seed+33,4,fog,bright[bool(on)],pal,.6)
def floating(i,on):w,d,s,k=((60,40,3,1),(40,26,4,-1),(52,35,6,-1),(34,22,9,1))[i];g=G(w+16,int(d+w*.62));float_rock(g,(w+16)/2,w*.52,w,d,0,s,on,('cv','p','cp','c')[i],k);return g
def bank(i):
    w,h,s,n=((330,104,21,80),(284,92,22,70),(276,86,23,66),(300,94,24,72))[i];e=(80,34,34,34)[i];g=G(w+e,int(h*1.42));cumulus(g,(w+e)/2,h*1.16,w,h,s,0,n,soft=5.,warp=(18.,5.),ragged=.55);return common.solid(common.crop(common.tone(g,common.CLB,8,1.)),200)
def build(s,on=None):far(s.g,on);under(s,on)
def make():
    o=[]
    for on in (None,'ffc860'):s=Scene(HZ,WL,W,H);build(s,on);f=Scene(HZ,WL,W,H);far(f.g,on);o.append((s,f))
    return o
def weed(g):
    """양쪽 벽에 붙어 자라는 보랏빛 풀(흔들리는 겹)"""
    R=np.random.default_rng(25)
    for x0,x1,n in ((22,62,34),(486,524,34)):xs=R.uniform(x0,x1,n);grass(g,xs,1188+R.uniform(-3,4,n),np.full(n,40.),R.integers(999),(14,62),('3c2288','d08cff'),2.4,.16,.4,.6)
def vein(g):
    """앞에 놓인 바위와 수정에 가려지지 않은, 빛나는 틈만"""
    s=type('Under',(),{})();s.u=g;under(s,True);g.E[s.vein]*=1.2;g.Z[~s.vein]=-1e6
def sprites(out,lands=None):
    import sys;common.sway(sys.modules[__name__],3,out,'weed',(0,1113,540,1194),weed);common.sway(sys.modules[__name__],3,out,'vein',(0,897,540,1320),vein)
    for t in range(4):
        on='ffc860' if t>=2 else None;e=TIMES[t]['env'];k=(0,0,.55,1.)[t];g=boat(on);im=shade(g,e,lights=[(72,56,40,C('ffb050')*2.2*k,150),(230,100,46,C('ffb050')*1.3*k,60)] if on else ());o=finish(im,(g.Z>-9e5).astype(np.float32),110);w=C(TIMES[t]['deep'][0][1])*255;o[142:,:,:3]=(o[142:,:,:3]*.42+w*.58).astype(np.uint8);o[141,:,:3]=(o[141,:,:3]*.5+C(TIMES[t]['line'])*127).astype(np.uint8);common.png(o,'%s/3_boat_%d.png'%(out,t))   # 물에 잠긴 밑동(142줄부터)은 물빛이 덮는다
    e=TIMES[1]['env']
    for i in range(4):g=floating(i,None);common.png(finish(shade(g,e),(g.Z>-9e5).astype(np.float32),48),'%s/3_rock_%d.png'%(out,i));common.png(bank(i),'%s/3_bank_%d.png'%(out,i))
D_=dict
TIMES=[
 D_(env=Env((-.66,-.44,.60),(1.0,.66,.62),(.56,.48,.92),(.48,.38,.56),'8c78cc',steps=(.10,.36,.64,.88)),fog2='f0a8c4',sky=[(0,'24286c'),(170,'4a4696'),(330,'8c66b4'),(450,'e094c0'),(546,'ffd4c0')],haze=('ffe8c8',.5,540,40),water=D_(stops=[(0,'e8a4b8'),(.3,'8a68b0'),(1,'463c88')],refl=(.72,.24),spark='ffe0e0',sunx=320,sunc='fff0d8',edge='ffe0ec'),deep=[(WL,'7c70c4'),(760,'574ea0'),(960,'3e387e'),(1200,'2a2660'),(H,'1f1c4e')],uenv=Env((-.25,-.9,.35),(.72,.66,.92),(.38,.36,.76),(.26,.24,.46),'3e387e'),line='ffdce8',star=.5),
 D_(env=Env((.55,-.72,.50),(1.02,.90,.86),(.56,.62,1.22),(.52,.48,.62),'6470e8'),fog2='c4b8ff',sky=[(0,'2c3cc0'),(200,'5a62e4'),(380,'9a98f8'),(546,'f0dcfa')],water=D_(stops=[(0,'a89cf4'),(.25,'6c66dc'),(1,'443eb0')],refl=(.62,.16),spark='f4ecff',sunx=320,sunc='ffffff',edge='eee4ff'),deep=[(WL,'7a7cf4'),(750,'5654d8'),(920,'3c3ab4'),(1160,'2a2890'),(H,'201e6c')],uenv=Env((.25,-.9,.35),(.82,.80,1.0),(.36,.40,.92),(.28,.28,.54),'3c3ab4'),line='ece0ff'),
 D_(env=Env((.80,-.36,.48),(1.30,.60,.42),(.50,.30,.80),(.52,.24,.42),'8a2c8c',steps=(.08,.32,.60,.85)),fog2='ff6a6c',sky=[(0,'1c1258'),(160,'4c1a80'),(320,'a02a84'),(450,'ec4c6c'),(546,'ffb060')],haze=('ffd870',.6,540,42),water=D_(stops=[(0,'ff8458'),(.25,'b8386c'),(1,'40186c')],refl=(.72,.26),spark='ffc080',sunx=320,sunc='ffd880',edge='ffc090'),deep=[(WL,'a04494'),(750,'6e2a86'),(930,'4a1c70'),(1180,'321454'),(H,'240e40')],uenv=Env((.35,-.85,.35),(1.0,.56,.66),(.46,.26,.76),(.32,.16,.42),'4a1c70'),line='ffb88c'),
 D_(env=Env((.42,-.70,.58),(.50,.40,.96),(.20,.16,.56),(.16,.10,.30),'2a1a70',rim='d0b0ff',rim_a=.35),fog2='7a3cb8',sky=[(0,'08061f'),(210,'181050'),(390,'381e7c'),(500,'6c30a4'),(546,'a84cc4')],haze=('d070f0',.40,546,40),water=D_(stops=[(0,'8040b0'),(.28,'3a2084'),(1,'180e48')],refl=(.74,.28),spark='c8a0ff',sunx=320,sunc='e0b0ff',edge='b080f8'),deep=[(WL,'3c2890'),(750,'2a1a70'),(930,'1c1254'),(1180,'130c3e'),(H,'0d082e')],uenv=Env((.25,-.9,.35),(.40,.36,.86),(.20,.16,.56),(.14,.10,.30),'1c1254'),line='a474f4'),
]
