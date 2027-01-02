# 4번 낚시터 2구역 태고의 바다: 등대 자리에는 아직 살아 있는 화산이 있고, 거대한 물고기 뼈가 바다에 잠겨 있다
import os,sys;sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','spot_art'))
import rift
from rift import *
RK.update(alb='8a6a5c',dark='3a2430',warm='c08a60',stain=.25)
K={k:v for k,v in RK.items() if k!='stain'};LAVA=C('ff7a1c')
def volcano(g,x,w,h,z,fog):
    X,Z=np.meshgrid(np.arange(0,W,1.),np.arange(0,150,1.));wx=(fbm(X,Z,22,22,161,3)-.5)*16;q=np.hypot((X+wx-x)/w,(Z-80)/(w*.62));e=h*np.clip(1-q,0,1)**1.55*1.0;rim=h*.72;e=np.where(e>rim,rim-(e-rim)*.9,e);e=e+ridged(X+wx,Z,141,(26,12,6),.34)*np.clip(e/30,0,1)*(1-.6*(e>rim*.9))-4
    e=cv2.GaussianBlur(erode(e.astype(np.float32),60000,8,ero=.26),(0,0),.8);L=Land(g,e,1.,0,HZ,9,z);r,D,V,N=L.region();r.m&=V>-1;f=fbm(r.X,V,9,7,131,3);a=mixc('7a5448','3a2230',f);top=sm(.50,.72,V/h+(f-.5)*.2);a=a*(1-top[...,None]*.5)+C('241420')*top[...,None]*.5
    fl=np.zeros(f.shape,np.float32)      # 골을 따라 흐르는 용암
    for s,(x0,dx,wd,am) in enumerate(((-10,-.34,3.4,9),(4,.06,4.6,7),(12,.50,2.8,10),(-16,-.80,2.,8))):
        v=np.clip((h*.72-V)/(h*.72),0,1);c=x+x0+dx*v*w*.62+am*np.sin(v*9+s*2)*v+(fbm(V,V*0,14,1,170+s,2)-.5)*12*v;d=np.abs(r.X-c)/(wd*(1-.45*v)+.4);fl=np.maximum(fl,np.clip(1.25-d,0,1)*sm(.96-.12*s,.70-.1*s,v)*(V>1))
    k=np.clip(fl*1.6,0,1);E=(C('ffd060')*np.clip(fl*2-1,0,1)[...,None]+LAVA*k[...,None]*.95)*1.;a=a*(1-k[...,None]*.9);g.put(r,a,(N[...,0]+(f-.5)*.4,N[...,1],N[...,2]),z-D,1,fog+.10*sm(0,140,D),emis=E,line=.5);g.lit.append((x,HZ-h*.60,None,LAVA*.9,80));return HZ-h*.72
def smoke(g,x,y,z):
    R=np.random.default_rng(8)
    for i in range(9):t=i/8;cumulus(g,x+t*t*96+math.sin(i*1.9)*9,y-6-t*150,34+t*88,26+t*44,300+i,z-i*6,26,mixc('7a4a4a','4a3040',np.array(t))[()] if 0 else ('8a5048','7c4a4a','6e444a','624048','583a48','503648','4a3446','463244','423042')[i],.05+.16*t,soft=2.2,ragged=.3)
def fern(g,x,y,h,z,seed,fog=0.,lean=.1,n=11,cols=('1c2a24','3c5630','7c8a3c')):
    """나무고사리: 마디 진 줄기 끝에서 잎이 우산처럼 늘어진다"""
    R=np.random.default_rng(seed);p=[(x+lean*h*t*t+R.normal(0,.6),y-h*t,h*.040*(1.25-.5*t)+1.) for t in np.linspace(0,1,8)];bark(g,p,z,seed,'5a4038','2a1c24','8a6448',fog=fog,scale=.8);tx,ty=p[-1][0],p[-1][1];L=h*.52
    for i in range(n):
        a=-math.pi/2+(i-(n-1)/2)/(n-1)*math.pi*1.36+R.normal(0,.05);b=np.array([tx,ty]);m=b+np.array([math.cos(a),math.sin(a)*.8])*L*.52+(0,-L*.10);e=b+np.array([math.cos(a)*1.02,math.sin(a)*.55])*L+(0,L*.46*abs(math.cos(a)));q=bez(b,m,e,26);zz=z+4+6*(1-abs(i-(n-1)/2)/n*2);t=tube(g,[(u,v,.9*(1-.6*j/26)) for j,(u,v) in enumerate(q)],1);g.put(t[0],C(cols[1])*.8,round_n(t[2],t[3],t[4]),zz+.2,1,fog)
        D=[]
        for j in range(2,26):
            d=q[j]-q[j-1];an=math.atan2(d[1],d[0]);s=math.sin(j/26*math.pi)**.7*L*.17+1.
            for sd in(-1,1):t_=an+sd*1.05;u,v=q[j][0]+math.cos(t_)*s*.55,q[j][1]+math.sin(t_)*s*.55+s*.12;k=R.random();c=C(cols[1])*(1-k)+C(cols[2])*k if sd*math.cos(an)<0 else C(cols[0])*(1-k*.5)+C(cols[1])*k*.5;D.append([u,v,s*.62,max(.55,s*.17),t_,math.cos(t_)*.3,-.5,.8,*c,zz,1,fog,.3,.4,.2])
        dabs(g,D)
