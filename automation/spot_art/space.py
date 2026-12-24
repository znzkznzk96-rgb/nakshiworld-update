# 6번 우주 바다: 로켓이 내려앉은 바위 잔교. 하늘엔 고리 두른 가스 행성과 부서진 달, 수평선엔 돔 기지와 전파 접시
from rift import crystal,cluster,float_rock,RK
from crag import *
from scene import *
import common
W,H,HZ,WL,DECK=616,1504,642,858,706
ROCK=234   # 바위가 물에 닿는 자리
ZF=1000.;PC=(392.,428.);PR=156.
K_={k:v for k,v in RK.items() if k!='stain'}
def planet(g):
    cx,cy=PC;R=PR;r=g.box(cx-R-2,cy-R-2,cx+R+2,cy+R+2);X,Y=(r.X-cx)/R,(r.Y-cy)/R;q=np.hypot(X,Y);z=np.sqrt(np.clip(1-q*q,0,1));a=-.30;u=X*math.cos(a)+Y*math.sin(a);v=-X*math.sin(a)+Y*math.cos(a);lat=np.arcsin(np.clip(v*.96-z*.24,-1,1));lon=np.arctan2(u,v*.24+z*.96)
    p,l=lon*2.2,lat*5.2;w1=fbm(p*1.,l*2.6,1.,1.,5,4)-.5;w2=fbm(p*2.6+w1*2.4,l*3.4+w1*2.2,1.,1.,9,4)-.5;b=l+w1*.95+w2*.42;t=fbm(b*0+3.1,b*1.55,1.,1.,13,3);band=np.clip(.10+(t-.24)*1.75+w2*.26,0,.999)
    for (la,lo,sa,sb,k) in ((.30,.10,.30,.135,1.),(-.42,-.62,.17,.075,.8),(.62,-.45,.13,.06,.7),(-.12,.74,.14,.06,.7)):   # 큰 소용돌이
        dx,dy=(lon-lo)/sa,(lat-la)/sb;d=np.hypot(dx,dy);an=np.arctan2(dy,dx);sw=.5+.5*np.sin(an*2+d*9+w2*4);e=sm(1.25,.85,d)*k;band=band*(1-e)+(.52+.44*sw*(1-d*.35)+w2*.2)*e;rr=np.exp(-((d-1.18)/.14)**2)*.5*k;band=band*(1-rr)+.10*rr
    ra=np.array([hx(c) for c in ('2a1650','4c2478','7a3490','b0488e','e06a84','f89a80','ffc89a','fff0d0')]);f=np.clip(band,0,.999)*7;i=f.astype(int);fr=(f-i)[...,None];fr=np.clip((fr-.5)*2.6+.5,0,1);A=ra[i]*(1-fr)+ra[np.minimum(7,i+1)]*fr;A=A*(1+(fbm(p*6,l*20,1.,1.,21,2)-.5)*.22)[...,None]
    # 고리 그림자
    ca,sa=math.cos(-.27),math.sin(-.27);ux,uy=X*ca+Y*sa,-X*sa+Y*ca;el=np.hypot(ux,(uy-.13)/.20);sh=(el>1.16)&(el<1.62)&(uy>.02);A=np.where(sh[...,None],A*.62+C('3a2078')*.26,A);g.put(r.sub(q<1),A,(X*.96,Y*.96,z+.16),-5000+z*20,1,0.,thin=.45)
def rings(g):
    cx,cy=PC;R=PR;ca,sa=math.cos(-.27),math.sin(-.27);r=g.box(cx-R*1.95,cy-R*.9,cx+R*1.6,cy+R*.9);X,Y=(r.X-cx)/R,(r.Y-cy)/R;ux,uy=X*ca+Y*sa,-X*sa+Y*ca;el=np.hypot(ux,uy/.20);an=np.arctan2(uy/.20,ux);n=fbm(el*0+.5,el*26,1.,1.,31,3);gap=(np.abs(el-1.50)<.020)|(np.abs(el-1.335)<.009)|(np.abs(el-1.72)<.012)|(n<.22);m=(el>1.24)&(el<1.86)&~gap;k=np.clip((n-.2)*1.6,0,1);ed=fbm(an*24,el*60,1.,1.,33,2);m&=ed>.16+.34*sm(1.66,1.86,el);A=mixc('8a5aa8','ffe6c4',k);A=np.where((np.abs(el-1.60)<.045)[...,None],C('9ae0f0')*.9,A);A=A*(.84+.3*(ed>.55))[...,None];bk=uy<0;q=np.hypot(X,Y);sd=bk&(q<1.0)|(bk&(ux<-.1)&(ux>-1.3)&(np.abs(uy)<.0));g.put(r.sub(m&~bk),A,(0,-.55,.8),-4900,1,0.);g.put(r.sub(m&bk&(q>=1)),A*.86,(0,-.55,.8),-5100,1,0.)
