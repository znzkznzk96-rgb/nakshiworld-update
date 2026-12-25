# 3번 타일 바다: 반쯤 잠긴 타일 도시. 왼쪽은 돔 정자, 건너편은 꽃 모자이크 문과 흰 집 언덕, 타일 등대
from tilework import *
from scene import *
W,H,HZ,WL,DECK=540,1322,558,658,598
ZF=1000.
STEPS=((258,622),(280,635),(302,648))   # 계단마다 (오른쪽 끝, 윗면)
TEAL=dict(alb='3aaea6',alb2='1c8698')
def far(g,on=None):
    # 먼 바위섬
    X,Z=np.meshgrid(np.arange(0,W,1.),np.arange(0,150,1.));wx=(fbm(X,Z,40,40,61,3)-.5)*40;h=np.zeros(X.shape,np.float32)
    for px,pz,ph,pr in ((40,70,96,90),(120,90,74,80),(210,60,50,70),(290,90,66,80),(400,100,120,120),(520,90,104,110)):q=np.hypot((X+wx-px)/pr,(Z-pz)/pr);h=np.maximum(h,ph*np.clip(1-q,0,1)**1.05)
    h=h+ridged(X,Z,17,(44,22,11),.30)*np.clip(h/36,.1,1)-7;h=cv2.GaussianBlur(erode(h,60000,7,ero=.22),(0,0),.9);L=Land(g,h,1.,0,HZ-3,9,-3000);r,D,V,N=L.region();r.m&=V>-3;N=cv2.GaussianBlur(N,(0,0),2.);N=N/(np.linalg.norm(N,axis=2,keepdims=True)+1e-6);f=fbm(r.X,V,14,8,31,3);g.put(r,mixc('8a94b0','b8c4b0',f),(N[...,0]+(f-.5)*.4,N[...,1],N[...,2]),-3000-D,1,.52+.14*sm(0,150,D))
    aqueduct(g);gate(g,on);city(g,on);sailboat(g,206,HZ+3,1.0,26,.10);sailboat(g,352,HZ+6,1.35,30,.06,flip=True);sailboat(g,250,HZ-1,.6,20,.22)
def aqueduct(g):
    """멀리 이어진 이층 수로. 오른쪽 끝은 물탑"""
    f=.36;z=-700;y0=HZ-92;holes=[shoe(64+i*34,HZ,22,56,1.0) for i in range(5)]+[shoe(58+i*17,HZ-62,10,20,1.0,10) for i in range(11)];tiled(g,[(38,HZ),(38,y0),(236,y0),(236,HZ)],(.1,0,1),z,(6.,5.),3,f,.3,holes,alb='5ab0ac',alb2='3c8ca0',streak=.4,wear=.08)
    for yy in (y0-1.5,HZ-64):trim(g,36,yy,238,yy+3.4,z+2,f,line=.3)
    for i in range(5):around(g,shoe(64+i*34,HZ,25,57.5,1.0)[1:-1],3.2,z+1,f,i,None,'ecd8ac','e0c898',line=.2)
    for i in range(6):drape(g,[(44+i*31,y0+2),(58+i*31,y0+3)],z+4,i,(1.6,3.),.6,('2a6a5c','5c9a50','a8c45c'),(1.3,.9),f,.2,1.2)
    x0,x1=230,255;c=(x0+x1)/2;tiled(g,[(x0,HZ),(x0,y0-22),(x1,y0-22),(x1,HZ)],(.1,0,1),z+4,(6.25,5.),8,f,.3,[shoe(c,HZ,11,22,1.0,10)],frame=((x0,HZ-115),(25,0),(0,115)),alb='62b8b2',alb2='3f90a4',streak=.4)
    for yy in (y0-25,y0-1.5,HZ-64):trim(g,x0-2,yy,x1+2,yy+3.4,z+6,f,line=.3)
    r=g.poly(shoe(c,y0-5,7,13,1.0,10));g.put(r,'2c5a78',(0,0,1),z+4.5,.7,f);dome(g,c,y0-25,10.5,11.5,z+6,9,f,ribs=6,line=.3);drape(g,[(x0-1,HZ-62),(x0+9,HZ-61)],z+9,12,(1.6,3.),.6,('2a6a5c','5c9a50','a8c45c'),(1.3,.9),f,.2)
