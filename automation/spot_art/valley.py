# 2번 거꾸로 폭포 계곡: 호수 물이 하늘에 뜬 섬으로 거꾸로 솟는다. 왼쪽은 이끼 낀 절벽과 돌계단, 굽은 소나무
from crag import *
from scene import *
W,H,WL,DECK=594,1532,674,598
ZF=1000.
FX=422   # 물기둥 한가운데
FAR=('2a6a5c','5c9a58','a8c860');MID=('24603c','4f8c34','a4c246')
def back(g):
    R=np.random.default_rng(2)
    for x,h,w,f,z in ((112,330,60,.70,-960),(560,372,64,.68,-950),(500,300,50,.66,-940),(246,392,62,.62,-930),(330,300,56,.60,-920),(170,262,54,.58,-910),(372,212,60,.54,-900)):karst(g,x,WL+2,w,h,z,f,int(x),'a4b4c8','6478a0','d0c8c8',R.uniform(-.2,.2),FAR,.7)
    for x,h,w,f,z in ((562,452,82,.34,-520),(196,352,90,.34,-510),(488,262,64,.30,-500),(316,236,58,.30,-490)):karst(g,x,WL+2,w,h,z,f,int(x)+1,'a8b0bc','54648a','dcc4a8',R.uniform(-.15,.15),FAR,1.)
    karst(g,350,WL+2,56,132,-200,.14,91,'a0a6b0','4c5a7e','d8b898',.1,MID,1.2);karst(g,528,WL+2,70,176,-190,.12,92,'a0a6b0','4c5a7e','d8b898',-.1,MID,1.2)
def shrine(g,x,y,z,on=None,fog=.05):pavilion(g,x,y,62,z,fog,on)
def pavilion(*a,**k):
    import reservoir;return reservoir.pavilion(*a,**k)
def islands(g,on):
    for x,y,w,d,f,s_ in ((246,196,52,28,.34,31),(548,214,58,32,.30,32),(300,252,30,18,.40,33)):isle(g,x,y,w,d,-420+s_,f,s_,FAR,vines=.5);tree(g,x-w*.12,y+1,w*.55,w*.44,s_,-400+s_,FAR,fog=f);conifer(g,x+w*.22,y+1,w*.5,w*.24,s_+5,-399+s_,FAR,fog=f)
    x,y=FX+2,292;isle(g,x,y,196,72,0,.06,7,MID);R=np.random.default_rng(3)
    for a,h,w,k in ((-84,30,26,0),(-68,42,34,0),(-50,50,22,1),(84,34,28,0),(70,46,22,1),(-36,26,20,0),(92,20,16,0)):(conifer if k else tree)(g,x+a,y+3,h,w,int(a+200),6+R.uniform(0,3),MID,fog=.07)
    bark(g,[(x-58,y+4,4.4),(x-52,y-22,3.6),(x-62,y-44,3),(x-48,y-62,2.2)],14,41,fog=.06,scale=.6,line=.5);pads(g,[(x-66,y-46,17,6.5,0),(x-46,y-62,19,7,1),(x-34,y-46,12,5,2),(x-74,y-30,10,4.5,1.4)],42,18,('174a40','317446','8cb050'),(2.,.7),.06)
    shrine(g,x+20,y+2,16,on);skirt(g,x-12,x+54,y+3.4,17,55,.06,MID,'ff9ab8',.8);stone_lantern(g,x-22,y+4,.82,20,8,on,.05);stone_lantern(g,x+62,y+4,.82,20,9,on,.05)
    for i,(a,b,q) in enumerate(((x-128,y+52,20),(x+122,y+70,24),(x-104,y+112,14),(x+92,y+126,12),(x-46,y+104,10),(x+54,y+96,9))):isle(g,a,b,q,q*.62,4,.08,60+i,MID,vines=.4)
    rope_bridge(g,(x+94,y+1),(x+126,y-26),6,2,.10);isle(g,x+148,y-26,54,30,-6,.12,71,MID);conifer(g,x+142,y-24,30,15,72,0,MID,fog=.12);tree(g,x+158,y-24,24,20,73,0,MID,fog=.12)