def broken_moon(g,on):
    cx,cy,R=150.,388.,35.;r=g.box(cx-R-1,cy-R-1,cx+R+2,cy+R+1);x,y=(r.X-cx)/R,(r.Y-cy)/R;q=np.hypot(x,y);ct=(r.X-cx)-(4+7*(fbm(r.Y,r.Y*0,7,1,41,3)-.5)*2-(r.Y-cy)*.16);H=np.zeros(x.shape,np.float32);ra=np.random.default_rng(4)
    for i in range(16):s=ra.choice([.08,.13,.2]);an=ra.uniform(1.7,4.6);d=math.sqrt(ra.random())*.9;e=np.hypot(x-math.cos(an)*d,y-math.sin(an)*d)/s;H+=s*(np.exp(-((e-1)/.24)**2)*.5-np.clip(1-e*e,0,1)*.7)
    gy,gx=np.gradient(H);f=S*R;z=np.sqrt(np.clip(1-q*q,0,1));A=mixc('d8dcee','a4acc8',fbm(r.X,r.Y,9,9,42,3));g.put(r.sub((q<1)&(ct<0)),A,(x*.9-gx*f*1.3,y*.9-gy*f*1.3,z+.2),-4700+z*10,1,.06,line=.5);ins=(q<1)&(ct>=0)&(ct<6);g.put(r.sub(ins),mixc('5a4a78','8a5a80',fbm(r.X,r.Y,3,4,43,2)),(.6,.1,.7),-4705,.8,.06,emis=C('ff7a5a')*(np.clip(1-ct/5.,0,1)*(.9 if on else .4))[...,None])
    for i in range(24):
        a=ra.uniform(-.75,.75);d=R*ra.uniform(.35,2.5);s=ra.uniform(1.6,6.5)*(1-.5*(d/(R*2.5)));rock(g,cx+7+math.cos(a)*d,cy+math.sin(a)*d*.85,s,s*ra.uniform(.7,1.),int(ra.integers(1e6)),-4690+i*.1,'c0c8e0','6a7098',None,fog=.06,line=.35)
def dish(g,x,y,z,fog,on):
    """전파 접시"""
    for a,b in (((x-10,y),(x-3,y-34)),((x+12,y),(x+1,y-34)),((x+1,y),(x-1,y-34))):t=tube(g,[a+(1.5,),b+(1.2,)],1);g.put(t[0],'a8b0c4',round_n(t[2],t[3],t[4]),z+1,1,fog,line=.5)
    for i in range(3):t=tube(g,[(x-9+i*2.4,y-6-i*9,1.05),(x+10-i*3,y-12-i*9,1.05)],1);g.put(t[0],'8a94ac',round_n(t[2],t[3],t[4]),z+1.2,1,fog)
    a=-.62;ca,sa=math.cos(a),math.sin(a);cx,cy=x-3,y-50;r=g.box(cx-38,cy-38,cx+38,cy+38);u,v=(r.X-cx)*ca+(r.Y-cy)*sa,-(r.X-cx)*sa+(r.Y-cy)*ca;Rr=32.;bk=(np.hypot(u/Rr,v/17.)<1)&(v>-2);g.put(r.sub(bk),mixc('9aa4bc','6a7490',np.clip(v/17,0,1)*.8+(np.abs((u/6.4)%1-.5)>.42)*.3),(u/Rr*.8*ca-.3,v/17*.7+.1,.6),z+2,1,fog,line=.7);el=np.hypot(u/Rr,(v+1.5)/7.2);rb=(np.abs(((np.arctan2((v+1.5)/7.2,u/Rr))*12/math.pi)%1-.5)>.43)|(np.abs(el-.55)<.05);A=np.where((el>.93)[...,None],C('f4f6fc'),np.where(rb[...,None],C('a8b2c8'),mixc('e4e8f4','8a96b4',np.clip(.5-u/Rr*.35+(v+1.5)/7.2*.4,0,1))));g.put(r.sub(el<1),A,(-u/Rr*.5+.2,-.7,.6),z+6,np.where(el>.93,1,.92),fog,line=.6)
    tip=(cx+22*sa*-1*-1*0+cx*0+ (0),0);F=lambda u,v:(cx+u*ca-v*sa,cy+u*sa+v*ca);fp=F(0,-26)
    for q in (F(-26,-4),F(26,-4),F(0,2)):t=tube(g,[q+(1.,),fp+(1.,)],1);g.put(t[0],'c8d0e0',round_n(t[2],t[3],t[4]),z+7,1,fog)
    b=g.box(fp[0]-4,fp[1]-4,fp[0]+4,fp[1]+4);d=np.hypot(b.X-fp[0],b.Y-fp[1]);g.put(b.sub(d<2.8),'ff6a5a',((b.X-fp[0])/3,(b.Y-fp[1])/3,.6),z+8,1,fog,emis=C('ff5040')*(1. if on else .35),line=.5);on and g.lit.append((fp[0],fp[1],z+20,C('ff6050')*.9,30))