def far(g,on=None):
    X,Z=np.meshgrid(np.arange(0,W,1.),np.arange(0,120,1.));wx=(fbm(X,Z,26,26,61,3)-.5)*22;h=np.zeros(X.shape,np.float32)
    for px,pz,ph,pr in ((20,60,70,60),(80,50,46,46),(140,70,62,44),(200,50,34,40),(262,70,42,40),(320,60,30,36),(540,70,70,54)):q=np.hypot((X+wx-px)/pr,(Z-pz)/pr);h=np.maximum(h,ph*np.clip(1-q,0,1)**.94)
    h=h+ridged(X,Z,17,(30,15,8),.34)*np.clip(h/26,0,1)-4;h=cv2.GaussianBlur(erode(h,50000,7,ero=.22),(0,0),.8);L=Land(g,h,1.,0,HZ,7,-3000);r,D,V,N=L.region();r.m&=V>-1;f=fbm(r.X,V,10,6,31,3);g.put(r,mixc('8a5a50','4a2c38',f),(N[...,0]+(f-.5)*.4,N[...,1],N[...,2]),-3000-D,1,.46+.16*sm(0,110,D))
    top=volcano(g,430,176,250,-900,.10);smoke(g,430,top+4,-950)
    # 바다에 잠긴 거대한 물고기 뼈: 등뼈가 물 위로 활처럼 솟는다
    sp=lambda t:(286+214*t,HZ-8-118*math.sin(math.pi*min(1,t*.92+.10))**.8)
    for i in range(11):t=i/10*.94+.04;x,y=sp(t);hh=HZ-y;w=(1-t)*6+6;bone(g,[(x+5,y+4,3.2),(x-w*.2,y+hh*.35,3.6),(x+w*.2,y+hh*.72,3.),(x+w*1.3,HZ+2,2.2)],-70-i,420+i,.20,'d8c0a0','8a6050')
    for i in range(11):t=i/10*.94+.02;x,y=sp(t);hh=HZ-y;w=(1-t)*9+7;bone(g,[(x,y+3,4.2),(x-w*.9,y+hh*.35,4.6),(x-w*.5,y+hh*.74,3.8),(x+w*.9,HZ+2,2.6)],-40-i,440+i,.07,'f4e2c0','a87a58')
    for i in range(25):
        t=i/24;x,y=sp(t);rr=8.4-3.4*t;q=g.box(x-12,y-12,x+12,y+12);dq=np.hypot((q.X-x)/rr,(q.Y-y)/rr);g.put(q.sub(dq<1),mixc('f4e2c0','b08862',(dq>.55)*1.),((q.X-x)/rr,(q.Y-y)/rr-.2,.7),-30+(1-dq)*3,np.where(np.abs(dq-.55)<.09,.55,1),.06,line=1.)
        if i%2==0:bone(g,[(x,y-4,3.2-t),(x+5,y-20+8*t,2.4-t*.8),(x+13,y-31+12*t,1.)],-31,460+i,.06,'f4e2c0','a87a58')
    for i,(x,rx,ry,zz) in enumerate(((500,46,24,-22),(536,30,22,-14),(470,26,13,-12),(440,16,8,-8),(520,20,11,-6),(286,16,8,-20),(262,12,6,-22),(400,12,5,-6))):rock(g,x,HZ-ry*.26,rx,ry,60+i,zz,fog=.06,line=.7,floor=HZ,wet=HZ-2,moss=.14,mossc=('4a4a24','a8903c'),**K)
    fern(g,512,HZ-22,104,-13,501,.04,.10);fern(g,538,HZ-16,66,-9,502,.04,-.14);fern(g,474,HZ-10,48,-7,503,.05,-.20,9)
    fern(g,120,HZ,168,-60,504,.10,.12,13);fern(g,176,HZ,118,-56,505,.10,.16);fern(g,74,HZ,132,-66,506,.16,-.05)
    for x,y,s,sd,n,z in ((452,HZ-5,18,74,5,-3),(534,HZ-6,18,73,5,4),(484,HZ-4,14,75,5,0),(212,HZ+1,24,85,5,-50),(146,HZ+1,20,86,5,-48)):cluster(g,x,y,s,z,sd,n,.06,.5,'aae')