def column(g):
    """거꾸로 솟는 물기둥"""
    r=g.box(FX-30,330,FX+30,WL+2);t=(r.Y-338)/(WL-338);hw=15.5+3.2*np.sin(r.Y*.035)+11*np.clip(t-.86,0,1)*7+9*np.clip(.05-t,0,1)*14;u=(r.X-FX-2.4*np.sin(r.Y*.022))/hw;sw=(u*1.6+r.Y*.030);st=fbm(sw*hw*.55,r.Y,2.3,46,5,3);k=fbm(r.X+sw*6,r.Y,3.2,20,6,3);A=mixc('4cc4ee','d8fbff',np.clip((st-.30)*2.3,0,1));A=np.where((k>.64)[...,None],C('ffffff'),A);A=np.where((np.abs(u)>.80)[...,None],mixc('8ce4fa','f4ffff',(k>.48)*1.),A);g.put(r.sub(np.abs(u)<1),A*.42,(u*.8,-.15,.75),2+np.sqrt(np.clip(1-u*u,0,1))*8,1,.05,emis=A*.62)
    R=np.random.default_rng(9);n=230;y=np.r_[R.uniform(WL-40,WL,n//2),R.uniform(340,WL-20,n-n//2)];sp=np.where(np.arange(n)<n//2,34,21);x=FX+R.normal(0,1,n)*sp*.55;dabs(g,np.c_[x,y,R.uniform(.7,2.1,n),R.uniform(.6,1.4,n),R.uniform(0,6,n),np.zeros(n),np.full(n,-.4),np.ones(n),np.tile(C('eafcff'),(n,1)),np.full(n,3.),np.ones(n),np.full(n,.03),np.zeros(n),np.full(n,.4),np.full(n,.3)])
    for i in range(26):   # 밑동의 물보라
        a=FX+R.normal(0,22);cr=R.uniform(3,8);crown(g,[(a,WL-1-R.uniform(0,7),cr,11.)],i,2,('a8e4f8','dcf8ff','ffffff'),(1.8,1.6),.8,.04,0.,.5)
def left(g,on):
    CL=dict(alb='98a4c0',dark='3c4a70',warm='c8bcb4')
    cliff(g,[(-10,-10),(182,-10),(196,30),(176,74),(160,110),(168,160),(142,206),(120,262),(112,330),(104,400),(96,470),(92,560),(98,WL+6),(-10,WL+6)],ZF-90,3,(34.,44.),moss=.34,rough=4.,**CL)
    cliff(g,[(-10,190),(62,206),(84,260),(76,330),(86,400),(74,470),(82,540),(76,WL+6),(-10,WL+6)],ZF-52,9,(28.,36.),moss=.40,rough=4.,shade_=lambda X,Y:np.clip(1-.35*np.exp(-((Y-205)/26.)**2),0,1),**CL)
    stairs(g,118,DECK-6,14,-6.4,-13.4,66,ZF-46,30,'a2a8b8')
    cliff(g,[(-10,372),(34,392),(52,452),(44,520),(62,572),(54,WL+6),(-10,WL+6)],ZF-24,15,(24.,30.),moss=.46,rough=3.5,**CL)
    for p,z,s_,rr in (([(60,8),(110,16),(160,26),(198,44)],-84,1,(5,10)),([(96,118),(130,112),(168,122)],-84,2,(4,8)),([(66,214),(110,206),(146,216)],-84,3,(5,9)),([(-6,196),(30,196),(64,208),(84,230)],-46,4,(5,10)),([(82,330),(104,326),(116,340)],-84,5,(4,7)),([(-6,380),(20,376),(44,394),(54,420)],-18,6,(6,10)),([(40,560),(58,572),(66,592)],-18,7,(5,8)),([(-6,500),(20,494),(44,506)],-18,8,(5,9))):drape(g,p,ZF+z,s_,rr,.62,long=1.3)
    R=np.random.default_rng(7)
    for x,y,n,z in ((150,30,22,-82),(170,40,30,-82),(186,46,18,-82),(118,118,16,-82),(144,120,24,-82),(120,214,20,-82),(136,216,12,-82),(74,232,18,-44),(48,212,14,-44),(100,342,14,-82)):vine(g,x,y,n,ZF+z,int(x+y))
    # 굽은 소나무
    bark(g,[(104,330,13),(134,318,11.5),(158,290,10),(186,276,8.6),(214,282,7.2),(244,268,5.6),(272,246,4),(292,244,2.4)],ZF-30,41,moss=.20,scale=1.1);bark(g,[(178,280,6),(190,254,4.6),(212,238,3.2),(228,236,2)],ZF-31,42,scale=.8);bark(g,[(150,300,5.4),(158,328,4),(178,344,2.8),(196,346,1.8)],ZF-29,43,scale=.8);bark(g,[(232,276,4),(250,292,2.8),(268,296,1.8)],ZF-28,44,scale=.7);bark(g,[(120,326,8),(108,352,5),(98,386,3)],ZF-31,45,scale=.8)
    pads(g,[(150,268,28,9,-4),(196,246,34,11,0),(232,230,34,11,1),(274,236,36,11,3),(306,248,22,8,4),(186,338,24,8,3),(212,348,16,6,4),(268,290,25,8,4),(292,300,14,5,5),(170,300,17,6,5),(240,254,20,7,5)],24,ZF-26)
    # 돌 발판
    FR=DECK+10;cliff(g,[(-10,FR+6),(206,FR+6),(202,FR+34),(176,FR+52),(150,WL+6),(-10,WL+6)],ZF-8,21,(25.,20.),moss=.30,rough=2.5,**CL);slab_top(g,(-10,FR),(226,0),(16,-24),ZF-2,33,'a8aebc','767e98',(21.,10.),.30)
    x=-10
    for i,w in enumerate((38,46,40,50,42)):cliff(g,[(x,FR),(x+w-1.4,FR),(x+w-1.4,FR+17),(x,FR+17)],ZF-1,60+i,(w*1.1,22.),moss=.12,rough=1.2,alb='a8b0c8',dark='4a5880',warm='d0c4bc');x+=w
    # 절벽에서 내민 나무 데크
    for i in range(10):x=212+i*11;plank(g,(x,FR+1),(14,-22),(10.5,0),(.02,-.93,.36),ZF,'c48a50',100+i,line=.8,wear=.12,dark=.22);plank(g,(x,FR+1),(0,9),(10.5,0),(0,-.12,1),ZF+1,'a86c3c',200+i,line=.9,wear=.35)
    x1=212+110;plank(g,(x1-.5,FR+1),(14,-22),(0,9),(.9,0,.42),ZF+.5,'a86c3c',240,line=.9);plank(g,(196,FR+10),(x1-190,0),(0,10),(0,-.05,1),ZF-1,'8c5836',7,line=1.)
    for a,b in (((236,FR+20),(184,FR+50)),((292,FR+20),(206,FR+58))):t=tube(g,[a+(4.4,),b+(4.4,)],1);r,L,Q,tx,ty,ra=t;g.put(r,C('8a5838')*(.8+.3*(grain(L,Q*4,70)<.55))[...,None],round_n(Q,tx,ty),ZF-3,1,line=1)
    log(g,312,DECK-74,312,FR+22,5.2,ZF+6,61,'a4683c',bands=(FR+4,));t=tube(g,[(310,DECK-64,2.6),(336,DECK-70,2.2)],1);g.put(t[0],C('8a5838')*(.8+.3*(grain(t[1],t[2]*3,71)<.55))[...,None],round_n(t[2],t[3],t[4]),ZF+5,1,line=.9);rope(g,[(331,DECK-68),(331,DECK-60)],.6,ZF+7,'4a3a44');lantern(g,331,DECK-60,16,ZF+8,on=on)
    log(g,232,DECK-24,232,FR+4,3.4,ZF+7,62,'a4683c');rope(g,[(232,DECK-18),(309,DECK-22)],.85,ZF+8,sag=7);rope(g,[(232,DECK-8),(309,DECK-11)],.85,ZF+8,sag=6)
    drape(g,[(150,FR+14),(172,FR+17),(204,FR+12)],ZF+2,71,(4,7),.8,long=1.6);drape(g,[(10,FR+16),(34,FR+18)],ZF+2,72,(4,8),.8,long=1.6);drape(g,[(96,FR+17),(112,FR+17)],ZF+2,73,(3,5),.8)
    stone_lantern(g,74,DECK-8,1.75,ZF-12,5,on);n=170;xs=R.uniform(-4,108,n);grass(g,xs,DECK-13+R.uniform(-2,5,n)+np.abs(xs-50)*.02,np.full(n,ZF-4.),8,(4,12),('2f6a2a','9cc03c'),1.6,bend=1.1);xs=R.uniform(176,226,60);grass(g,xs,DECK-10+R.uniform(-1,3,60),np.full(60,ZF-1.5),9,(3,8),('2f6a2a','9cc03c'),1.5)
    for x,y in ((22,DECK-20),(33,DECK-16),(12,DECK-15),(200,DECK-15),(210,DECK-12),(218,DECK-16),(14,204),(26,200),(130,118),(142,114),(8,390),(18,384),(112,214),(-2,508),(8,504)):daisy(g,x,y-2,ZF+3,1.25,int(x+y))
def under(s):
    g=s.u;CL=dict(alb='7a90b4',dark='34507c',warm=None,mossc=('2f6a48','6fa04c'))
    f=lambda r:np.clip(.22+(r.Y-WL)/620.,0,1)
    for p,sd,z in (([(-10,WL),(96,WL),(84,740),(94,800),(60,870),(66,960),(34,1060),(46,1160),(20,1250),(-10,1330)],5,-10),([(606,760),(578,790),(588,880),(566,960),(580,1060),(556,1150),(570,1240),(606,1300)],6,-12)):
        r=g.poly(p);wobble(r,sd,5.);A,n,k,h,th=stone_tex(r.X,r.Y,sd+20,(32.,40.),moss=.34,**CL);g.put(r,A,n,z+h,1-.8*k,f(r),line=.8,thin=th)
    # 물에 잠긴 석탑(멀리)
    for i,(w,y) in enumerate(((78,1256),(64,1222),(52,1190),(41,1160),(31,1132))):
        fo=.80+.02*i;x=462;stones(g,(x-w*.34,y-24),(w*.68,0),(0,24),(.1,0,1),0,'9aa8c0',i,9.,6.,fo);g.put(g.poly([(x-w*.62,y-22),(x+w*.62,y-22),(x+w*.44,y-31),(x-w*.44,y-31)]),'9aa8c0',(0,-.6,.8),3,1,fo);g.put(g.box(x-w*.62,y-23,x+w*.62,y-19),'7a88a4',(0,.2,1),3,1,fo)
    t=tube(g,[(462,1104,3.),(462,1074,1.)],1);g.put(t[0],'9aa8c0',round_n(t[2],t[3],t[4]),1,1,.88)
    R=np.random.default_rng(15)
    for i,(x,y,rx,ry) in enumerate(((60,1290,56,40),(128,1312,34,24),(18,1240,34,34),(560,1284,50,42),(500,1310,34,24),(420,1330,40,20),(210,1330,40,20),(320,1340,60,22))):rock(g,x,y,rx,ry,130+i,8+i*.3,'7a90b4','34507c',None,fog=.52,moss=.34)
    for x0,x1,y,n,h in ((36,120,1300,46,(24,74)),(486,560,1290,50,(26,90)),(250,300,1326,16,(14,36))):xs=R.uniform(x0,x1,n);grass(g,xs,np.full(n,float(y))+R.uniform(-3,6,n),np.full(n,14.),R.integers(999),h,('1f6a4c','7ab84a'),2.6,.46,.4,.6)
GX,GY=203,424   # 왼쪽 돌기둥에 숨은 거인 얼굴(두 눈 사이)
def giant(g,op=0.,look=0.,k=.62):
    """돌결에 새겨진 얼굴. 평소에는 눈을 감고 있어 바위처럼 보인다. op=눈 뜬 정도, look=보는 쪽, k=얼굴이 드러난 정도"""
    r=g.box(GX-50,GY-40,GX+50,GY+76);b=(slice(r.y0,r.y1),slice(r.x0,r.x1));m=(g.Z[b]>-514)&(g.Z[b]<-476);x,y=r.X-GX,r.Y-GY;ax=np.abs(x);wx=x+(fbm(r.X,r.Y,8,9,401,3)-.5)*3.4;wy=y+(fbm(r.X,r.Y,9,7,402,3)-.5)*3.0;aw=np.abs(wx)
    bl=lambda a,c,rx,ry:np.exp(-(((aw-a)/rx)**2+((wy-c)/ry)**2));br=wy+13.5-aw*.10+4.5*np.exp(-(aw/7)**2);nw=4.6+np.clip(wy+14,0,40)*.12
    h=10*np.exp(-(br/4.6)**2)*sm(33,25,aw)-8*bl(16.5,1.5,11,8)+10*np.exp(-(aw/nw)**2)*sm(-14,-4,wy)*sm(31,25,wy)+5*bl(8,23,4.2,4.4)+6*bl(23,20,9,9)+5*np.exp(-((wy-35-aw*.05)/3.6)**2)*sm(19,11,aw)+6*np.exp(-((wy-46.5)/3.6)**2)*sm(16,9,aw)-9*np.exp(-((wy-40.6+aw*aw*.010)/1.7)**2)*sm(23,18,aw)+6*np.exp(-((aw/16)**2+((wy-61)/8)**2))
    h=h*k;gy,gx=np.gradient(cv2.GaussianBlur(h.astype(np.float32),(0,0),1.0));sa,sn,sk,_,_=stone_tex(r.X,r.Y,406,(10.,15.),.8,None,'a8b0bc','5e6e94',0.,stain=.5);N=g.N[b];A=g.A[b];bare=np.clip(bl(16.5,1.5,13,9)*1.6+np.exp(-(aw/9)**2)*sm(-12,0,wy)*sm(34,28,wy)*1.3+np.exp(-((wy-40)/7)**2)*sm(24,16,aw)*1.3,0,1)[...,None]*m[...,None]*min(1,k*1.2);A[:]=A*(1-bare*.85)+sa*bare*.85;bk=bare[...,0]
    nx,ny,nz=nrm(N[...,0]*(1-bk*.7)+sn[0]*bk*.62-gx*S*.62,N[...,1]*(1-bk*.7)+sn[1]*bk*.62-gy*S*.62,np.full(x.shape,.80,np.float32));N[m]=np.stack([nx,ny,nz],-1)[m];cr=np.exp(-((wy-40.6+aw*aw*.010)/1.5)**2)*sm(23,18,aw);sl=np.exp(-((wy-3.4+((aw-16.5)/9.5)**2*3.)/1.1)**2)*(np.abs(aw-16.5)<10.5);g.O[b][m]=(g.O[b]*(1-.60*sk*bk)*(1-.80*np.clip(cr*min(1,k*1.3)+sl*(op<.1),0,1))*(1-.38*bl(16.5,-1,12,7))*(1-.30*bl(0,31,10,3)))[m];g.Z[b][m]=(-500+h*1.5)[m]
    for sd in (-1,1):   # 눈: 돌 눈꺼풀, 흰자, 눈동자
        if op<.1:break
        u,v=(r.X-GX-sd*16.5)/10.5,(r.Y-GY-1.2)/7.4;lim=op*np.clip(1-np.abs(u)**2.2,0,1);up=-lim*.92;lo=lim*.78;eye=(v>up)&(v<lo)&(np.abs(u)<1);lid=(v>up-.24)&(v<lo+.20)&(np.abs(u)<1.12)&~eye;g.put(r.sub(lid),mixc('8a94a8','56668c',fbm(r.X,r.Y,3,3,404,2)),(u*.4,np.sign(v)*.75-.1,.55),-479,1,.30,line=.9)
        px=u-look*.30;d=np.hypot(px*1.02,(v+.04)*.74)/.46;an=np.arctan2(v,px);W_=mixc('fff0b0','e8a83c',np.clip(np.abs(u)*.9+np.abs(v)*.35,0,1));I=mixc('2c6a34','b8f070',np.clip((1-d)*1.2+(fbm(an*8,d*2,1,1,405,2)-.5)*1.3+.1,0,1));I=np.where((d>.84)[...,None],C('143a24'),I);A_=np.where((d<1)[...,None],I,W_);A_=np.where((d<.40)[...,None],C('0a1610'),A_);A_=np.where((np.hypot(px+.17,v+.30)<.15)[...,None],C('ffffff'),A_);sh=np.clip((v-up)/.42,0,1);A_=A_*(.50+.50*sh)[...,None];g.put(r.sub(eye),A_*.35,(u*.4,v*.4,.85),-478,1,.05,emis=A_*.70)
    if op<.1:drape(g,[(GX-28,GY-17),(GX-20,GY-20),(GX-9,GY-15)],-478,411,(2.6,4.6),.45,MID,(1.9,1.3),.34,.4,.9);drape(g,[(GX+9,GY-15),(GX+20,GY-20),(GX+29,GY-17)],-478,412,(2.6,4.6),.45,MID,(1.9,1.3),.34,.4,.9);drape(g,[(GX-20,GY+53),(GX-9,GY+57),(GX+4,GY+58),(GX+17,GY+54)],-478,413,(3.,5.4),.9,MID,(2.,1.3),.34,.4,1.5)
def build(s,on=None):g=s.g;back(g);giant(g);column(g);islands(g,on);left(g,on);under(s)
def make():
    o=[]
    for on in (None,'ffc860'):s=Scene(WL,WL,W,H);build(s,on);o.append((s,))
    PAGES[:]=o;return o
PAGES=[]
def sprites(out,lands):
    """잠을 깬 거인: 시간대마다 한 장, 감은 눈·반쯤 뜬 눈·뜬 눈·왼쪽·오른쪽. 배경과 달라지는 자리만 담아 이음매가 없다"""
    from common import png
    x0,y0,x1,y1=[int(q*S/DOT) for q in (GX-51,GY-42,GX+51,GY+78)];cut=(slice(y0,y1),slice(x0,x1))
    for i,t in enumerate(TIMES):
        s,=PAGES[i>=2];g=s.g;keep=[a.copy() for a in (g.A,g.N,g.Z,g.O,g.F,g.E,g.Q,g.T)];shot=lambda:shrink(*above(s,t)[1:]);base=shot()[0][cut];pal=np.unique(lands[i][lands[i][...,3]>0][:,:3],axis=0)/255.;o=[]
        for op,look in ((0,0),(.5,0),(1,0),(1,-1),(1,1)):
            giant(g,op,look,1.);c,m=shot();c=c[cut];m=m[cut]&(np.abs(c-base).max(-1)>.02)
            for a,b in zip((g.A,g.N,g.Z,g.O,g.F,g.E,g.Q,g.T),keep):a[...]=b
            q=quant(np.where(m[...,None],c,pal[0]),pal=np.r_[lab(pal[None])[0],palette(c[m][None],40)].astype(np.float32));o.append(np.dstack([(q*255+.5).astype(np.uint8),m.astype(np.uint8)*255]))
        png(np.concatenate(o,1),'%s/fx_giant_%d.png'%(out,i))
def mist(cols):
    """골짜기 바닥에 깔린 물안개"""
    def f(s,top,m):
        g=s.g;k=sm(WL-130,WL-6,g.Y+(fbm(g.X,g.Y,70,16,8,3)-.5)*70)*(g.Z<500)*.62+.45*np.exp(-((g.X-FX)/52)**2-((WL-g.Y)/34)**2)*(g.Z<500);k=np.floor(np.clip(k,0,1)*9+(fbm(g.X,g.Y,5,3,9,2)-.5)*1.2)/9;k=np.clip(k,0,.92)[...,None]
        return top*(1-k)+C(cols)*k
    return f
D_=dict
LAMPS=lambda k:[(331,DECK-46,ZF+20,C('ffa848')*3.2*k,170),(331,DECK-46,ZF+16,C('ffb860')*.8*k,36),(74,DECK-34,ZF+6,C('ffa040')*1.6*k,84),(FX,WL-20,30,C('60d0ff')*.9*k,120)]
TIMES=[
 D_(env=Env((-.62,-.46,.60),(.98,.66,.54),(.54,.52,.88),(.46,.42,.50),'a898d4',steps=(.10,.36,.64,.88)),fog2='ffd0c4',sky=[(0,'3e52b4'),(180,'7a78cc'),(360,'d49ccc'),(500,'ffc4ae'),(674,'ffe4c4')],deep=[(WL,'8a9ccc'),(780,'5c82bc'),(960,'3c629c'),(1200,'264676'),(1532,'1c3460')],uenv=Env((-.25,-.9,.35),(.66,.72,.86),(.34,.42,.72),(.22,.28,.44),'3c629c'),line='fff0ea',post=mist('ffe0d4'),refl=.66),
 D_(env=Env((.55,-.72,.50),(1.02,.92,.70),(.48,.72,1.18),(.48,.58,.52),'3a9cf4'),fog2='9ce4ff',sky=[(0,'0a66ec'),(260,'1e92fa'),(480,'62ccff'),(674,'b8f0ff')],deep=[(WL,'18b4d4'),(760,'0696cc'),(940,'0474b4'),(1180,'045490'),(1532,'043c70')],uenv=Env((.25,-.9,.35),(.80,.98,1.0),(.30,.56,.86),(.22,.38,.5),'0474b4'),line='d0fcff',post=mist('d8f8ff')),
 D_(env=Env((.82,-.34,.46),(1.30,.68,.32),(.46,.38,.76),(.48,.30,.34),'b8609c',steps=(.08,.32,.60,.85)),fog2='ffb070',sky=[(0,'2e2f86'),(160,'74409a'),(320,'d2568a'),(470,'ff9058'),(674,'ffdc88')],haze=('ffe890',.55,560,90),deep=[(WL,'b0607c'),(770,'7c4a88'),(950,'50387c'),(1190,'34285e'),(1532,'241c48')],uenv=Env((.35,-.85,.35),(1.0,.66,.58),(.42,.36,.70),(.30,.22,.40),'50387c'),line='ffe0b0',post=mist('ffc890'),lights=LAMPS(.55)),
 D_(env=Env((.42,-.76,.50),(.34,.48,.80),(.13,.22,.46),(.10,.15,.24),'143a80',rim='b0d8ff',rim_a=.30),fog2='3c80c0',sky=[(0,'050c2e'),(240,'0a1e58'),(460,'174488'),(674,'3a7cc0')],deep=[(WL,'14588c'),(770,'0e4274'),(950,'0a2e58'),(1190,'071e40'),(1532,'051632')],uenv=Env((.25,-.9,.35),(.26,.42,.66),(.12,.24,.44),(.08,.14,.24),'0a2e58'),line='a8dcf8',post=mist('4c94cc'),lights=LAMPS(1.)),
]
render=lambda s,t:render_mirror(s,t)
