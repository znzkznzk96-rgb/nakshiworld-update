from crag import *
from scene import *
import sys,time
HZ,WL,DECK=482,672,570
HIDE=((-1,252,574,672,.7),)   # 데크 밑 그늘
def far_n(r,N,b,k,seed):
    N=cv2.GaussianBlur(N,(0,0),b*S/2);N=N/(np.linalg.norm(N,axis=2,keepdims=True)+1e-6);N[...,0]+=(fbm(r.X,r.Y,2.6,1.7,seed+7,2)-.5)*k;N[...,1]+=(fbm(r.X,r.Y,2.4,1.6,seed+8,2)-.5)*k;return N
def hills(g):
    W=540;X,Z=np.meshgrid(np.arange(0,W,1.),np.arange(0,260,1.))
    def mount(seed,peaks,amp=.30,sc=(60,30,14),wp=46,base=-6):
        wx,wz=(fbm(X,Z,55,55,seed+60,3)-.5)*wp,(fbm(X,Z,55,55,seed+61,3)-.5)*wp;h=np.zeros(X.shape,np.float32)
        for px,pz,ph,pr in peaks:q=np.hypot((X+wx-px)/pr,(Z+wz-pz)/pr);h=np.maximum(h,ph*np.clip(1-q,0,1)**1.10)
        h=h+ridged(X+wx*.5,Z+wz*.5,seed,sc,amp)*np.clip(h/40,.12,1)+base;return cv2.GaussianBlur(erode(h,90000,seed,ero=.22),(0,0),.9)
    # 눈 덮인 먼 산
    L=Land(g,mount(5,[(300,170,196,190),(420,150,150,150),(180,160,150,160),(520,170,186,150),(40,150,170,170)],.32),1.,0,HZ-26,8,-3000);r,D,V,N=L.region();N=far_n(r,N,2.3,.42,1);f=fbm(r.X,V,12,8,31,3);a=mixc('6a7aa0','9aa4b8',f);sn=(V+(f-.5)*70+(-N[...,1])*30-np.abs(N[...,0])*14)>118;a=np.where(sn[...,None],C('f4f8ff'),a);g.put(r,a,(N[...,0]*1.15,N[...,1],N[...,2]),-3000-D,1,.50+.16*sm(0,220,D))
    # 숲이 덮인 가까운 산
    L=Land(g,mount(23,[(70,120,120,150),(235,120,72,110),(505,130,118,130),(390,100,58,110),(150,90,86,90)],.30,(48,24,12)),1.,0,HZ-14,9,-2000);r,D,V,N=L.region();N=far_n(r,N,1.8,.36,2);f=fbm(r.X,V,14,8,41,3);a=mixc('3f6f5c','8fa552',sm(.42,.60,f));bare=sm(.95,1.35,np.hypot(N[...,0],N[...,2]-.3)+(f-.5)*.8)*.6;a=a*(1-bare[...,None])+C('9a9ab4')*bare[...,None];g.put(r,a,(N[...,0],N[...,1],N[...,2]),-2000-D,1,.34+.18*sm(0,200,D))
    R=np.random.default_rng(3);n=5200;xs,ds=R.uniform(0,W,n),R.uniform(2,190,n);y,z=L.at(xs,ds);o=np.argsort(-ds);lit=R.random(n);col=np.where(lit[:,None]<.6,C('2f5f58'),np.where(lit[:,None]<.9,C('5c8a48'),C('8fa84c')))*R.uniform(.9,1.1,n)[:,None];q=np.c_[xs,y-1.2,R.uniform(1.3,2.5,n),R.uniform(1.1,1.8,n),np.full(n,-math.pi/2),R.normal(0,.2,n),np.full(n,-.35),np.full(n,.8),col,z+1.5,np.ones(n),.34+.18*sm(0,200,ds),np.zeros(n),np.full(n,.25),np.full(n,.7)][o];dabs(g,q[(fbm(xs[None].astype(np.float32),ds[None].astype(np.float32),30,22,77,2)[0]>.40)[o]])
def forest(g,L,pts,fog,cols=(('24584c','4f8440','93ad44'),('2c6048','669236','aebc46'))):
    for i,(x,d,h,w,k) in enumerate(sorted(pts,key=lambda p:-p[1])):
        y,z=L.at(x,d);f=fog+.0011*d
        if k:conifer(g,x,float(y)+1,h,w,i*7+3,float(z),('1c4a48','2f6a46','6f9440'),fog=f)
        else:tree(g,x,float(y)+1,h,w,i*7+3,float(z),cols[i%2],fog=f,leaf=(1.7,1.1),line=.2)
def pavilion(g,x,y,w,z,fog=0.,lit=None):
    """언덕 위 정자"""
    h=w*.46;b=y-3.6
    for i,(k,hh) in enumerate(((.60,1.8),(.54,1.8))):stones(g,(x-w*k,y-1.8*(i+1)),(w*2*k,0),(0,1.8),(.1,-.1,1),z+3-i,'a8a4b0',5+i,3.4,1.8,fog)
    g.put(g.box(x-w*.45,b-h,x+w*.45,b),'33252f',(0,0,1),z-3,.55,fog,emis=None if lit is None else C(lit)*.35)
    for k in (-.46,-.16,.16,.46):t=tube(g,[(x+w*k,b,1.05),(x+w*k,b-h,1.05)],1);g.put(t[0],'b0503c',round_n(t[2],t[3],t[4]),z+1,1,fog,line=.5)
    for yy,c in ((b-h*.36,'b0503c'),(b-h*.10,'8a3c34')):g.put(g.box(x-w*.47,yy,x+w*.47,yy+1.1),c,(0,-.4,.9),z+1.6,1,fog,line=.4)
    r=g.box(x-w*.47,b-h*.36,x+w*.47,b-h*.08);g.put(r.sub(((r.X-x+r.Y)%3.2<.8)|((r.X-x-r.Y)%3.2<.8)),'9a4438',(0,0,1),z+1.2,1,fog)
    r=g.box(x-w*.50,b-h-2.6,x+w*.50,b-h+.4);g.put(r,mixc('2f8a78','d86a4a',((r.X-x)%4.4<1.5)*1.),(0,.1,1),z+2,1-.3*(r.Y>b-h-.5),fog,line=.4)
    # 기와지붕: 처마 끝이 살짝 들린다
    e=b-h-1.6;H=w*.34;r=g.box(x-w*.74,e-H-4,x+w*.74,e+2.5);u=(r.X-x)/(w*.70);eave=e+1.2-np.abs(u)**3*5.2;tp=e-H;v=(r.Y-tp)/np.maximum(1,eave-tp);hw=.20+.80*np.clip(v,0,1)**1.55;a=u/hw;m=(v>0)&(v<1)&(np.abs(a)<1);k=a*10.5;fr=k-np.floor(k);A=C('4a5670')*(.86+.28*h01(np.floor(k)*3.1+np.floor(v*9)*7.7,1))[...,None];g.put(r.sub(m),A,((fr-.5)*1.5+a*.35,-.62,.66),z+4+v*3,1-.45*(np.abs(fr-.5)>.40)-.25*((v*9)%1>.84),fog,line=.6);m2=(v>=1)&(r.Y<eave+1.5)&(np.abs(u)<1);g.put(r.sub(m2),mixc('d8d0c0','6a5a60',(((u*21)%1)>.45)*1.),(0,.1,1),z+7.2,.95,fog,line=.6)
    g.put(g.box(x-w*.155,tp-2.6,x+w*.155,tp+.8),'5a667e',(.1,-.6,.8),z+8,1,fog,line=.6);g.put(g.box(x-w*.155,tp-1.4,x+w*.155,tp-.8),'e8e4d8',(.1,-.2,.9),z+8.4,1,fog)
    for s_ in (-1,1):g.put(g.poly([(x+s_*w*.155,tp-3.8),(x+s_*w*.155+s_*2.2,tp-3.),(x+s_*w*.155+s_*1.6,tp+1.2),(x+s_*w*.155,tp+1.2)]),'5a667e',(.2,-.5,.8),z+8.6,1,fog,line=.6)