def ammonite(g,x,y,rad,z,seed,fog,flip=1):
    """암모나이트 화석"""
    r=g.box(x-rad*1.25,y-rad*1.25,x+rad*1.25,y+rad*1.25);dx,dy=(r.X-x)*flip,r.Y-y;q=np.hypot(dx,dy)/rad;a=np.arctan2(dy,dx);b=.42;k=(np.log(np.maximum(q,1e-3))/math.log(1/b)-a/(2*math.pi));f=k-np.floor(k);m=(q<1.0*b**(-0)*np.exp(math.log(1/b)*(a/(2*math.pi)-.5)*.999+.0)*1.0+.0)|(q<.42);u=(f-.5)*2;rib=np.abs(((a*13/(2*math.pi)+q*.9)%1)-.5)*2;rr=u*.8;nx,ny=np.cos(a)*rr*flip,np.sin(a)*rr;A=mixc('e8c898','8a5a40',np.clip(.25+.5*(rib<.34)+(fbm(r.X,r.Y,7,7,seed,3)-.5)*.8,0,1));g.put(r.sub(m),A,(nx-.15*(rib-.5),ny-.2,np.sqrt(np.clip(1-u*u,0,1))*.8+.25),z+np.sqrt(np.clip(1-u*u,0,1))*rad*.2,1-.55*(np.abs(u)>.86)-.25*(rib<.25),fog,line=1.1)