def habitat(g,x,y,rx,ry,z,fog,on,seed):
    """유리 돔 기지"""
    r=g.box(x-rx-2,y-6,x+rx+2,y);g.put(r,np.where(((r.X-x)%9<1.)[...,None],C('8a94ac'),C('d4dae6')),(0,-.1,1),z+2,1,fog,line=.5);g.put(g.box(x-rx-2,y-3.4,x+rx+2,y-2),'e86a4a',(0,0,1),z+2.4,1,fog)
    R=np.random.default_rng(seed);[tree(g,x+a*rx,y-5,ry*R.uniform(.4,.7),rx*.36,seed+i,z-2,('1f6a58','4ca068','a8e08a'),fog=fog,leaf=(1.3,.9)) for i,a in enumerate((-.5,0.,.5))]
    r=g.box(x-rx,y-6-ry,x+rx,y-6);u,v=(r.X-x)/rx,(y-6-r.Y)/ry;q=u*u+v*v;lon=np.arcsin(np.clip(u/np.sqrt(np.clip(1-v*v,1e-3,1)),-1,1));rib=(np.abs((lon/math.pi*4+.5)%1-.5)>.5-1.5/rx)|(np.abs(v-.52)<1./ry)|(np.sqrt(q)>1-2./ry);g.put(r.sub((q<1)&~rib),mixc('a8dcf4','d8f4ff',np.clip(.5-u*.5+v*.2,0,1)),(u*.8,-v*.8,.5),z-6,1,min(1,fog+.16),emis=None if not on else C('ffd890')*.30);hl=(np.hypot(u+.42,v-.52)<.16);m=(q<1)&(rib|hl);A=np.where(rib[...,None],C('dce6f4'),C('ffffff'));g.put(r.sub(m),A,(u*.9,-v*.9,.4),z+4,1,fog,line=.3);on and g.lit.append((x,y-6-ry*.4,z+6,C('ffd890')*1.3,rx*1.9))
def far(g,on=None):
    planet(g);rings(g);broken_moon(g,on);gl=.62 if on else .20
    X,Z=np.meshgrid(np.arange(0,W,1.),np.arange(0,120,1.));wx=(fbm(X,Z,26,26,61,3)-.5)*22;h=np.zeros(X.shape,np.float32)
    for px,pz,ph,pr in ((300,60,54,52),(352,60,40,40),(240,50,30,36),(410,70,34,44),(560,60,66,56),(610,50,60,50),(170,50,24,36),(100,60,36,44),(480,80,40,50)):q=np.hypot((X+wx-px)/pr,(Z-pz)/pr);h=np.maximum(h,ph*np.clip(1-q,0,1)**.94)
    h=h+ridged(X,Z,17,(30,15,8),.34)*np.clip(h/26,0,1)-4;h=cv2.GaussianBlur(erode(h,50000,7,ero=.22),(0,0),.8);L=Land(g,h,1.,0,HZ,7,-3000);r,D,V,N=L.region();r.m&=V>-1;f=fbm(r.X,V,10,6,31,3);g.put(r,mixc('9a88d4','6a5ab0',f),(N[...,0]+(f-.5)*.4,N[...,1],N[...,2]),-3000-D,1,.36+.18*sm(0,110,D))
    for i,(x,rx,ry,zz) in enumerate(((470,48,24,-30),(524,30,18,-26),(430,26,14,-24),(556,18,12,-20),(496,24,13,-14),(446,20,10,-12),(408,12,7,-12))):rock(g,x,HZ-ry*.24,rx,ry,60+i,zz,fog=.08,line=.6,floor=HZ,wet=HZ-2,moss=.10,mossc=('5a48a8','a880e0'),**K_)
    dish(g,486,HZ-26,-10,.06,on);habitat(g,442,HZ-18,21,18,4,.07,on,71);habitat(g,526,HZ-17,15,13,4,.07,on,75)
    r=g.box(464,HZ-30,510,HZ-14);win=(np.abs(((r.X-466)/8.)%1-.5)<.27)&(r.Y>HZ-27)&(r.Y<HZ-21);A=np.where(win[...,None],C('2a3458'),C('ccd2e0')*(.92+.12*fbm(r.X,r.Y,8,5,72,2))[...,None]);A=np.where(((r.Y>HZ-19.4)&(r.Y<HZ-17.6))[...,None],C('e86a4a'),A);g.put(r,A,(.1,-.1,1),2,1,.06,line=.5,emis=np.where(win[...,None],C('ffd070')*1.,0) if on else None);g.put(g.box(462,HZ-32,512,HZ-29.4),'eef0f6',(0,-.6,.8),3,1,.06,line=.4);[rock(g,x,HZ-rx*.42,rx,rx*.62,sd,14,fog=.08,line=.5,floor=HZ,wet=HZ-1,**K_) for x,rx,sd in ((424,14,161),(448,17,162),(472,15,163),(496,18,164),(520,16,165),(543,14,166))];on and g.lit.append((487,HZ-22,20,C('ffc870')*.9,40))
    t=tube(g,[(560,HZ-8,1.2),(560,HZ-58,.95)],1);g.put(t[0],'c0c8dc',round_n(t[2],t[3],t[4]),-18,1,.06);[g.put(g.box(560-a,HZ-b-.85,560+a,HZ-b+.85),'c0c8dc',(0,-.3,.9),-17.6,1,.06) for a,b in ((6,30),(4.4,42),(3,52))];b=g.box(556,HZ-63,564,HZ-55);d=np.hypot(b.X-560,b.Y-HZ+59.4);g.put(b.sub(d<1.9),'ff5a4a',(0,0,1),-17,1,.05,emis=C('ff4838')*(1. if on else .3))
    for x,y,s,sd,n,z,f in ((286,HZ+1,42,81,8,-60,.10),(334,HZ+1,20,82,6,-50,.12),(584,HZ+1,52,83,8,-40,.08),(560,HZ,20,84,5,-14,.08),(410,HZ,14,85,5,-10,.08),(214,HZ+1,16,86,5,-60,.16),(536,HZ,12,87,4,-9,.08)):cluster(g,x,y,s,z,sd,n,f,gl)
    for x,rx,sd in ((276,14,91),(300,11,92),(330,9,93),(576,16,94),(600,14,95),(214,8,96)):rock(g,x,HZ-rx*.2,rx,rx*.55,sd,-12,fog=.10,line=.45,floor=HZ,wet=HZ-1,**K_)