def concrete(g,p,n,z,seed,fog,alb='c4c2c8',line=.4,lift=9.,top=None,wet=None,streak=1.):
    r=g.poly(p)
    if r is None:return
    a=C(alb)*(.92+.14*fbm(r.X,r.Y,12,9,seed,3))[...,None];y0=min(q[1] for q in p) if top is None else top;st=sm(.56,.70,fbm(r.X,r.Y,1.7,26,seed+2,3))*np.exp(-(r.Y-y0)/34.)*.42*streak;a=a*(1-st[...,None])+C('5a5a62')*st[...,None];k=((r.Y-y0)%lift<.45)&(r.Y>y0+2)
    if wet is not None:w=sm(wet-6,wet-1,r.Y+(fbm(r.X,r.Y,5,3,seed+5,2)-.5)*5);a=a*(1-.42*w)[...,None]+C('5f7a58')*(w*.18)[...,None]
    g.put(r,a,n,z,1-.35*k,fog,line=line)
def dam(g,x0,x1,z,fog,lit=None):
    """물막이 댐을 저수지 쪽에서 본 모습: 기둥, 철문, 위쪽 다리, 권양기실"""
    top=HZ-52;n=7;sp=(x1-x0)/n
    concrete(g,[(x0,top+10),(x1,top+10),(x1,HZ),(x0,HZ)],(.1,0,1),z-10,1,fog,'8a8a9a',wet=HZ)
    for i in range(n):   # 철문
        a,b=x0+sp*i+6,x0+sp*(i+1)-6;r=g.box(a,top+17,b,HZ);v=(r.Y-top-17)/6.2;f=v-np.floor(v);c=C('c0604a' if i!=2 else 'c89a3a');A=c*(.90+.16*fbm(r.X,r.Y,5,4,i+20,2))[...,None];rs=sm(.60,.75,fbm(r.X,r.Y,1.6,12,i+30,2));A=A*(1-rs[...,None]*.35);w=sm(HZ-12,HZ-3,r.Y+(fbm(r.X,r.Y,4,2,i+40,2)-.5)*5);A=A*(1-.5*w)[...,None]+C('4f7a58')*(w*.2)[...,None];g.put(r,A,((((r.X-a)%9.)<.9)*.8+.1,(f<.22)*-.9+(f>.80)*.7,.8),z-6+(f<.2)*1.4,1-.4*(f>.84),fog)
        g.put(g.box(a,top+9,b,top+17),'2a2c40',(0,.2,1),z-8,.5,fog)
    for i in range(n+1):   # 기둥
        c=x0+sp*i;r=g.box(c-6.5,top+2,c+6.5,HZ);u=(r.X-c)/6.5;A=C('d0cdd0')*(.92+.13*fbm(r.X,r.Y,9,8,i+50,3))[...,None];st=sm(.55,.70,fbm(r.X,r.Y,1.4,22,i+60,3))*np.exp(-(r.Y-top)/26.)*.5;A=A*(1-st[...,None])+C('5c5a62')*st[...,None];w=sm(HZ-11,HZ-3,r.Y+(fbm(r.X,r.Y,4,2,i+70,2)-.5)*5);A=A*(1-.45*w)[...,None]+C('5f7a58')*(w*.18)[...,None];g.put(r,A,(np.sign(u)*np.abs(u)**2.2*1.1,0,.8),z+(1-u*u)*4,1-.32*(((r.Y-top)%11)<.45),fog,line=.5)
    g.put(g.box(x0-14,top-1.6,x1+4,top+2.4),'b4b2ba',(.05,.1,1),z+7,1,fog,line=.5);g.put(g.box(x0-14,top-3.2,x1+4,top-1.6),'e4e0e0',(0,-.8,.6),z+7.6,1,fog,line=.4)
    r=g.box(x0-14,top-9,x1+4,top-3.2);g.put(r.sub(((r.X-x0)%5.6<.9)|(np.abs(r.Y-(top-8.4))<.6)|(np.abs(r.Y-(top-5.9))<.42)),'e8ecf2',(0,-.3,.9),z+8,1,fog,line=.35)
    for i in range(n):   # 권양기실과 가로등
        c=x0+sp*(i+.5);
        if i==4:continue
        concrete(g,[(c-8,top-19),(c+8,top-19),(c+8,top-3),(c-8,top-3)],(.15,0,1),z+2,80+i,fog,'ecebe8',lift=99);window(g,(c-5,top-15.5),(3.6,0),(0,4.6),(.15,0,1),z+2,i,fog,'7f8aa8','2f4a78',lit,None,None,False,.45,False);window(g,(c+1.4,top-15.5),(3.6,0),(0,4.6),(.15,0,1),z+2,i,fog,'7f8aa8','2f4a78',lit,None,None,False,.45,False);tiles(g,(c-8.6,top-24.),(17.2,0),(0,5.6),(.05,-.72,.68),z+4,'4f86c0',90+i,1.9,2.4,fog,.4);g.put(g.box(c-9.6,top-18.6,c+9.6,top-17.6),'dfe6ee',(0,-.1,1),z+6,1,fog,line=.3)
    c=x0+sp*4.5;concrete(g,[(c-13,top-62),(c+13,top-62),(c+13,top-3),(c-13,top-3)],(.15,0,1),z+1,99,fog,'efe9df',lift=19.6)   # 관리탑
    for f in range(3):
        for q in (-9.2,-2.2,4.8):window(g,(c+q,top-57+f*19),(4.4,0),(0,7.2),(.15,0,1),z+1,f*3+int(q),fog,'8f98b0','2f4a78',lit if (f+int(q))%3!=1 else None,None,None,True,.5,True)
    g.put(g.box(c-14.5,top-65,c+14.5,top-61.6),'d8d4d0',(0,-.2,1),z+4,1,fog,line=.4);r=g.poly([(c-16,top-65),(c+16,top-65),(c+7,top-78),(c-7,top-78)]);k=(r.X-c)/3.;f=k-np.floor(k);g.put(r,C('d8623c')*(.86+.24*h01(np.floor(k)+np.floor((r.Y-top)/2.2)*5.1,1))[...,None],((f-.5)*1.1,-.7,.66),z+6,1-.35*(((r.Y-top)/2.2)%1>.75),fog,line=.5);g.put(g.box(c-7.4,top-79.4,c+7.4,top-77.6),'f0c0a0',(0,-.7,.7),z+7,1,fog,line=.4);t=tube(g,[(c,top-78,.6),(c,top-94,.45)],1);g.put(t[0],'d8dce4',round_n(t[2],t[3],t[4]),z+5,1,fog);g.put(g.poly([(c+.4,top-94),(c+9,top-91.6),(c+.4,top-88.6)]),'e8503c',(.2,0,1),z+5,1,fog)