def gate(g,on):
    """물에 선 꽃 모자이크 문"""
    x,z,f=300,-60,.09;w,h=88,150;y0=HZ-h;hole=shoe(x,HZ,50,104,1.10);p=[(x-w/2,HZ),(x-w/2,y0),(x+16,y0),(x+22,y0+9),(x+30,y0+6),(x+34,y0+22),(x+w/2,y0+30),(x+w/2,HZ)]
    tiled(g,p,(.10,0,1),z,(8.,8.),11,f,.55,[hole],streak=.4,wear=.07,**TEAL)
    r=g.poly(p,[hole]);q=(np.abs(np.abs(r.X-x)-(w/2-4.5))<4.5);A,nx,ny,k=glaze(np.abs(r.X-x)-(w/2-9),r.Y-HZ,(9.,9.),12,'ecdcb8','dcc89c','lily','2f8cac','e8763c');g.put(r.sub(q),A,(.1+nx,ny,1),z+1.6,1-k,f,line=.4)
    around(g,shoe(x,HZ,68,115,1.10)[1:-1],16,z+3,f,13,'flower',tile=13.,cut=lambda X,Y:Y<HZ-58);[trim(g,x+q,HZ-59,x+q+25,HZ-52.4,z+7,f,line=.5) for q in (-w/2-3,w/2-22)];around(g,shoe(x,HZ,51.5,105,1.10)[1:-1],2.6,z+4.6,f,14,None,'f0dcac','e8d09c',cut=lambda X,Y:Y<HZ-56)
    trim(g,x-w/2-4,y0-1,x+18,y0+4.6,z+5,f);tiled(g,[(x-w/2-1,y0-9),(x+14,y0-9),(x+16,y0-1),(x-w/2-1,y0-1)],(.1,0,1),z+3,(8.,8.),15,f,.4,pat='star',alb='ecdcb8',alb2='dcc89c',c1='2f8cac');trim(g,x-w/2-4,y0-13,x+14,y0-8.6,z+6,f)
    for a in (-34,-14,6):dome(g,x+a,y0-12.6,8.2,9.6,z+4,a+90,f,ribs=6,line=.4)
    trim(g,x-w/2-6,HZ-9,x-20,HZ-4,z+6,f);trim(g,x+20,HZ-9,x+w/2+6,HZ-4,z+6,f);drape(g,[(x+16,y0+4),(x+26,y0+8),(x+36,y0+26),(x+44,y0+32)],z+8,16,(2.6,4.6),.8,('1f5a40','4c8a38','a4c044'),(1.7,1.1),f,.35,1.6);drape(g,[(x-46,y0-10),(x-34,y0-11)],z+8,17,(2.4,4.),.8,('1f5a40','4c8a38','a4c044'),(1.7,1.1),f,.35,1.8)
    for i,(a,rx) in enumerate(((-52,8),(-40,5),(50,9),(38,5),(62,5))):rock(g,x+a,HZ-rx*.2,rx,rx*.7,i+40,z+8,'8cb0b4','4c7c90','d8c8a8',fog=f,floor=HZ,wet=HZ-1,line=.4)