def metal(g,p,n,z,seed,alb='c4ccdc',line=.9,rust=.3,panel=None,emis=None,holes=()):
    r=g.poly(p,holes);a=C(alb)*(.92+.14*fbm(r.X,r.Y,9,9,seed,3))[...,None];k=sm(.60,.74,fbm(r.X,r.Y,3,10,seed+1,3))*rust;a=a*(1-k[...,None])+C('7a4a3c')*k[...,None];oc=np.ones(r.X.shape,np.float32)
    if panel:q=(((r.X-p[0][0])%panel[0]<.7)|((r.Y-p[0][1])%panel[1]<.7));oc=np.where(q,.55,1)
    g.put(r,a,n,z,oc,0,line=line,emis=emis);return r
def rocket(g,cx,on):
    """착륙한 로켓"""
    b=DECK-16;h=214;r=g.box(cx-38,b-h-6,cx+38,b);v=(b-r.Y)/h;hw=np.where(v<.56,26-4.*((.56-v)/.56)**2,26*np.sqrt(np.clip(1-(np.clip(v-.56,0,1)/.445)**2.1,0,1)));u=(r.X-cx)/np.maximum(hw,1e-3);m=(np.abs(u)<1)&(v>0);s=np.arcsin(np.clip(u,-1,1))*26;A=C('e8ebf2')*(.93+.10*fbm(r.X,r.Y,12,18,51,3))[...,None];nose=v>.72;A=np.where(nose[...,None],C('e8603a')*(.90+.16*fbm(r.X,r.Y,9,9,52,2))[...,None],A);bd=((v>.695)&(v<.72))|((v>.20)&(v<.225));A=np.where(bd[...,None],C('4a5470'),A);st=(v>.225)&(v<.275);A=np.where(st[...,None],C('e8603a'),A);ck=((np.floor((v-.12)/.025)+np.floor(s/6.5))%2==0)&(v>.12)&(v<.17);A=np.where(((v>.12)&(v<.17))[...,None],np.where(ck[...,None],C('2c3450'),C('f0f2f8')),A);d=sm(.58,.72,fbm(s,r.Y,2.,26,53,3))*np.clip(1-v*1.1,0,1)*.4;A=A*(1-d[...,None])+C('6a5a58')*d[...,None];sc=np.exp(-(v/.10)**2)*.5;A=A*(1-sc[...,None])+C('3a3038')*sc[...,None];pn=(np.abs(((r.Y-b)/27.)%1-.5)>.482)|((np.abs((s/13.+.5)%1-.5)>.47)&(v<.70));rv=(np.abs(((r.Y-b)/27.)%1-.5)>.43)&(np.abs((s/4.2)%1-.5)<.17);A=np.where((rv&~pn)[...,None],A*.76,A);g.put(r.sub(m),A,(u*.95,-np.clip((v-.56)/.44,0,1)*.45,np.sqrt(np.clip(1-u*u,0,1))+.1),ZF-20+np.sqrt(np.clip(1-u*u,0,1))*18,1-.45*pn,0,line=1.1)
    for yy,q in ((b-h*.60,12.5),(b-h*.40,8.6)):   # 둥근 창
        w=g.box(cx-q-2,yy-q-2,cx+q+2,yy+q+2);d=np.hypot(w.X-cx,w.Y-yy);an=np.arctan2(w.Y-yy,w.X-cx);rg=d>q*.70;A=np.where(rg[...,None],C('e8b84a'),C('2a5a9c'));bl=rg&(np.abs((an*8/(2*math.pi))%1-.5)<.10);A=np.where(bl[...,None],C('8a6428'),A);sh=(np.abs((w.X-cx)*.7+(w.Y-yy)*.7+q*.25)<q*.13)&~rg;A=np.where(sh[...,None],C('d8f4ff'),A);g.put(w.sub(d<q),A,(np.where(rg,(d/q-.85)*5*np.cos(an),0),np.where(rg,(d/q-.85)*5*np.sin(an)-.2,-.1),.8),ZF+6-(~rg)*3,1,0,line=1.,emis=None if not on else np.where(rg[...,None],0,C('ffd880')*(1.05-.5*(d/q))[...,None]))
    if on:g.lit.append((cx+4,b-h*.6,ZF+30,C('ffd080')*1.1,70))
    for s_ in (-1,1):   # 날개
        p=[(cx+s_*22,b-86),(cx+s_*34,b-64),(cx+s_*45,b-26),(cx+s_*47,DECK+1),(cx+s_*35,DECK-3),(cx+s_*30,b-14),(cx+s_*21,b-22)];r=g.poly(p);k=np.clip((np.abs(r.X-cx)-22)/25,0,1);A=C('e8603a')*(.90+.18*fbm(r.X,r.Y,8,10,54,3))[...,None];A=np.where((np.abs(k-.30-(r.Y-b+50)*.004)<.05)[...,None],C('f8d0a0'),A);g.put(r,A,(s_*.55,-.12,.8),ZF-12,1,0,line=1.1)
    r=g.poly([(cx-5,b-62),(cx+5,b-62),(cx+6,DECK+1),(cx-6,DECK+1)]);u=(r.X-cx)/6;g.put(r,C('d8522e')*(.92+.14*fbm(r.X,r.Y,3,12,55,2))[...,None],(u*.8,0,.7),ZF+8+(1-u*u)*3,1,0,line=1.1)
    r=g.poly([(cx-13,b-1),(cx+13,b-1),(cx+18,b+13),(cx-18,b+13)]);u=(r.X-cx)/18;k=((r.Y-b)/3.6)%1;g.put(r,C('6a7490')*(.8+.3*(k<.5))[...,None],(u*.9,-.1,.6),ZF-14+(1-u*u)*6,1-.4*(k>.85),0,line=1.);t=tube(g,[(cx,b-h+1,1.6),(cx,b-h-16,.8)],1);g.put(t[0],'dfe4ee',round_n(t[2],t[3],t[4]),ZF,1,0,line=.8);q=g.box(cx-5,b-h-23,cx+5,b-h-13);d=np.hypot(q.X-cx,q.Y-b+h+18);g.put(q.sub(d<2.9),'ff6a50',((q.X-cx)/3,(q.Y-b+h+18)/3-.1,.6),ZF+1,1,0,emis=C('ff5040')*(1. if on else .3),line=.9);on and g.lit.append((cx,b-h-18,ZF+20,C('ff6048')*1.2,44))
    # 물고기 무늬
    x,y=cx,b-h*.735-9;r=g.box(x-10,y-6,x+11,y+7);m=(((r.X-x+1.4)/6.6)**2+((r.Y-y)/3.7)**2<1)|((r.X>x+3.6)&(r.X<x+8.6)&(np.abs(r.Y-y)<(r.X-x-2.6)*.62));ey=np.hypot(r.X-x+4.6,r.Y-y+.7)<.95;b_=(slice(r.y0,r.y1),slice(r.x0,r.x1));g.tint(r.sub(m&~ey&(g.Z[b_]>ZF-20)),'fff4e0',.95)