def intake(g,x,z,fog,lit=None):
    """물 위의 취수탑"""
    r=g.box(x-9,HZ-58,x+9,HZ);u=(r.X-x)/9;row=(r.Y-HZ)/3.;ri=np.floor(row);k=np.arcsin(np.clip(u,-1,1))*3.2+(ri%2)*.5;ci=np.floor(k);A=C('d8c4b0')*(.80+.34*h01(ci*3.3+ri*7.1,1))[...,None];w=sm(HZ-12,HZ-3,r.Y+(fbm(r.X,r.Y,4,2,8,2)-.5)*5);A=A*(1-.45*w)[...,None]+C('5f7a58')*(w*.2)[...,None];g.put(r,A,(u*.95,0,np.sqrt(np.clip(1-u*u,0,1))+.1),z+np.sqrt(np.clip(1-u*u,0,1))*7,1-.38*((row-ri>.80)|(k-ci>.88)),fog,line=.5)
    for a,b in ((-3.,HZ-47),(3.2,HZ-47),(0,HZ-28)):window(g,(x+a-1.6,b),(3.2,0),(0,6),(a*.1,0,1),z+7,3,fog,'8a7a78','2c3f68',lit,None,None,False,.5,True)
    g.put(g.box(x-11.5,HZ-60.5,x+11.5,HZ-57),'e4dccf',(.1,-.1,1),z+11,1,fog,line=.5);r=g.poly([(x-13,HZ-60.5),(x+13,HZ-60.5),(x+1,HZ-80),(x-1,HZ-80)]);hw=1+12*(r.Y-HZ+80)/19.5;a=(r.X-x)/hw;kk=a*6.5;f=kk-np.floor(kk);g.put(r,C('4f78b8')*(.84+.28*h01(np.floor(kk)*2.3+np.floor(r.Y/2.4)*5.7,1))[...,None],(a*.8+(f-.5)*.5,-.55,.65),z+12,1-.35*((r.Y/2.4)%1>.76),fog,line=.5);t=tube(g,[(x,HZ-79,.7),(x,HZ-88,.4)],1);g.put(t[0],'e8d8a0',round_n(t[2],t[3],t[4]),z+12,1,fog)
def truss(g,x0,x1,y,z,fog):
    for yy in (y,y-8):g.put(g.box(x0,yy-.7,x1,yy+.7),'8a9ab8',(0,-.4,.9),z,1,fog,line=.3)
    n=int((x1-x0)/8);[(g.put((t:=tube(g,[(x0+i*8,y-8*(i%2),.42),(x0+i*8+8,y-8*((i+1)%2),.42)],1))[0],'7f8fae',round_n(t[2],t[3],t[4]),z-.5,1,fog),g.put(g.box(x0+i*8-.4,y-8,x0+i*8+.4,y),'9aaac4',(.3,0,.9),z-.3,1,fog)) for i in range(n)]