def under(s,on):
    g=s.u;f=lambda r:np.clip(.06+(1300-r.Y)/560.*.52,0,.90);v=0
    for p,sd,z in (([(-10,690),(20,700),(32,760),(18,830),(36,900),(26,960),(44,1030),(40,1100),(62,1160),(58,1220),(86,1270),(90,1330),(-10,1330)],5,-10),([(550,690),(524,700),(510,770),(526,840),(506,910),(516,980),(494,1040),(502,1110),(478,1170),(484,1230),(456,1280),(450,1330),(550,1330)],6,-12)):
        r=g.poly(p);wobble(r,sd,5.);A,n,k,h,th=stone_tex(r.X,r.Y,sd+20,(32.,26.),moss=.10,mossc=('4a3a20','a07a34'),**RK);g.put(r,A,n,z+h,1-.8*k,f(r),line=1.,thin=th);glow_crack(g,r,k,sd+20,.95,'ff8a2a',(50.,40.),.50)
    # 양쪽에서 굽어 드는 거대한 갈비뼈
    for i,(y0,hh,fo) in enumerate(((1290,420,.12),(1262,368,.26),(1240,316,.40),(1222,262,.54))):
        k=i*17;a=i*9
        for sd in(0,1):X=(lambda q:q) if sd==0 else (lambda q:540-q);rr=10.5-i*1.7;bone(g,[(X(70+k),y0+24,rr),(X(26+a),y0-hh*.28,rr*1.05),(X(20+a),y0-hh*.58,rr*.92),(X(62+k),y0-hh*.86,rr*.66),(X(112+k*1.1),y0-hh,rr*.26)],14-i*6,600+i*3+sd,fo,'f4e2c4','9a6a50')
    r=g.box(-1,1196,541,H);t=1252-10*(fbm(r.X,r.X*0,60,1,95,3)-.5)*2-20*sm(150,-10,r.X)-22*sm(400,550,r.X);d=r.Y-t;N=((fbm(r.X,r.Y,34,8,96,3)-.5)*1.7,-.78-(fbm(r.X,r.Y,12,3.,97,2)-.5)*1.4,.62);A=mixc('b8845c','5a3430',np.floor(np.clip(fbm(r.X,r.Y,24,7,98,3)*1.4-.2,0,.99)*4)/3);g.put(r.sub(d>0),A,N,16,1,.06+.36*sm(40,0,d))
    fo=.06      # 입을 벌린 머리뼈가 모래에 반쯤 묻혀 있다
    bone(g,[(196,1316,9),(258,1322,11),(322,1308,11),(362,1274,9)],20,252,fo,'f0dcb8','a07454');[g.put(g.poly([(206+i*13,1313+i*.2),(214+i*13,1313+i*.2),(211+i*13,1292-(i%2)*4)]),'fff4dc',(.2,-.1,.9),21,1,fo,line=1.) for i in range(9)]
    sk=g.poly(spline([(180,1272),(186,1246),(212,1218),(252,1192),(300,1173),(340,1176),(364,1200),(372,1234),(358,1260),(326,1266),(296,1278),(262,1289),(214,1293),(190,1288)],8,True));u,w=(sk.X-284)/92,(sk.Y-1232)/56;A=mixc('fae8c8','a87c5c',np.clip((fbm(sk.X,sk.Y,16,12,250,3)-.36)*1.6+np.clip(w,0,1)*.4,0,1));g.put(sk,A,(u*.7,w*.8-.15,.7),24,1-.4*(fbm(sk.X,sk.Y,20,2.2,251,2)>.70),fo,line=1.3)
    for x,y,a,b,e in ((312,1216,19,17,1),(228,1246,9,6,0),(346,1232,7,13,0)):q=g.box(x-a-1,y-b-1,x+a+1,y+b+1);dq=np.hypot((q.X-x)/a,(q.Y-y)/b);g.put(q.sub(dq<1),'1a0c10',(0,0,1),25,.5,fo,emis=LAVA*(np.clip(1-np.hypot((q.X-x+1)/a,(q.Y-y-1)/b)*2.1,0,1)[...,None]*1.3) if e else None,line=1.,zt=40)
    for i in range(12):x=192+i*12.6;y=1291-i*1.9-(i>8)*2;g.put(g.poly([(x,y-2),(x+9,y-3),(x+4,y+15-(i%3)*3)]),'fff4dc',(.2,.1,.9),26,1,fo,line=1.)
    g.lit.append((312,1216,40,LAVA*.7,60))
    for x,y,q,sd,fl,fo_ in ((118,1278,24,1,1,.08),(430,1292,30,2,-1,.04),(64,1302,14,3,-1,.04),(478,1262,15,4,1,.12),(150,1306,11,5,1,.03)):ammonite(g,x,y,q,30+sd,700+sd,fo_,fl)
    for x,y,s_,sd,n,z,fo_ in ((30,1120,26,301,6,18,.28),(12,1000,22,302,5,4,.46),(88,1262,34,303,7,28,.08),(508,1130,28,304,6,18,.26),(530,1010,22,305,5,4,.44),(500,1262,38,306,7,28,.08),(390,1306,18,308,5,40,.05),(14,880,16,310,4,1,.62),(530,880,16,311,4,1,.62)):cluster(g,x,y,s_,z,sd,n,fo_,.5,'aae',spread=.5 if y<1200 else 1.)
    for x,y,s_,sd,fo_ in ((28,1122,27,1,.28),(10,1002,23,2,.46),(512,1132,30,3,.26),(534,1012,23,4,.44)):rock(g,x,y+s_*.34,s_*1.15,s_*.46,400+sd,19,fog=fo_,line=1.,**K)
def make():
    s=Scene(HZ,WL,W,H);far(s.g);under(s,1);f=Scene(HZ,WL,W,H);far(f.g);return [(s,f)]
TIMES=[D_(env=Env((-.20,-.50,.62),(1.18,.66,.42),(.62,.34,.44),(.58,.26,.20),'a04838',steps=(.10,.34,.62,.86),rim='ffc070'),fog2='ff9a50',sky=[(0,'1c0c20'),(150,'4a1a2c'),(300,'94302c'),(440,'e0652c'),(546,'ffc468')],haze=('ffd070',.45,540,46),water=D_(stops=[(0,'e0783a'),(.28,'8a3430'),(1,'421a2a')],refl=(.74,.28),spark='ffd090',sunx=360,sunc='ffdc90',edge='ffc888'),deep=[(WL,'8a4434'),(760,'643034'),(950,'442230'),(1180,'2c1626'),(H,'1e0f1e')],uenv=Env((.15,-.9,.38),(1.02,.72,.52),(.44,.28,.40),(.42,.20,.16),'442230',rim='ffc880'),line='ffcf98',star=.6,star_top=150)]
if __name__=='__main__':
    sky,land=export(sys.modules['__main__'],(0,),int(os.environ.get('K','200')))[0];h,w=land.shape[:2];common.png(np.dstack([(np.clip(merge(sky,land),0,1)*255+.5).astype(np.uint8)]),sys.argv[1]);print(w,h)