def city(g,on):
    gs=.5;x0=340;X,Z=np.meshgrid(np.arange(0,W-x0+6,gs),np.arange(0,110,gs));U=X+x0;h=(7*sm(0,4,Z+(fbm(X,Z,9,6,11,2)-.5)*4)+(86*sm(2,84,Z+(fbm(X,Z,40,30,12,2)-.5)*26))*sm(352,496,U)+7*(fbm(X,Z,26,20,13,3)-.45))*sm(338,372,U)-3;L=Land(g,h,gs,x0,HZ,14,0);r,D,V,N=L.region();r.m&=V>-1.5;k=fbm(r.X,D,12,8,41,3);a=mixc('c8a884','8aa058',sm(.44,.56,k));st=sm(1.,1.5,np.hypot(N[...,0],1/np.maximum(.1,-N[...,1])-1));a=a*(1-st[...,None])+C('d0b490')*st[...,None];g.put(r,a,(N[...,0],N[...,1],N[...,2]),-D,1,.07+.08*sm(0,110,D))
    P=[(518,86,34,30,'dome',2,2,0),(482,80,26,20,'flat',2,1,5),(454,72,24,18,'gable',2,1,5),(506,66,30,20,'rail',2,1,6),(532,60,26,22,'flat',1,1,0),(470,58,26,24,'dome',2,2,6),(440,52,22,16,'flat',2,1,5),(500,46,28,18,'flat',2,1,6),(528,40,28,24,'gable',2,1,0),(456,38,28,20,'rail',2,1,6),(424,34,20,15,'gable',1,1,4),(484,28,26,22,'dome',2,1,5),(512,22,28,20,'flat',2,1,6),(440,20,24,17,'flat',2,1,5),(470,12,26,17,'gable',2,1,5),(406,17,20,14,'flat',1,1,4),(500,6,30,18,'rail',3,1,0),(424,6,22,13,'flat',2,1,4),(536,8,24,20,'flat',1,1,0)]
    for i,(x,d,w,hh,top,win,fl,dd) in enumerate(P):
        y,z=L.at(x-w/2+w/2,d);f=.06+.0010*d;whitehouse(g,x-w/2,float(y)+1.5,w,hh*(1.25 if fl==2 else 1.),float(z)+1,i,f,on,dd,top,win=win,floors=fl,awn=('e8603c','2f8cac','e8a03c',None)[i%4]);xs=np.arange(x-w/2-2,x+w/2+4,3.2)
        if i%2==0:skirt(g,x-w/2-3,x+w/2+3,float(y)+2.2,float(z)+1,i+50,f,('1f5a40','4c8a38','a4c044'),('ff6a9a','ffd040')[i%4//2],.8,.4)
    R=np.random.default_rng(6)
    for x,d,h in ((494,58,22),(438,44,20),(520,30,24),(456,8,22),(404,10,20),(486,4,20),(388,8,17),(540,50,22)):y,z=L.at(x,d);palm(g,x,float(y)+1,h,float(z)+3,x,.08)
    for x,d,w in ((466,74,13),(422,24,11),(498,18,11),(450,30,10),(414,10,10),(530,74,12)):y,z=L.at(x,d);tree(g,x,float(y)+1,w*1.1,w,x,float(z)+2,('1f5a48','4c8040','a0b850'),fog=.10)
    for x in np.arange(362,545,7.):rx=R.uniform(4,9);rock(g,x,HZ-rx*.3,rx,rx*.75,int(x),6,'c0a890','8a7484','f0d0a8',fog=.06,floor=HZ,wet=HZ-1,line=.45)
    lighthouse(g,388,L,on)
    for i in range(12):plank(g,(406+i*3.6,HZ-3.2),(1.8,-3.4),(3.3,0),(0,-.93,.36),12,'d0a070',300+i,.05,.3,wear=.1)
    g.put(g.box(405,HZ-3.2,450,HZ-1.4),'8a5a3a',(0,0,1),12.5,1,.05,line=.4)
def lighthouse(g,x,L,on):
    z,f=8,.05;y,_=L.at(x,14);y=float(y)+4;h=172;t0=y-h
    r=g.poly([(x-15,y),(x-9.5,t0),(x+9.5,t0),(x+15,y)]);v=(r.Y-t0)/h;hw=9.5+5.5*v;u=(r.X-x)/hw;s=np.arcsin(np.clip(u,-1,1))*hw;b=np.floor((r.Y-t0)/28);bf=((r.Y-t0)/28)%1;A,nx,ny,k=glaze(s,r.Y-t0,(5.6,5.6),21,'f0ead8','dcd4c0',None,wear=.04);B,nx2,ny2,k2=glaze(s,r.Y-t0,(9.33,9.33),22,'2f9ca8','1a7890','star');m=bf<.333;A=np.where(m[...,None],B,A);g.put(r,A,(u*.95+np.where(m,nx2,nx)*.6,np.where(m,ny2,ny)*.6,np.sqrt(np.clip(1-u*u,0,1))+.1),z+np.sqrt(np.clip(1-u*u,0,1))*8,1-np.where(m,k2,k),f,line=.6)
    for i in range(7):yy=t0+28*i;w=9.5+5.5*(yy-t0)/h;ring(g,x,yy,w+1.3,2.4,z+1,f,line=.4);i and ring(g,x,yy+9.6,w+.9,1.8,z+1,f,line=.3)
    for yy in (t0+48,t0+104):window(g,(x-2.4,yy),(4.8,0),(0,8),(.1,0,1),z+9,3,f,'f8ecd0','2f5f94',on,None,None,True,.5,True)
    ring(g,x,t0-1,14,4.6,z+2,f);r=g.box(x-13.5,t0-11,x+13.5,t0-3);g.put(r.sub((np.abs(((r.X-x)/3.)%1-.5)<.2)|(r.Y<t0-9.6)),'f0dcac',(0,-.3,.9),z+10,1,f,line=.35)
    r=g.box(x-7.5,t0-24,x+7.5,t0-3);u=(r.X-x)/7.5;bar=np.abs(((u*2.+.5)%1)-.5)>.40;A=np.where(bar[...,None],C('f0dcac'),mixc('5aa0b8','e8fcff',(np.abs(u+.3-(r.Y-t0)*.01)<.2)*.8));em=None if on is None else np.where(bar[...,None],0,C('ffe8a0')*1.15);g.put(r,A,(u*.9,0,.6),z+3,1,f,emis=em,line=.5);ring(g,x,t0-24.6,10.4,3.4,z+3,f);dome(g,x,t0-25,9.2,12,z+3,5,f,ribs=6,line=.5)
    if on is not None:g.lit.append((x,t0-13,z+24,C('ffd070')*1.6,60))
def temple(g,on=None):
    """앞쪽 돔 정자"""
    F=DECK+9;zb=ZF-40
    # 뒷벽과 문
    hole=shoe(4,DECK-8,56,150,1.06);tiled(g,[(-10,DECK-8),(-10,180),(40,180),(40,DECK-8)],(.25,0,.97),zb,(12.,12.),31,0.,.8,[hole],streak=.4,**TEAL);r=g.poly(hole);g.put(r,mixc('16324c','2c5a78',sm(-20,30,r.X)),(0,0,1),zb-12,.55,emis=None if on is None else C('ff9a50')*.10);around(g,shoe(4,DECK-8,72,160,1.06)[1:-1],13,zb+2,0.,32,'flower',tile=12.);around(g,shoe(4,DECK-8,57,151,1.06)[1:-1],2.6,zb+3.4,0.,33,None,'f0dcac','e8d09c')
    trim(g,-10,356,40,362,zb+4);tiled(g,[(-10,362),(40,362),(40,378),(-10,378)],(.25,0,.97),zb+1,(16.,16.),34,0.,.5,pat='key',alb='ecdcb8',alb2='dcc89c',c1='2f8cac');trim(g,-10,377,40,383,zb+4);trim(g,-10,206,40,212,zb+4)
    # 천장과 돔, 처마
    dome(g,84,142,152,120,ZF-60,41,ribs=15,row=9.,line=1.,finial=False);tiled(g,[(-10,146),(234,146),(234,176),(-10,176)],(.05,0,1),ZF-6,(15.,15.),42,0.,.9,frame=((-21,146),(255,0),(0,30)),pat='flower',**TEAL);edge_trim(g,231,146,236.4,176,ZF-3,line=.8);trim(g,-10,138,240,147,ZF-1,line=.9);trim(g,-10,175,242,183,ZF-1,line=.9);trim(g,-10,183,238,187,ZF-3,bead=5.,line=.6)
    for i in range(17):   # 처마 밑 술 장식
        x=6+i*14;r=g.box(x-6.6,186,x+6.6,204);q=((r.X-x)/6.4)**2+np.clip((r.Y-190)/11,0,None)**2;A=C(('f0e2bc','2f9ca8','e8763c')[i%3])*(.9+.14*fbm(r.X,r.Y,4,5,i,2))[...,None];A=np.where((q>.72)[...,None],C('f0b83c'),A);g.put(r.sub(q<1),A,((r.X-x)*.05,-.05,1),ZF-8+(i%2)*.8,1,0.,line=.8,thin=.3);b=g.box(x-2,200,x+2,206);g.put(b.sub(np.hypot(b.X-x,b.Y-202.6)<1.6),'f0b83c',(.2,-.3,.9),ZF-6,1,0.,line=.6)
    curtain(g,50,92,188,DECK-12,ZF-22,43,'e06a48',tie=404);pillar(g,34,187,DECK-1,13,ZF-14,44,line=1.);pillar(g,216,187,DECK-1,12,ZF-10,45,line=1.)
    drape(g,[(150,190),(176,188),(204,190),(236,186)],ZF-4,46,(3,5.5),.7,('1f5a3c','4c8a34','a4c040'),(2.2,1.45),0.,.5,2.2);[vine(g,x,192,n,ZF-3,x) for x,n in ((8,20),(18,30))];drape(g,[(-6,188),(20,190)],ZF-5,47,(3,5.5),.7,('1f5a3c','4c8a34','a4c040'),(2.2,1.45),0.,.5,2.)
    rope(g,[(146,186),(146,214)],.7,ZF-20,'8a6a3c');lantern(g,146,216,21,ZF-18,on=on,frame='2f6a80',brass='f0b83c')
    # 바닥: 무늬 타일과 양탄자
    r=quad(g,(-10,F),(246,0),(12,-24));a,b=para(r,(-10,F),(246,0),(12,-24));A,nx,ny,k=glaze(a*246,b*24,(17.,8.),48,'d8d4c4','b8c8c4','diamond','2f8cac','e8763c',gr=.4,wear=.03,every=2);g.put(r,A,(nx*.3,-.93,.36),ZF-2,1-k,line=.8);r=quad(g,(98,F-3),(104,0),(8,-17));a,b=para(r,(98,F-3),(104,0),(8,-17));q=(np.minimum(a,1-a)*104<4)|(np.minimum(b,1-b)<.18);p,_=motif('diamond',((a*8)%1)*2-1,b*2-1);A=np.where(q[...,None],C('f0c878'),np.where(p[...,None],C('f0e2bc'),C('c8503c')));fr=(np.minimum(a,1-a)*104<1.6)&((b*9%1)<.5);g.put(r.sub(~fr),A*(.88+.2*(fbm(r.X,r.Y,1.3,1.2,49,1)>.5))[...,None],(0,-.93,.36),ZF-1.4,1,line=.7)
    x1=236;tiled(g,[(-10,F),(x1,F),(x1,F+17),(-10,F+17)],(0,-.05,1),ZF,(16.,16.),50,0.,.9,frame=((x1-256,F+2),(256,0),(0,16)),pat='key',alb='ecdcb8',alb2='dcc89c',c1='2f8cac');trim(g,-10,F-2,x1+3,F+3.5,ZF+2,line=.9);trim(g,-10,F+17,x1+2,F+22,ZF+2,line=.9);edge_trim(g,x1-3.4,F+3,x1+1.6,F+18,ZF+1.4,line=.8);g.put(quad(g,(x1+2,F-2),(12,-24),(0,24)),'8ab8b4',(.92,0,.4),ZF-1,1,line=.9)
    tiled(g,[(-10,F+22),(x1-6,F+22),(x1-6,WL+4),(-10,WL+4)],(0,0,1),ZF-2,(17.,11.),51,0.,.9,frame=((x1-6-255,F+22),(255,0),(0,33)),streak=.5,alb='359c98',alb2='1c7484',occ=lambda X,Y:1-.45*sm(WL-24,WL,Y))
    for i,(b,c) in enumerate(STEPS):   # 바다로 내려가는 계단
        a=x1-8;z=ZF+3+i*1.5;h=WL+4-c;tiled(g,[(a,c),(b,c),(b,WL+4),(a,WL+4)],(0,0,1),z,(11.,6.6),52+i,0.,.9,frame=((b-99,WL+4-39.6),(99,0),(0,39.6)),alb='359c98',alb2='1c7484',occ=lambda X,Y:1-.40*sm(WL-10,WL,Y));tiled(g,[(b,c),(b+5,c-5.5),(b+5,WL-1.5),(b,WL+4)],(.92,0,.4),z-.6,(5.,6.6),62+i,0.,.7,frame=((b,WL+4-39.6),(5,-5.5),(0,39.6)),alb='2c868a',alb2='185e70')
        g.put(quad(g,(a,c),(b-a,0),(5,-5.5)),mixc('ece4d0','cfc8b8',(fbm(*[getattr(quad(g,(a,c),(b-a,0),(5,-5.5)),q) for q in 'XY'],9,3,55+i,2)>.56)*1.),(0,-.93,.36),z-.4,1,line=.6);trim(g,a,c-.8,b+1.2,c+2.4,z+1.4,line=.7);g.put(quad(g,(b+1.2,c-.8),(5,-5.5),(0,3.2)),'b8b49c',(.92,0,.4),z+.4,1,line=.6)
    pot(g,60,DECK-1,12,20,ZF+4,55);pot(g,247,F+13.4,8.5,14,ZF+8,56,'2f8cac','wave',True,'ffd040')
    for x,w,h,c,p,s_ in ((198,8,19,'e0c090','zig',57),(186,6,13,'3a8cac','wave',58)):pot(g,x,DECK-2,w,h,ZF+(1 if w>7 else 3),s_,c,p,False)
wf=lambda y:np.clip(.10+(y-WL)/420.,0,.80)
def stone(g,p,z,sd,holes=(),k=1.):
    r=g.poly(p,holes);A,nx,ny,q=glaze(r.X+(np.floor(r.Y/11)%2)*9,r.Y,(18.,11.),sd,'3f8c98','2a6680',gr=.9,wear=.05,gloss=.0);m=fbm(r.X,r.Y,6,9,sd+1,3)>.58;A=np.where(m[...,None],C('5a9a70')*(.8+.4*fbm(r.X,r.Y,2,2,sd+2,2))[...,None],A);g.put(r,A,(nx,ny,1),z,(1-q)*k,wf(r.Y),line=1.)
def piers(g):
    """무지개다리를 받친 두 기둥"""
    for i,(a,b) in enumerate(((-10,44),(168,212))):stone(g,[(a,WL+72),(b,WL+72),(b,WL+480),(a,WL+480)],1,63+i)
def under(s):
    """물속. 다리 기둥은 아래로 갈수록 희미해지다 사라진다"""
    g=s.u;U=dict(alb='4aa8b0',alb2='2c7c98')
    stone(g,[(-10,WL),(306,WL),(306,WL+16),(-10,WL+16)],4,61);A_=106;stone(g,[(-10,WL+14),(286,WL+14),(286,WL+30),(262,WL+30),(262,WL+44),(238,WL+44),(238,WL+58),(212,WL+58),(212,WL+76),(-10,WL+76)],0,62,[[(A_-62,WL+90)]+[(A_-62*math.cos(t),WL+78-52*math.sin(t)) for t in np.linspace(0,math.pi,20)]+[(A_+62,WL+90)]])
    for a,b in ((-10,44),(168,212)):trim(g,a-3,WL+68,b+3,WL+76,6,.32,'c8d4c0',line=.8)
    around(g,[(A_-68*math.cos(t),WL+78-58*math.sin(t)) for t in np.linspace(0,math.pi,24)],9,3,.30,65,'flower',tile=9.,cut=lambda X,Y:Y<WL+70)
    y0=1252;r=g.box(-1,y0,541,H);q=1/(1+(r.Y-y0)*.012);x=(r.X-270)*q;y=(r.Y-y0)*1.6;A,nx,ny,k=glaze(x+400,y,(20.,17.),66,'4ab0b0','2c88a0',None,gr=.7,wear=.06,gloss=.2);d=np.hypot(r.X-280,(r.Y-1300)*2.6);A=np.where(((d<92)&(d>78))[...,None],C('ecd8ac'),A);A=np.where((d<70)[...,None],np.where((np.abs(np.cos(np.arctan2((r.Y-1300)*2.6,r.X-280)*6))*52+14>d)[...,None],C('f0e2bc'),C('e8763c')),A);g.put(r,A,(nx*.3,-.8,.6),0,1-k,.12+.40*sm(40,0,r.Y-y0));trim(g,-1,y0-2,541,y0+3,1,.42,line=.4)
    for i,(w,yy) in enumerate(((60,1190),(96,1212),(132,1234))):tiled(g,[(-6,yy),(w,yy),(w,y0+4),(-6,y0+4)],(0,0,1),4+i*2,(14.,9.),67+i,.34,.8,**U);trim(g,-6,yy-2,w+3,yy+3.4,6+i*2,.32,line=.7)
    for x,yy,sd in ((484,1108,70),(528,1062,71)):pillar(g,x,yy,y0+6,15,4,sd,'flute',.40,1.,b='b8ccc8',cap='c8d0c0')
    tiled(g,[(466,1096),(560,1088),(560,1106),(468,1112)],(0,-.1,1),20,(12.,9.),72,.38,.9,**U);log_=[(340,1262),(420,1242)];r,L,Q,tx,ty,ra=tube(g,[(334,1270,13),(430,1244,13)],1);a=np.arcsin(np.clip(Q,-1,1))*13;fl=(a/5.4)%1-.5;g.put(r,C('b8ccc8')*(.85+.2*fbm(r.X,r.Y,5,5,73,3))[...,None],round_n(Q,tx,ty),14,1-.45*(np.abs(fl)>.4),.28,line=1.)
    R=np.random.default_rng(15)
    for x0,x1,y,n,h in ((8,70,1192,24,(16,46)),(320,350,1268,14,(12,30)),(200,240,1264,16,(14,40))):xs=R.uniform(x0,x1,n);grass(g,xs,np.full(n,float(y))+R.uniform(-3,6,n),np.full(n,22.),R.integers(999),h,('1f7a5c','8ac85a'),2.6,.28,.4,.6)
    for i,(x,y,rx,ry) in enumerate(((520,1296,38,26),(456,1306,20,12),(40,1300,26,16),(176,1310,18,10))):rock(g,x,y,rx,ry,130+i,24+i*.3,'6fa0b0','3a6880',None,fog=.26,moss=.30)
    for x,y,s_ in ((400,1290,1.),(118,1298,.8),(232,1306,.7)):   # 불가사리
        for i in range(5):an=i*1.2566-1.57;dabs(g,[[x+math.cos(an)*4*s_,y+math.sin(an)*2.6*s_,5*s_,2.*s_,math.atan2(math.sin(an)*.65,math.cos(an)),0,-.5,.8,*(C('f08050')),30,1,.14,.8,0,.6]])
    s.sink(piers,WL+110,WL+430)
def build(s,on=None):g=s.g;far(g,on);temple(g,on);under(s)
def vines(g):
    """처마에서 늘어진 덩굴(흔들리는 겹)"""
    for x,n in ((160,16),(172,24),(190,13),(203,19),(228,28),(236,18)):vine(g,x,192,n,ZF-3,x)
def weed(g):
    R=np.random.default_rng(25)
    for x0,x1,y,n,h in ((92,150,1254,30,(20,60)),(440,520,1262,46,(26,84))):xs=R.uniform(x0,x1,n);grass(g,xs,np.full(n,float(y))+R.uniform(-3,6,n),np.full(n,22.),R.integers(999),h,('1f7a5c','8ac85a'),2.6,.28,.4,.6)
def sprites(out,lands=None):
    import common,sys;me=sys.modules[__name__];common.sway(me,2,out,'vine',(150,186,246,288),vines,False);common.sway(me,2,out,'weed',(84,1161,528,1272),weed)
def make():
    o=[]
    for on in (None,'ffc860'):s=Scene(HZ,WL,W,H);build(s,on);f=Scene(HZ,WL,W,H);far(f.g,on);o.append((s,f))
    return o
D_=dict
SH=[(-10,300,600,664,.36)]
LAMPS=lambda k:[(146,236,ZF-4,C('ffb050')*2.4*k,190),(146,236,ZF-6,C('ffb860')*.8*k,40),(6,520,ZF-10,C('ff9040')*1.0*k,90)]
TIMES=[
 D_(env=Env((-.66,-.44,.60),(1.0,.70,.56),(.56,.54,.86),(.48,.44,.50),'a89cd0',steps=(.10,.36,.64,.88)),fog2='ffcfc0',sky=[(0,'4a5cb8'),(150,'8a86cc'),(300,'e0a4c8'),(420,'ffc8b0'),(540,'fff0c8')],water=D_(stops=[(0,'e8b8c8'),(.3,'8c94cc'),(1,'4a78b8')],refl=(.66,.18),spark='fff0e0',shadow=SH,edge='fff0e4'),deep=[(WL,'7aa4d0'),(760,'5080bc'),(960,'365e9c'),(1200,'243f74'),(H,'1c335e')],uenv=Env((-.25,-.9,.35),(.70,.72,.84),(.36,.44,.72),(.24,.28,.44),'365e9c'),line='fff0e4',mist=.30),
 D_(env=Env((.55,-.72,.50),(1.02,.92,.72),(.50,.76,1.08),(.48,.60,.54),'4cc0ec'),fog2='9cecf0',sky=[(0,'22a0ec'),(200,'50c8f4'),(400,'92ecf0'),(558,'d4fff0')],water=D_(stops=[(0,'4ce0d8'),(.25,'18bcc8'),(1,'0a90b8')],shadow=SH,refl=(.56,.12)),deep=[(WL,'18ccc8'),(740,'06a8c0'),(880,'047eb4'),(1080,'055a9c'),(1240,'054484'),(H,'053a74')],uenv=Env((.25,-.9,.35),(.84,.98,.96),(.32,.58,.82),(.24,.40,.5),'047eb4'),line='e0fffa'),
 D_(env=Env((.82,-.34,.46),(1.30,.70,.34),(.48,.40,.76),(.50,.32,.36),'c86c98',steps=(.08,.32,.60,.85)),fog2='ffb478',sky=[(0,'3a2f88'),(130,'84409c'),(260,'e05c84'),(390,'ff9a5c'),(540,'ffe08c')],haze=('fff0a0',.5,500,70),water=D_(stops=[(0,'ffb068'),(.28,'d06c80'),(1,'5c4490')],refl=(.70,.22),spark='ffe0a0',shadow=SH,sunx=300,sunc='ffeaa8',edge='ffecc0'),deep=[(WL,'a86494'),(760,'74509a'),(960,'4c3c84'),(1200,'312a64'),(H,'262450')],uenv=Env((.35,-.85,.35),(1.0,.68,.60),(.44,.38,.72),(.30,.22,.40),'4c3c84'),line='ffe6b0',lights=LAMPS(.55)),
 D_(env=Env((.42,-.76,.50),(.36,.50,.80),(.14,.24,.46),(.10,.16,.24),'14407c',rim='b0e0ff',rim_a=.30),fog2='3c90b4',sky=[(0,'061034'),(200,'0c2460'),(400,'1c5490'),(558,'3a94b4')],water=D_(stops=[(0,'2c7ca4'),(.3,'134c80'),(1,'0a2c5c')],refl=(.72,.24),spark='b0ecff',shadow=SH,sunx=300,sunc='d0f4ff',edge='a8e8ff'),deep=[(WL,'146a94'),(760,'0e4c7c'),(960,'0a345e'),(1200,'072344'),(H,'061c3a')],uenv=Env((.25,-.9,.35),(.28,.44,.66),(.13,.26,.44),(.08,.15,.24),'0a345e'),line='a4ecf8',lights=LAMPS(1.)),
]