def village(g,lit=None):
    """마을 언덕"""
    W=360;gs=.5;X,Z=np.meshgrid(np.arange(0,W,gs),np.arange(0,120,gs));edge=sm(352,250,X+(fbm(X,Z,30,20,9,2)-.5)*26)
    h=(5.5*sm(0,5,Z+(fbm(X,Z,9,6,11,2)-.5)*6)+(46*sm(4,86,Z+(fbm(X,Z,46,34,12,2)-.5)*44))*(.45+.75*sm(330,60,X))+11*(fbm(X,Z,36,26,13,3)-.45)*sm(4,30,Z)+1.*(fbm(X,Z,6,5,14,2)-.5))*edge-4*(1-edge);L=Land(g,h,gs,0,HZ,15,0);r,D,V,N=L.region();r.m&=V>-1.5
    k=fbm(r.X,D,18,10,41,3);a=mixc('5c8a34','c2b440',sm(.44,.58,k));a=a*(.90+.18*(fbm(r.X,D,5,2.2,43,2)>.52))[...,None];px=np.interp(D,[0,20,45,75,110],[214,186,196,150,168])+(fbm(r.X,D,20,12,45,2)-.5)*10;pt=sm(4.2,3.,np.abs(r.X-px))*(D>4);a=a*(1-pt[...,None])+C('d8b888')*(.9+.2*fbm(r.X,D,2,2,46,2))[...,None]*pt[...,None]
    fl=(np.abs(r.X-282)<26)&(np.abs(D-34)<15);a=np.where(fl[...,None],mixc('7a5a40','86b044',(((D-34+(r.X-282)*.12)%4.6)<2.4)*1.),a);st=sm(1.3,1.9,np.hypot(N[...,0],1/np.maximum(.1,-N[...,1])-1));a=a*(1-st[...,None])+C('a08a80')*st[...,None];g.put(r,a,(N[...,0],N[...,1],N[...,2]),-D,1,.09+.10*sm(0,110,D))
    near=lambda q:lambda x,d:((fbm(np.asarray(x,np.float32)[None],np.asarray(d,np.float32)[None],18,10,41,3)[0]>.51)==q)&(np.abs(x-np.interp(d,[0,20,45,75,110],[214,186,196,150,168]))>4.5)&~((np.abs(x-282)<27)&(np.abs(d-34)<16))&(L.at(x,d)[0]<HZ-3)
    tufts(g,L,460,1,('8f9a34','dcca50'),.12,(0,350),(3,112),mask=near(True));tufts(g,L,460,2,('4a7a30','8aaa3c'),.12,(0,350),(3,112),mask=near(False))
    F=[(8,100,34,30,0),(34,106,36,20,1),(52,100,34,18,1),(74,104,34,32,0),(100,108,38,20,1),(118,102,30,28,0),(140,108,40,20,1),(156,106,34,18,1),(178,104,32,30,0),(205,106,36,20,1),(222,102,30,28,0),(288,96,30,28,0),(306,88,32,18,1),(322,78,26,24,0),(338,60,22,20,0),(330,40,18,17,0),(24,84,28,26,0),(66,84,26,24,0),(262,104,34,20,1)]
    forest(g,L,F,.09)
    def H(x,dd,**k):
        y,z=L.at(x+k['w']/2,dd);y,z=float(y),float(z);house(g,x,y+1.5,z=z,fog=.07+.0011*dd,lit=lit,**k);lf=k.get('left',True);skirt(g,x-k['d']-2 if lf else x-2,x+k['w']+(3 if lf else k['d']+3),y+2.2,z,k.get('seed',0)+90,.09,flower=('ff8fa8','ffe06a','ffffff')[k.get('seed',0)%3])
    H(96,74,w=30,d=14,h=20,rh=12,seed=6,roofc='d85a3c',wins=1,wallc='efe0c4');H(214,70,w=26,d=12,h=18,rh=10,seed=9,roofc='7a8a5a',wins=1,left=False,worn='b8b890',wallc='f0e6d0')
    H(126,40,w=42,d=19,h=26,rh=16,seed=1,wins=2,shutter='4f7fb0',box='ff6a7a');H(222,30,w=34,d=15,h=23,rh=13,seed=4,roofc='4f78c0',wins=2,left=False,box='ffd24a',worn='a8c0d8');H(52,52,w=36,d=17,h=24,rh=14,seed=3,roofc='c8703a',wins=2,shutter='5a8a5a',box='ff9a5a')
    y,z=L.at(268,88);pavilion(g,268,float(y)+1,36,float(z)+2,.15,lit);skirt(g,244,292,float(y)+2.4,float(z)+2,77,.14)
    forest(g,L,[(182,58,26,24,0),(200,40,20,18,0),(108,40,20,19,0),(92,34,22,20,0),(182,24,18,17,0),(214,22,14,13,0),(272,22,16,15,0),(306,24,18,17,0),(26,36,24,22,0),(248,52,20,18,0)],.08)
    R=np.random.default_rng(8)   # 울타리, 전봇대, 빨랫줄
    for a,b,d0,d1 in ((172,214,52,46),(256,310,17,20)):
        xs=np.arange(a,b,5.);ds=np.interp(xs,[a,b],[d0,d1]);y,z=L.at(xs,ds)
        for q,yy,zz in zip(xs,y,z):g.put(g.box(q-.7,yy-5.6,q+.7,yy+.6),'e8dcc8',(.3,-.1,.9),zz+3,1,.1,line=.4)
        for j in range(len(xs)-1):
            for t in (4.4,2.2):g.put(g.poly([(xs[j],y[j]-t-.45),(xs[j+1],y[j+1]-t-.45),(xs[j+1],y[j+1]-t+.45),(xs[j],y[j]-t+.45)]),'d8c8b0',(0,-.4,.9),float(z[j])+2.6,1,.1)
    pole=[(78,66),(166,62),(246,60)];P=[]
    for q,d in pole:y,z=L.at(q,d);y,z=float(y),float(z);g.put(g.box(q-.8,y-40,q+.8,y+.5),'8a7468',(.4,0,.9),z+4,1,.12,line=.3);g.put(g.box(q-5,y-37,q+5,y-36),'7a6458',(0,-.3,.9),z+4.5,1,.12);P.append((q,y-37))
    for (a,b),(c,d) in zip(P[:-1],P[1:]):
        for o in (-4.4,4.4):t=tube(g,[(a+o+(c-a)*k,b+(d-b)*k+22*k*(1-k),.28) for k in np.linspace(0,1,9)],3);g.put(t[0],'2c3450',(0,0,1),-40,1,.16)
    shore(g,0,346,L,lit);return L
def shore(g,x0,x1,L,lit=None):
    R=np.random.default_rng(4);x=x0-4
    while x<x1:
        rx=R.choice([5,7,9,13])*R.uniform(.85,1.2);ry=rx*R.uniform(.70,.95);dd=R.uniform(0,3);rock(g,x,HZ-ry*.30-R.uniform(0,2),rx,ry,int(R.integers(1e6)),2-dd,alb='a898b4',dark='6a68a0',warm='f4c09c',fog=.07,line=.5,floor=HZ,moss=.28,wet=HZ-1);x+=rx*R.uniform(.9,1.5)
    for i in range(34):rx=R.uniform(2,4.5);rock(g,R.uniform(x0,x1),HZ-R.uniform(-.5,1.5),rx,rx*.8,int(R.integers(1e6)),6,alb='a898b4',dark='6a68a0',warm='f4c09c',fog=.05,line=.45,floor=HZ,wet=HZ-1)
    n=620;xs=R.uniform(x0,x1,n);y,z=L.at(xs,R.uniform(3,9,n));k=y<HZ-2;grass(g,xs[k],y[k]+1,z[k]+4,7,(2,4),('4f8030','b0c444'),1.,.07)
    # 나루터와 배
    for i in range(9):plank(g,(196+i*3.6,HZ-3.4),(1.6,-3.2),(3.3,0),(0,-.93,.36),8,'c89058',300+i,.06,.3,wear=.1)
    g.put(g.box(195,HZ-3.4,229,HZ-1.6),'8a5a3a',(0,0,1),8.5,1,.06,line=.4)
    for q in (198,210,226):g.put(g.box(q-.9,HZ-5.5,q+.9,HZ),'7a4c34',(.4,0,.9),9,1,.06,line=.4)

def right_hill(g):
    X,Z=np.meshgrid(np.arange(0,540,1.),np.arange(0,120,1.));h=(46*sm(10,90,Z+(fbm(X,Z,40,30,33,2)-.5)*40)+8*fbm(X,Z,30,24,34,3))*sm(250,420,X)*(.75+.25*sm(430,540,X))-3+4*sm(300,350,X);L=Land(g,h,1.,0,HZ-2,12,-400);r,D,V,N=L.region();r.m&=V>-2;g.put(r,mixc('3f7440','7f9c44',fbm(r.X,D,14,9,51,3)),(N[...,0],N[...,1],N[...,2]),-400-D,1,.20+.12*sm(0,120,D));R=np.random.default_rng(12);forest(g,L,[(R.uniform(312,545),d,R.uniform(20,28),R.uniform(12,24),int(R.random()<.45)) for d in np.linspace(4,112,66)],.18)