def front(g,on):
    """바위 섬 위의 금속 잔교"""
    T=DECK+10;rk=[(-10,T+12),(238,T+12),(256,T+24),(258,T+44),(248,T+66),(252,T+88),(240,T+112),(ROCK,WL+6),(-10,WL+6)];cliff(g,rk,ZF-16,21,(34.,30.),moss=.14,mossc=('5a48a8','a880e0'),rough=3.5,line=1.1,shade_=lambda X,Y:np.clip(1.05-(Y-T-20)/260.,.62,1),alb='8a7cc8',dark='3e3278',warm='c08ac0',glow=1.1 if on else .8)
    for x,y,rx,ry,sd in ((224,WL-3,20,13,31),(196,WL+1,15,9,32),(248,WL,11,7,33),(20,WL-1,24,14,34)):rock(g,x,y,rx,ry,sd,ZF-4,line=1.,floor=WL+4,wet=WL-3,**K_)   # 물가에 물린 바위
    if on:[g.lit.append((x,y,ZF+22,C('50d8ff')*.6,46)) for x,y in ((60,T+60),(170,T+52),(110,T+104))]
    gl=.55 if on else .20
    for x,y,s,sd,n,z in ((230,T+22,17,101,6,ZF-22),(30,WL-10,17,103,5,ZF+4),(206,WL-7,13,104,4,ZF+4)):cluster(g,x,y,s,z,sd,n,0.,gl)
    # 갑판
    for i in range(18):x=-10+i*14;r=g.poly([(x,T),(x+13.6,T),(x+22.6,T-17),(x+9,T-17)]);k=((r.X-x)%4.4<.9)&((r.Y-T)%4.<1.6)&(i%3==1);g.put(r,C('aeb8cc')*(.90+.16*fbm(r.X,r.Y,9,4,i+60,3))[...,None]*np.where(k,.7,1.)[...,None],(0,-.94,.34),ZF,1,0,line=.7)
    x1=-10+18*14;r=g.poly([(-10,T),(x1,T),(x1,T+13),(-10,T+13)]);k=((r.X+r.Y)/9.)%2<1;A=np.where(k[...,None],C('f2c230'),C('2c2a3c'))*(.92+.12*fbm(r.X,r.Y,8,6,81,3))[...,None];sc=sm(.62,.72,fbm(r.X,r.Y,4,3,82,3))*.6;A=A*(1-sc[...,None])+C('8a8078')*sc[...,None];g.put(r,A,(0,-.05+((r.Y<T+2)*-.6)+((r.Y>T+11)*.5),1),ZF+2,1,0,line=1.);metal(g,[(x1,T),(x1+9,T-17),(x1+9,T-4),(x1,T+13)],(.92,0,.4),ZF+1,83,'8a94ac')
    for x in (32,106,180):r=g.box(x-7,T+3.4,x+7,T+9.6);u=(r.X-x)/7;g.put(r,np.where((np.abs(u)>.80)[...,None],C('5a6480'),C('8af8ec')),(0,-.1,1),ZF+4,1,0,line=.9,emis=np.where((np.abs(u)>.80)[...,None],0,C('70f0e4')*(1. if on else .45)));on and g.lit.append((x,T+7,ZF+14,C('60e8dc')*.8,36))
    for x in (58,140,222):metal(g,[(x-6,T+13),(x+6,T+13),(x+4,T+30),(x-4,T+30)],(.1,0,1),ZF+1,84+x,'7a849c');nail(g,x,T+20,ZF+3,0,1.1)
    # 끝 기둥의 둥근 등
    t=tube(g,[(237,DECK+2,3.2),(237,DECK-32,2.8)],1);g.put(t[0],'9aa4bc',round_n(t[2],t[3],t[4]),ZF+4,1,0,line=1.);[ring_(g,237,y,4.6,3.,ZF+7) for y in (DECK-2,DECK-30)];r=g.box(225,DECK-54,249,DECK-30);d=np.hypot(r.X-237,r.Y-DECK+40)/8.8;hl=np.hypot(r.X-233.6,r.Y-DECK+43.6)<2.;g.put(r.sub(d<1),np.where(hl[...,None],C('ffffff'),C('8af4ec')),((r.X-237)/9,(r.Y-DECK+40)/9,.6),ZF+8+np.sqrt(np.clip(1-d*d,0,1))*4,1,0,line=1.1,emis=C('78f0e8')*(1.05 if on else .35)*np.clip(1.2-d*.5,0,1)[...,None])
    rocket(g,83,on)
    # 짐: 산소통, 공구함, 깃발
    for i,x in enumerate((124+0,)):pass
    for x,c in ((205,'e8603a'),(214,'4a9ab8')):r=g.box(x-5,DECK-27,x+5,DECK);u=(r.X-x)/4.6;v=(DECK-r.Y)/26;m=(np.abs(u)<1)&(v<1-.10*u*u*2)&(v>0);A=np.where((np.abs(v-.62)<.05)[...,None],C('f0f2f8'),C(c)*(.92+.12*fbm(r.X,r.Y,3,8,86,2))[...,None]);g.put(r.sub(m),A,(u*.95,-.6*(v>.88),np.sqrt(np.clip(1-u*u,0,1))+.1),ZF+3+(1-u*u)*2,1,0,line=1.1);g.put(g.box(x-1.4,DECK-31,x+1.4,DECK-25.6),'c8ccd8',(0,-.3,.9),ZF+4,1,0,line=.9)
    crate(g,178,DECK+1,20,7,14,ZF+2,87,alb='4a9a8c',rows=2,lid=False)
    t=tube(g,[(226,DECK+1,1.2),(226,DECK-78,.9)],1);g.put(t[0],'d8dce8',round_n(t[2],t[3],t[4]),ZF-3,1,0,line=.8);r=cloth(g,[(227,DECK-77),(258,DECK-74),(256,DECK-64),(259,DECK-54),(227,DECK-56)],(.15,-.1,.95),ZF-3,'4a6adc',88,(0,1),scale=5.,amp=.9,line=1.);x,y=241,DECK-65.5;m=(((r.X-x+1)/6.6)**2+((r.Y-y)/3.8)**2<1)|((r.X>x+3.8)&(r.X<x+8.8)&(np.abs(r.Y-y)<(r.X-x-2.8)*.62));g.tint(r.sub(m&~(np.hypot(r.X-x+4.4,r.Y-y+.7)<.9)),'fff0d0',.95)