ZF=1000.
def leaves_mass(g,pts,seed,z,cols,leaf=(3.,1.9),dens=1.,line=.5):
    """앞쪽 큰 나무의 잎 뭉치: 뒤쪽 어두운 잎부터"""
    crown(g,pts,seed,z,cols,leaf,dens,0.,line,.4,.86,.84)
def bigtree(g,night=False):
    GR=('1f5640','4b8636','9fb846');DK=('163f3c','2c623c','5a8638')
    bark(g,[(-6,WL+6,30),(10,610,24),(20,540,18),(17,450,15.5),(26,360,14),(34,280,12),(30,200,10),(36,120,8)],ZF-60,3,moss=.36,scale=1.25)
    for p,s_ in (([(22,372,8),(60,322,6.6),(104,292,5.),(150,268,3.8),(196,258,2.4),(222,262,1.4)],4),([(30,300,8),(70,240,6),(120,205,4.4),(168,190,2.8)],5),([(110,290,3.6),(136,304,2.6),(164,300,1.6)],6),([(28,430,5),(52,398,4),(74,388,2.6),(92,392,1.6)],7),([(14,330,8),(-10,290,7)],8)):bark(g,p,ZF-58+s_,s_*11,moss=.34,scale=.9)
    for a,b in ((-14,WL+4),(26,WL-4),(44,WL-16)):bark(g,[(10,598,12),((10+a)/2+4,632,8),(a,b,4)],ZF-55,int(a+40),moss=.42,scale=.9)
    leaves_mass(g,masses([(30,150,90,44,0),(120,140,80,40,0),(190,170,44,24,0),(20,220,56,36,0),(130,205,60,22,0)],21,(11,18)),21,ZF-72,DK,(3.2,2.),.75,.2)
    leaves_mass(g,masses([(4,150,58,32,3),(74,128,58,30,3.4),(140,136,48,28,3.8),(196,166,36,20,4.4),(228,190,22,12,5.),(38,200,46,20,6),(108,196,42,17,6.4),(168,212,32,13,7),(-6,254,34,22,7.4),(56,240,25,12,8),(217,253,25,11,9),(-12,312,20,15,8),(100,392,17,8,9),(166,303,14,8,9),(76,386,10,6,9.4)],22),22,ZF-50,GR,(3.,1.9),1.)
    for x,y,n,s_ in ((12,322,7,1),(-2,332,8,2),(120,212,5,4),(235,262,4,5)):   # 늘어진 잎가지
        D=[(x+math.sin(i*.8+s_)*1.6,y+i*4.2,3.4-i*.30,10.) for i in range(n)];leaves_mass(g,D,30+s_,ZF-44,GR,(2.7,1.7),1.)
def deck(g):
    F,B=578,557;dx=13
    n=24;w=259/n;x1=-14+n*w   # 끝판이 끝 기둥에 딱 맞는다
    for i in range(n):   # 윗면
        x=-14+i*w;plank(g,(x,F),(dx,B-F),(w-.4,0),(.02,-.93,.36),ZF,'c88444',100+i,line=.8,wear=.12,dark=.22);plank(g,(x,F),(0,9.5),(w-.4,0),(0,-.12,1),ZF+1,'b06a34',200+i,line=.9,wear=.35)
    plank(g,(x1-.4,F),(dx,B-F),(0,9.5),(.9,0,.42),ZF+.5,'9a5c30',240,line=.9,wear=.3)
    g.put(g.poly([(-10,F+9),(x1-3,F+9),(x1-3,F+22),(-10,F+22)]),'5a3428',(0,0,1),ZF-3,.6);plank(g,(-12,F+9.5),(x1+11.6,0),(0,11.5),(0,-.05,1),ZF-1,'94552e',7,line=1.);plank(g,(x1-.4,F+9.5),(dx,B-F),(0,11.5),(.9,0,.42),ZF-1.5,'7e482a',8,line=.9)
    for i,(x,t) in enumerate(((74,B+28),(150,B+28),(218,B+28),(252,B+20))):log(g,x,t,x,WL-26,5.6 if i<3 else 5.2,ZF-24,50+i,'7a4a34',wet=WL-46,cap=False,line=.7)
    for i,(x,t,b) in enumerate(((104,F+9,()),(180,F+9,()),(238,F-40,(F-26,F+14)))):log(g,x,t,x,WL+4,7.4 if i==2 else 6.8,ZF+4,60+i,'b06e3c',wet=WL-22,cap=i==2,bands=b)
    for a,b in (((104,WL-22),(180,F+20)),((180,WL-22),(238,F+20))):t=tube(g,[a+(2.6,),b+(2.6,)],1);r,L,Q,tx,ty,ra=t;g.put(r,C('8a5432')*(.8+.3*(grain(L,Q*3,70)<.55))[...,None],round_n(Q,tx,ty),ZF-2,1,line=.9)
    rope(g,[(233.5,F-33.5),(238,F-32),(243,F-33.5)],1.1,ZF+11);rope(g,[(233.5,F-31),(238,F-29.6),(243,F-31)],1.1,ZF+11)
def tent(g,on=None):
    A,B,T=np.array([30.,573.]),np.array([92.,569.]),np.array([62.,503.]);Lv=np.array([-64.,-9.]);n0=(.30,-.10,.92);n1=(-.62,-.50,.62)
    g.put(g.poly([A+[-2,2.5],B+[5,1.5],B+[-10,-9],A+Lv]),'5a4a48',(0,-.9,.4),ZF+3,.6)
    P=lambda a,b:A+(T-A)*b+Lv*a
    cloth(g,[A,T,T+Lv,A+Lv],n1,ZF+5,'e08a3c',8,(.45,1),scale=8.,amp=.8)
    for a in (.36,.72):cloth(g,[P(a,0),P(a,1),P(a,1)+[-1.2,0],P(a,0)+[-1.2,0]],n1,ZF+5.6,'b8642c',9,(0,1),line=.3)
    cloth(g,[P(-.04,1.03)]+[P(a,.60-(.04 if i%2 else 0)) for i,a in enumerate(np.linspace(-.04,1.03,15))]+[P(1.03,1.03)],n1,ZF+6.4,'f6e0b4',10,(.45,1),scale=8.,amp=.7,stripe=(9,'e0603c',3))
    cloth(g,[A,B,T],n0,ZF+6,'e8963e',5,(0,1),scale=7.,amp=.7)
    top=T+[0,17];l,r_=A*.80+B*.20,A*.20+B*.80;q=[l+[0,-.6],r_+[0,-.4],top];g.put(g.poly(q),'2c1c2a',(0,0,1),ZF+6.4,.7,emis=None if on is None else C('ff9a3c')*.55)
    m=(l+r_)/2;r=g.poly([l+[3,-1],r_+[-3,-1],m+[9,-11],m+[-11,-10]]);r is None or g.put(r,mixc('4f78b0','9ac0e0',(fbm(r.X,r.Y,5,2.4,3,2)>.52)*1.),(0,-.6,.8),ZF+6.6,.8,emis=None if on is None else C('6a4a40')*.5)   # 침낭
    lantern(g,m[0]+1,top[1]+7,7.5,ZF+7,on=on)
    cloth(g,[l+[0,-.6],top,top+[-3,-2],A*.93+B*.07+[0,-1],A*.90+B*.10+[2,-13]],(-.25,-.1,.95),ZF+8,'f8c878',6,(.2,1),scale=4.,amp=1.);cloth(g,[r_+[0,-.4],top,top+[3,-2],A*.07+B*.93+[0,-1],A*.10+B*.90+[-2,-13]],(.65,-.1,.7),ZF+8,'f0b45c',7,(-.2,1),scale=4.,amp=1.)
    for a,b in ((A*.90+B*.10+[2,-14],1),(A*.10+B*.90+[-2,-14],-1)):rope(g,[a+[-3.2*b,-1],a+[3.6*b,1]],1.1,ZF+9.4,'e8e0d0')
    for p,q in ((T,A),(T,B)):t=tube(g,[tuple(p)+(1.3,),tuple(q)+(1.3,)],1);g.put(t[0],'fff0cc',round_n(t[2],t[3],t[4]),ZF+8.6,1,line=.8)
    t=tube(g,[tuple(T+[3,-.6])+(1.4,),tuple(T+Lv)+(1.4,)],1);g.put(t[0],'fff0cc',round_n(t[2],t[3],t[4]),ZF+9,1,line=.8);t=tube(g,[(T[0],T[1]-8,.9),(T[0],T[1]+2,.9)],1);g.put(t[0],'8a6a50',round_n(t[2],t[3],t[4]),ZF+8,1,line=.8);g.put(g.poly([(T[0]+.6,T[1]-8),(T[0]+10,T[1]-5.6),(T[0]+.6,T[1]-2.6)]),'e85a3c',(.2,-.1,.9),ZF+8,1,line=.7)
    rope(g,[T+[1,-1],(109,566)],.9,ZF+4,'f0e0c0',line=.5);t=tube(g,[(107,560,.9),(110.4,568,.6)],1);g.put(t[0],'8a8a98',round_n(t[2],t[3],t[4]),ZF+5,1,line=.7)
def camp(g,on=None):
    """물통, 장작, 여벌 낚싯대, 통발"""
    for i,(x,y) in enumerate(((203,560),(209.6,560),(216.2,560),(206.3,554.4),(212.9,554.4),(209.6,548.8))):
        r=g.box(x-4,y-4,x+4,y+4);d=np.hypot(r.X-x,r.Y-y)/3.4;g.put(r.sub(d<1),mixc('e8b070','a8683a',((d*3.4/1.05)%1>.55)*1.),((r.X-x)/9,-.25,.95),ZF+3+i*.1,np.where(d>.80,.62,1),line=1);t=tube(g,[(x+1,y-1.4,3.2),(x+9,y-5.6,3.2)],1);g.put(t[0],'7a4c34',round_n(t[2],t[3],t[4]),ZF+1.5,1,line=.8)
    for i,(a,b,c) in enumerate((((228,556),(214,440),'5a7a8a'),((221,557),(226,452),'a86a3c'))):
        t=tube(g,[a+(1.1,),((a[0]+b[0])/2,(a[1]+b[1])/2,.8),b+(.4,)],4);g.put(t[0],c,round_n(t[2],t[3],t[4]),ZF-4+i,1,line=.8);k=np.array(a)+(np.array(b)-a)*.12;t=tube(g,[tuple(k)+(1.9,),tuple(k+(np.array(b)-a)*.12)+(1.7,)],1);g.put(t[0],'3a2c34',round_n(t[2],t[3],t[4]),ZF-3+i,1,line=.8)
        q=np.array(a)+(np.array(b)-a)*.27;r=g.box(q[0]-6,q[1]-5,q[0]+7,q[1]+6);d=np.hypot(r.X-q[0]-2.4,r.Y-q[1]);g.put(r.sub(d<3.3),mixc('c8ccd8','4a5068',((d>1.1)&(d<2.2))*1.),((r.X-q[0]-2)/4,(r.Y-q[1])/4,.8),ZF-2+i,1,line=1)
    # 양동이
    x,y=196,563;r=g.box(x-9,y-17,x+9,y+2);v=(r.Y-y+14)/14;hw=5.2+1.6*(1-v);u=(r.X-x)/hw;g.put(r.sub((np.abs(u)<1)&(v>0)&(v<1)),mixc('5a8ab4','3c6490',((v*3)%1<.14)*1.),(u,0,np.sqrt(np.clip(1-u*u,0,1))+.1),ZF+8,1,line=1);d=np.hypot((r.X-x)/6.8,(r.Y-y+14)/2.3);g.put(r.sub(d<1),mixc('2a4a78','9ad0f0',(np.hypot((r.X-x+1)/4,(r.Y-y+13.6)/1.)<1)*1.),(0,-.8,.6),ZF+9,np.where(d>.8,1.3,.8),line=1);t=tube(g,[(x-6.4,y-13.6,.5),(x-4,y-20,.5),(x+3,y-20.4,.5),(x+6.4,y-13.6,.5)],5);g.put(t[0],'c8ccd4',round_n(t[2],t[3],t[4]),ZF+7,1,line=.7)
def bank(g):
    """데크 밑 물가: 바위, 풀, 갈대"""
    BL=dict(alb='8c98c4',dark='4c5a92',warm='d8b4a4')
    for i,(x,y,rx,ry,z) in enumerate(((12,650,30,34,-34),(46,658,24,24,-30),(-8,612,26,22,-33),(70,668,17,15,-27),(24,674,22,16,-20),(88,674,10,8,-22),(52,680,14,11,-18))):rock(g,x,y,rx,ry,70+i,ZF+z,moss=.36,wet=WL-10,line=1.,**BL)
    R=np.random.default_rng(5);n=240;xs=R.uniform(-4,88,n);grass(g,xs,np.interp(xs,[-8,12,46,70,90],[600,622,640,658,670])+R.uniform(-3,4,n),np.full(n,ZF-26.),8,(6,15),('2f6a2e','a4c440'),1.7,bend=1.1)
    reeds(g,-4,52,WL+3,ZF+10,9,26,(28,62));reeds(g,56,84,WL+4,ZF+9,19,8,(16,34))