def ring_(g,x,y,rad,h,z,fog=0.,alb='c4ccdc'):r=g.box(x-rad,y-h/2,x+rad,y+h/2);u=(r.X-x)/rad;v=(r.Y-y)/h*2;g.put(r.sub(np.abs(u)<1),alb,(u*.9,v*.6-.1,.6),z,1,fog,line=.9)
def under(s,on):
    g=s.u;gl=.55 if on else .28
    r=g.poly([(-10,WL-6),(260,WL-6),(255,WL+8),(238,WL+20),(214,WL+36),(200,WL+60),(162,WL+84),(150,WL+112),(118,WL+134),(108,WL+176),(80,WL+210),(76,WL+252),(50,WL+296),(40,WL+350),(12,WL+400),(-10,WL+440)]);wobble(r,41,5.);A,n,k,h,th=stone_tex(r.X,r.Y,42,(34.,38.),moss=.16,mossc=('5a48a8','a880e0'),alb='8a7cc8',dark='3e3278');g.put(r,A,n,-8+h*.3,1-.8*k,np.clip(.14+(r.Y-WL)/470.,0,.86),line=1.,thin=th);glow_crack(g,r,k,42,.9 if on else .55,size=(40.,34.),cut=.52)
    for x,y,w,d,f,sd,k in ((546,996,44,32,.60,2,-1),(516,1160,60,44,.52,3,1),(150,1236,46,34,.64,8,-1),(300,1112,30,22,.70,5,1)):float_rock(g,x,y,w,d,0,300+sd,on,'cpv',k,f,(.30,.55),(.16,.40))
    for x,y,s_,sd,n,z,fo in ((36,1480,62,331,8,6,.24),(90,1496,34,332,6,8,.20),(590,1476,70,333,8,6,.24),(530,1498,38,334,6,8,.20)):rock(g,x,y+10,s_*.7,s_*.4,sd+20,z-3,fog=fo,line=1.,**K_);cluster(g,x,y,s_,z,sd,n,fo,gl,spread=.66)