def near_right(g):
    """오른쪽 물가 끝: 연잎과 갈대"""
    for i,(x,y,rx,f) in enumerate(((452,640,15,1),(486,650,19,0),(515,632,13,0),(530,656,18,1),(470,664,13,0),(424,656,10,0),(500,668,12,0),(538,640,12,0))):lily(g,x,y,rx,ZF+y*.01,40+i,bool(f))
    reeds(g,506,546,WL+3,ZF+12,29,24,(30,76))
def build(s,on=None):
    g=s.g;far(g,on);bank(g);bigtree(g);deck(g);tent(g,on);camp(g,on);lantern(g,238,513,12.5,ZF+12,on=on);rope(g,[(185,259),(185,270)],.6,ZF-40,'4a3a44');lantern(g,185,271,19,ZF-39,on=on);near_right(g)

UW=dict(alb='6f8fc0',dark='3a5a92',warm=None)
def piles(g):
    """데크 말뚝"""
    for i,(x,rad,z,b) in enumerate(((74,5.6,-24,1),(150,5.6,-24,1),(218,5.6,-24,1),(252,5.2,-24,1),(104,6.8,4,0),(180,6.8,4,0),(238,7.4,4,0))):
        t=tube(g,[(x,WL-6,rad),(x,WL+390,rad)],1);r_,L,Q,tx,ty,ra=t;A=C('9a6a48')*(1-.35*(grain(L,Q*rad,50+i)>.6))[...,None];m=(fbm(r_.X,r_.Y,4,7,60+i,3)>.50);A=np.where(m[...,None],C('5a8a58')*(.8+.4*fbm(r_.X,r_.Y,2,2,61,2))[...,None],A);g.put(r_,A,round_n(Q,tx,ty),z+2,1,np.clip((.50 if b else .20)+(r_.Y-WL)/360*(.46 if b else .62),0,.90 if b else .80),line=1.)
def cliff(g):
    """왼쪽 물가 벼랑"""
    R=np.random.default_rng(15);WD=UW
    p=[(-10,WL),(88,WL),(66,706),(50,760),(38,830),(30,910),(22,990),(26,1070),(16,1130),(30,1180),(44,1216),(-10,1230)];r=g.poly(p);wobble(r,99,5.);A,n_,k_,h_,th=stone_tex(r.X,r.Y,98,(26.,30.),alb='6f8fc0',dark='3a5a92',warm=None,moss=.24);g.put(r,A,n_,-14+h_*.3,1-.8*k_,np.clip(.16+(r.Y-WL)/620.,0,.80),line=1.,thin=th)
    for i in range(20):   # 왼쪽 물가 비탈
        t=i/19;y=WL-2+t*300;x=30-62*t**.7+R.uniform(-14,14);rx=R.uniform(18,34)*(1.1-.3*t);rock(g,x,y,rx,rx*R.uniform(.75,1.05),100+i,-10+t*8+R.uniform(0,3),fog=min(.80,.14+t*.60),moss=.34*(1-t),line=1.,**WD)
def under(s):
    """물속: 낮은 모랫바닥, 물풀. 말뚝과 물가 벼랑은 아래로 갈수록 희미해지다 사라진다"""
    g=s.u;WD=UW;wf=lambda y,a=.34:np.clip(a+.00052*(y-WL),0,.95)
    for k,(y0,am,f,z) in enumerate(((1070,46,.90,-60),(1108,34,.82,-50),(1140,24,.72,-40))):   # 멀리 비치는 물속 언덕
        r=g.box(-1,y0-am*2,541,1321);t=y0-am*(fbm(r.X,r.X*0,120,1,90+k,3)-.5)*2-am*.7*sm(150,0,r.X)-am*.7*sm(390,540,r.X);d=r.Y-t;g.put(r.sub(d>0),'4a6a9a',(0,-.6,.8),z,1,f)
        R=np.random.default_rng(k+30);n=90;xs=R.uniform(0,540,n);tt=y0-am*(fbm(xs[None].astype(np.float32),xs[None].astype(np.float32)*0,120,1,90+k,3)[0]-.5)*2-am*.7*sm(150,0,xs)-am*.7*sm(390,540,xs);grass(g,xs,tt+4,np.full(n,z+1.),R.integers(999),(10,34),('2f6a5a','5a9a6a'),2.,f-.05,.2,.8)
    r=g.box(-1,1130,541,1321);t=1206-22*sm(190,-20,r.X)-28*sm(380,560,r.X)-9*(fbm(r.X,r.X*0,60,1,95,3)-.5)*2;d=r.Y-t;N=((fbm(r.X,r.Y,40,9,96,3)-.5)*1.6,-.78-(fbm(r.X,r.Y,14,3.2,97,2)-.5)*1.3,.62);a=mixc('f2c078','c88c50',np.floor(np.clip(fbm(r.X,r.Y,26,7,98,3)*1.3-.1,0,.99)*4)/3);f1,ed,_,_,_,_,_=wor(r.X+(fbm(r.X,r.Y,20,9,99,2)-.5)*16,(r.Y+(fbm(r.X,r.Y,20,9,100,2)-.5)*8)*1.,26,8.5,101);ca=(1-sm(.02,.09,ed))*sm(4,30,d)*sm(.40,.56,fbm(r.X,r.Y,60,20,103,2));a=a*(1-ca[...,None]*.42)+C('fff2c0')*1.2*ca[...,None]*.42;g.put(r.sub(d>0),a,N,0,1,.10+.42*sm(46,0,d))
    R=np.random.default_rng(15);R.random(80)
    for i,(x,y,rx,ry) in enumerate(((12,1218,42,30),(64,1234,24,16),(-8,1180,26,26),(100,1244,15,9),(530,1216,40,32),(482,1236,26,16),(550,1176,24,26),(444,1246,15,9),(330,1250,13,8),(206,1256,11,7),(300,1286,20,10),(150,1282,18,9),(420,1290,22,11))):rock(g,x,y,rx,ry,130+i,6+i*.3,fog=.30,moss=.24,line=1.,**WD)
    for x0,x1,y,n,h in ((250,286,1230,16,(14,36)),(360,392,1234,16,(14,40))):
        xs=R.uniform(x0,x1,n);grass(g,xs,np.full(n,float(y))+R.uniform(-3,6,n),np.full(n,12.),R.integers(999),h,('1f6a4c','8ac04a'),2.6,.24,.4,.6)
    # 항아리, 가라앉은 나무
    x,y=402,1250;r=g.box(x-16,y-30,x+16,y+4);v=(r.Y-(y-26))/28;hw=np.interp(v,[0,.08,.16,.45,1.],[6.5,7.,6,12.5,6.5]);u=(r.X-x-(v-.5)*5)/hw;ln=(np.abs(v-.36)<.02)|(np.abs(v-.42)<.015);g.put(r.sub((np.abs(u)<1)&(v>0)&(v<1)),np.where(ln[...,None],C('c89a6a'),C('8a5a40')*(.85+.3*fbm(r.X,r.Y,5,4,7,2))[...,None]),(u,.1,np.sqrt(np.clip(1-u*u,0,1))+.1),14,np.where(v<.05,.4,1),.28,line=1.)
    bark(g,[(250,1262,7),(290,1249,6),(326,1240,4.6)],9,17,fog=.30,moss=.3);bark(g,[(292,1249,3),(304,1229,2.2),(300,1217,1.2)],10,18,fog=.30)
    for i in range(26):x=R.uniform(120,470);dabs(g,[[x,R.uniform(1232,1312),R.uniform(1.4,3.4),R.uniform(1.,1.8),0,0,-.5,.8,*(C('d8b890')*R.uniform(.7,1.1)),1.,1,.2,.3,0,.6]])
    s.sink(piles,WL+30,WL+330);s.sink(cliff,WL+120,WL+470)