def build(s,on=None):far(s.g,on);front(s.g,on);under(s,on)
def make():
    o=[]
    for on in (None,'ffc860'):s=Scene(HZ,WL,W,H);build(s,on);f=Scene(HZ,WL,W,H);far(f.g,on);o.append((s,f))
    return o
def small_moon(i):
    n=40;m=common.moon_art(34,9);e=TIMES[i]['env'];return finish(shade(m,e,jitter=.12)*np.array([1.,1.,1.06],np.float32),(m.Z>-9e5).astype(np.float32),20)
def beam(seed,w=196,h=236,slant=.40):
    """물속으로 비껴 드는 빛줄기 한 다발(도트 단위). 네 가장자리 모두 스러진다"""
    y,x=np.mgrid[0:h,0:w].astype(np.float32);R=np.random.default_rng(seed);v=np.zeros((h,w),np.float32);t=y/h;u=x-slant*y
    for i in range(7):c,q,L=10+13*i+R.uniform(-5,5),R.uniform(1.4,5.),R.uniform(.45,1.);v+=R.uniform(.25,.95)*np.exp(-((u-c)/(q*(1+t*.9)))**2)*np.clip(1-t/L,0,1)**1.1
    v=v*sm(0,16,y)*sm(0,8,x)*sm(w-1,w-9,x);q=np.clip(np.round(np.clip(v,0,1)*7+np.tile(B4,(h//4+1,w//4+1))[:h,:w]*.8)/7,0,1);return np.dstack([np.full((h,w,3),255,np.uint8),(q*255+.5).astype(np.uint8)])
def sprites(out,lands):
    for i in range(4):common.png(common.crop(small_moon(i)),'%s/5_moon_%d.png'%(out,i))
    for i in range(2):common.png(beam(61+i),'%s/5_beam_%d.png'%(out,i))
def sky_post(sky,s,t):
    """행성 둘레의 빛무리와 성운"""
    X,Y=s.g.X,s.g.Y;d=(np.hypot(X-PC[0],Y-PC[1])-PR);c,a=t['halo'];g_=np.exp(-np.clip(d,0,None)/13.)*.62+np.exp(-np.clip(d,0,None)/62.)*.30;sky=sky*(1-(g_*a)[...,None])+C(c)*(g_*a)[...,None];n=fbm(X+Y*.35,Y,120,70,55,5);m=fbm(X,Y+X*.4,60,34,56,5);k=sm(.46,.70,n*.7+m*.3)*np.clip(1.1-np.abs(X*.55+Y-560)/330,0,1)*t['neb'];sky=sky*(1-(k*.55)[...,None])+(C('a050e8')*(1-m[...,None])+C('50c8ff')*m[...,None])*(k*.55)[...,None];return sky
D_=dict;SPECKS=True   # 부서진 달의 파편은 떨어져 있어도 둔다
SH=[(190,274,712,862,.24)]   # 바위 옆 물에 지는 그늘
TIMES=[
 D_(env=Env((-.70,-.44,.56),(1.0,.70,.66),(.52,.50,.92),(.46,.40,.56),'5a5ab4',steps=(.10,.36,.64,.88),rim='ffd8e0'),fog2='eaa0c4',halo=('ffb8d8',.75),neb=.8,sky=[(180,'101a50'),(330,'333c86'),(480,'7060b0'),(580,'c88cc4'),(642,'ffcccc')],water=D_(stops=[(0,'e0a8c0'),(.16,'8a84c0'),(.5,'4a66ac'),(1,'2c4a8c')],refl=(.60,.20),spark='ffe4ec',edge='ffe0ec',shadow=SH),deep=[(WL,'5880bc'),(960,'3a5c9a'),(1140,'263f7a'),(1340,'182a5a'),(H,'101d42')],uenv=Env((-.25,-.9,.35),(.66,.68,.92),(.34,.38,.76),(.22,.26,.46),'263f7a'),line='ffe4f0',star=.7),
 D_(env=Env((-.42,-.66,.62),(1.02,.96,.88),(.56,.72,1.18),(.50,.56,.66),'3a80e8',rim='fff4d0'),fog2='a0dcff',halo=('c8f4ff',.80),neb=.40,sky=[(180,'0c2c94'),(340,'1a58cc'),(500,'3c94f0'),(600,'84d0ff'),(642,'ccf6ff')],water=D_(stops=[(0,'7cdcfc'),(.14,'30a8f0'),(.5,'1078d4'),(1,'0856ac')],refl=(.54,.14),edge='e4fcff',shadow=SH),deep=[(WL,'148ce4'),(950,'0a6ac4'),(1120,'084a98'),(1320,'063070'),(H,'04204e')],uenv=Env((.25,-.9,.35),(.80,.94,1.0),(.32,.52,.88),(.24,.34,.5),'084a98'),line='d8f8ff',star=.30),
 D_(env=Env((-.72,-.36,.58),(1.28,.68,.44),(.50,.36,.80),(.50,.30,.42),'7a3496',steps=(.08,.32,.60,.85),rim='ffd8a0'),fog2='ff8c78',halo=('ffb890',.75),neb=.9,sky=[(180,'1c1050'),(320,'4c1a78'),(470,'a43488'),(570,'f06a78'),(642,'ffbc78')],haze=('ffe090',.4,640,34),water=D_(stops=[(0,'ff9c70'),(.16,'cc5a80'),(.5,'743488'),(1,'422468')],refl=(.66,.24),spark='ffd0a0',edge='ffd8a8',shadow=SH),deep=[(WL,'7a3c90'),(950,'562c78'),(1120,'3c205e'),(1330,'281644'),(H,'180d2c')],uenv=Env((.35,-.85,.35),(1.0,.58,.70),(.44,.30,.76),(.30,.18,.42),'3c205e'),line='ffd0a8',star=.55),
 D_(env=Env((-.50,-.62,.60),(.62,.56,1.04),(.24,.22,.62),(.18,.14,.36),'2a1c84',rim='b8e8ff',rim_a=.40),fog2='7a48cc',halo=('80c8ff',.62),neb=1.,sky=[(180,'03051e'),(340,'0c0c40'),(500,'221a70'),(600,'4c2aa4'),(642,'9048d8')],haze=('d080ff',.35,642,30),water=D_(stops=[(0,'7848c8'),(.16,'3a44b0'),(.5,'183690'),(1,'0c2468')],refl=(.70,.26),spark='b8d8ff',edge='b8c8ff',shadow=SH),deep=[(WL,'143694'),(950,'0c2878'),(1120,'081a58'),(1330,'050f38'),(H,'030822')],uenv=Env((.25,-.9,.35),(.38,.44,.92),(.18,.22,.60),(.12,.14,.32),'081a58'),line='a8c4ff',star=1.),
]
for t_ in TIMES:t_['water'].update(smear=.12,ripple=2.6);t_['post_sky']=sky_post;t_['star_top']=600