def weed(g):
    """양쪽 바위 앞 물풀(흔들리는 겹)"""
    R=np.random.default_rng(25)
    for x0,x1,y,n,h in ((36,96,1232,46,(24,74)),(448,520,1232,52,(26,88))):xs=R.uniform(x0,x1,n);grass(g,xs,np.full(n,float(y))+R.uniform(-3,6,n),np.full(n,12.),R.integers(999),h,('1f6a4c','8ac04a'),2.6,.24,.4,.6)
def sprites(out,lands=None):
    import common;common.sway(sys.modules[__name__],0,out,'weed',(0,1131,540,1248),weed)
D_=dict
LAMPS=lambda k:[(185,290,ZF-14,C('ffa848')*2.1*k,175),(185,290,ZF-10,C('ffb860')*.8*k,40),(62,548,ZF+22,C('ff8e40')*1.8*k,92),(238,524,ZF+24,C('ffa848')*2.0*k,170),(238,526,ZF+16,C('ffd890')*1.2*k,40)]
TIMES=[
 # 새벽: 안개 낀 분홍빛, 해는 왼쪽 산 너머
 D_(env=Env((-.70,-.42,.56),(.98,.62,.52),(.52,.50,.88),(.44,.38,.48),'8a86d8',steps=(.10,.36,.64,.88)),fog2='f0b4c8',sky=[(0,'3a4fb4'),(120,'6a6fcc'),(220,'b48fd0'),(300,'f0aebc'),(380,'ffd8b8')],water=D_(stops=[(0,'c08ec0'),(.3,'6f74c8'),(1,'3a52a8')],refl=(.70,.20),spark='ffe0d0',shadow=[(-10,262,606,674,.36)],edge='ffe8e0'),deep=[(WL,'5a86d0'),(760,'3f66b8'),(960,'2f4a98'),(1180,'213474'),(1320,'1a2860')],uenv=Env((-.25,-.9,.35),(.66,.68,.86),(.34,.40,.74),(.22,.26,.46),'2f4a98'),line='ffe0e8',mist=.34),
 D_(env=Env((.55,-.72,.50),(1.02,.92,.70),(.50,.72,1.20),(.50,.55,.46),'2a78f4'),fog2='62b0ff',sky=[(0,'0a66e6'),(200,'2a8cf6'),(400,'74c4ff'),(482,'a8dcff')],water=D_(stops=[(0,'1f8cf0'),(.25,'0a68de'),(1,'0450c4')],shadow=[(-10,262,606,674,.42)]),deep=[(WL,'12aef2'),(730,'0a84e6'),(860,'0660c8'),(1040,'0548a4'),(1200,'06387e'),(1320,'052c68')],uenv=Env((.25,-.9,.35),(.80,.94,1.0),(.32,.52,.88),(.24,.34,.5),'0648a8'),line='c8f4ff'),
 # 저녁: 오른쪽에서 낮게 드는 주황빛
 D_(env=Env((.82,-.34,.46),(1.30,.66,.30),(.44,.38,.78),(.46,.28,.34),'a85a9c',steps=(.08,.32,.60,.85)),fog2='ff9a6a',sky=[(0,'2c2f86'),(110,'6a3f9a'),(205,'c8508c'),(280,'ff8258'),(350,'ffc66a')],haze=('ffe08a',.45,330,50),water=D_(stops=[(0,'ff9a5a'),(.28,'b04f88'),(1,'4a2f80')],refl=(.72,.24),spark='ffd890',shadow=[(-10,262,606,674,.40)],sunx=440,sunc='ffe09a',edge='ffe4b0'),lights=LAMPS(.55),deep=[(WL,'8a4a9c'),(760,'5c3a90'),(960,'3c2c78'),(1180,'281f58'),(1320,'1f1848')],uenv=Env((.35,-.85,.35),(1.0,.62,.56),(.42,.34,.70),(.28,.20,.40),'3c2c78'),line='ffd0a0'),
 # 밤: 달빛과 등불
 D_(env=Env((.42,-.76,.50),(.34,.46,.80),(.13,.20,.46),(.10,.13,.24),'12307a',rim='b0d0ff',rim_a=.30),fog2='2a5aa8',sky=[(0,'050a2c'),(180,'0a1a52'),(360,'143680'),(482,'2c62b0')],water=D_(stops=[(0,'1c4c9c'),(.3,'0e2c70'),(1,'081c50')],refl=(.72,.26),spark='a8d0ff',shadow=[(-10,262,606,674,.45)],sunx=414,sunc='c8e4ff',edge='a8d0ff'),deep=[(WL,'0e3c86'),(760,'0a2a68'),(960,'081e50'),(1180,'06153a'),(1320,'051030')],uenv=Env((.25,-.9,.35),(.26,.38,.66),(.12,.20,.44),(.08,.12,.24),'081e50'),line='9cc8f4',
    lights=LAMPS(1.)),
]
for t_ in TIMES:t_['stand']=[(x-6,x+6,WL-26,25,.80,(ZF-26,ZF-14)) for x in (74,150,218,252)]
def make():
    """켜진 등이 있는 판과 없는 판을 만들어 네 시간대를 그린다"""
    o=[]
    for on in (None,'ffc860'):
        s=Scene(HZ,WL);build(s,on);under(s);f=Scene(HZ,WL);far(f.g,on);o.append((s,f))
    return o
def far(g,on=None):hills(g);right_hill(g);village(g,on);dam(g,378,378+152/6*7,-60,.09,on);intake(g,352,-20,.07,on);truss(g,360,372,HZ-44,-24,.08);boat(g,262,HZ+7,30,40,3,fog=.05);boat(g,292,HZ+3,20,38,4,'b87a4a','d8583c',.07,True)
