# 1컷 수첩 화면: 복도 바닥, 펼친 수첩, 왼손, 조끼를 입은 몸. 헤드램프 빛은 게임(lamp.gdshader)이 비춘다
from limbs import *
R0=np.random.default_rng
R0=np.random.default_rng
def floor_(g):
    """멀어지는 복도 바닥: 복도 그림과 같은 카펫, 걸레받이, 벽지"""
    r=g.box(0,-20,360,640);X,Y=r.X,r.Y;hz=-300.;d=(640-hz)/(Y-hz);wx=(X-180)*d;wy=d*640       # 바닥 좌표
    n=fbm(wx,wy,90,120,3,4);sp=h01(np.floor(X)*1.731+np.floor(Y)*37.17,1);s1=fbm(wx,wy,70,95,9,4)+.05*(sp-.5);s2=fbm(wx,wy,24,32,5,3)+.05*(sp-.5)
    A=mixc('ab915a','8f7544',sm(.3,.72,n))*(1+.13*(sp>.80)-.15*(sp<.17))[...,None]
    for m,k in ((s1>.57,.84),(s1>.65,.84),(s2>.68,.90),(s1<.34,1.07)):A=np.where(m[...,None],A*k,A)
    g.put(r,A,(0,-.25,1),-60,1)
    for s in (-1,1):   # 벽 아래쪽
        f=lambda x,y:(180+s*x,y);p=[f(210,-40),f(91,-40),f(108,30),f(200,150)];q=g.poly(p);t=(q.X-180)*s;u=np.clip((q.Y+10-(t-98)*1.14)/40,0,1)
        st=((t*.10+q.Y*.02)%1);A=mixc('c9b45a','b39a44',(st<.30)*1.);A=np.where((np.abs(st-.30)<.05)[...,None],C('8f7a34'),A);g.put(q,A,(-s*.8,.1,.6),-40,1)
        e=[f(210,150),f(100,20),f(89,-40),f(83,-40),f(94,30),f(205,172)];q=g.poly(e);g.put(q,mixc('6a4a30','4a3222',fbm(q.X,q.Y,6,6,8,2)),(-s*.6,-.3,.7),-38,1,line=1.)
def book(g):
    """펼친 수첩"""
    sp=180.;top=lambda x:220-10*np.exp(-((np.abs(x-sp)-34)/30)**2)*0+7*np.exp(-np.abs(x-sp)/7.)-3.*np.sin(np.clip(np.abs(x-sp)/126,0,1)*math.pi)
    bot=lambda x:top(x)+190
    def page(x0,x1,dy,z,c,seed):
        xs=np.linspace(x0,x1,40);p=[(x,top(x)+dy) for x in xs]+[(x,bot(x)+dy) for x in xs[::-1]];r=g.poly(p);k=(r.X-sp)/126;s=np.sign(k)
        g.put(r,mixc(c,'c6b897',sm(.45,.75,fbm(r.X,r.Y,30,30,seed,3))*.7),(-s*.75*np.exp(-np.abs(r.X-sp)/9.)+s*.18*np.clip(np.abs(k)-.55,0,1),-.05,1),z,1-.45*np.exp(-np.abs(r.X-sp)/5.),line=1.);return r
    b=g.poly([(43,214),(317,214),(321,418),(39,418)]);g.put(b,mixc('5a3a2c','42281f',fbm(b.X,b.Y,7,7,4,3)),(0,-.1,1),-8,1,line=1.)                              # 갈색 가죽 표지
    for i in range(4):page(50-i*1.6+3,179,6-i*1.5,-6+i,'cfc2a2',20+i);page(181,310+i*1.6-3,6-i*1.5,-6+i,'cfc2a2',30+i)                                                    # 책장 두께
    L=page(54,179.5,0,0,'ddd2b6',50);Rr=page(180.5,306,0,0,'e0d6bc',60)
    for r,x0,x1 in ((L,54,180),(Rr,180,306)):
        y=r.Y-top(r.X);g.tint(r.sub((((y-31)%12.)<1.)&(y>18)&(y<184)&(np.abs(r.X-sp)>7)),'7f97ae',.75);mx=(x0+16 if x0<100 else x0+22);g.tint(r.sub((np.abs(r.X-mx)<.5)&(y>6)&(y<186)),'c8705f',.7)
    # 왼쪽 장: 지난 조사 기록(글씨 흉내), 복도 약도, 문 그림
    ink='2c3448';cv=lambda x:top(x)-top(112)
    for i,(x,q,c,sz) in enumerate(((74,'조사 기록',ink,12),(74,'지하 복도',ink,10),(74,'· 형광등 정상',ink,10),(74,'· 벽지 얼룩 두 곳',ink,10),(74,'· 웅웅 소리 계속',ink,10),(74,'· 문은 전부 잠김',ink,10))):text(g,q,x,(top(112)+6 if i==0 else top(112)+9+12*i),c,.92,sz,cv)
    stroke(g,[(74,top(74)+19.5),(124,top(124)+19.5)],1.1,'b8503f',0,.85)
    text(g,'약도',74,top(112)+84,ink,.92,10,cv);text(g,'같은 곳',91,top(112)+108,'b8503f',.95,10,cv);text(g,'세 번째',91,top(112)+120,'b8503f',.95,10,cv);text(g,'다시 확인할 것',91,top(112)+141,ink,.92,10,cv)
    ox,oy=127,302     # 약도: 방과 복도
    for a in ([(0,0),(46,0)],[(46,0),(46,34)],[(46,34),(0,34)],[(0,34),(0,0)],[(16,0),(16,14)],[(16,20),(16,34)],[(16,20),(32,20)],[(32,20),(32,34)],[(30,0),(30,12)]):stroke(g,[(ox+x,oy+y) for x,y in a],1.1,ink,0,.9)
    stroke(g,[(ox+38,oy+27),(ox+38,oy+7),(ox+23,oy+7),(ox+23,oy+14),(ox+7,oy+14)],1.0,'c8503c',0,.9);rr=g.box(ox+4,oy+11,ox+11,oy+18);g.tint(rr.sub(np.hypot(rr.X-ox-7,rr.Y-oy-14)<2.),'c8503c',.95)
    t=g.poly([(62,205),(80,203),(80,216),(62,218)]);g.put(t,'e8b84a',(0,0,1),.8,1,line=.8)                                                                                  # 책갈피
VEST3=('d2932f','f0b94e','a06a22','3a2210')
def thighs():
    """책 뒤로 이어지는 두 다리"""
    k=Cel(360,656);
    for m in (0,1):
        f=(lambda x,y:(x,y+16)) if m==0 else (lambda x,y:(364-x,y+16));t=k.new(PANT3,(.24,.97));q=[f(*p) for p in ((116,396),(108,430),(98,470),(86,512),(78,560),(80,600),(130,616),(172,600),(174,560),(170,512),(166,470),(162,430),(158,396),(138,388))];k.shape(t,q,0,puff=34.,round_=.8)
        for p_,w in (((((104,444),(122,456),(146,452))),7),((((168,478),(148,490),(124,486))),-8),((((90,500),(112,516),(140,512))),8),((((172,532),(150,544),(122,540))),-9)):k.fold(t,[f(*p) for p in p_],w if m==0 else -w)
    return k.done(cast=14)
def upper():
    """책장을 누른 왼손과 화면 아래로 보이는 조끼"""
    k=Cel(360,656);f=lambda x,y:(x,y+16);o='8a4636'
    v=k.new(VEST3,(.22,.93))
    for m in (0,1):
        g=(lambda x,y:f(x,y)) if m==0 else (lambda x,y:f(361-x,y));k.shape(v,[g(*p) for p in ((177,540),(158,528),(128,521),(96,524),(70,534),(52,552),(42,584),(36,640),(34,680),(178,680))],20,puff=40.,round_=.7,smooth=False,deep=.05)
        for i,y in enumerate((556,592,628)):k.fold(v,[g(*p) for p in ((50-i*5,y+2),(84,y+9),(130,y+6),(176,y+1))],6 if m==0 else -6,line=1.)
        k.fold(v,[g(*p) for p in ((66,540),(60,580),(56,644))],-6 if m==0 else 6)
        pk=k.new(VEST3,(.10,.95));k.shape(pk,[g(*p) for p in ((76,574),(146,568),(149,626),(147,631),(82,636),(77,632))],26,puff=8.,round_=.5,smooth=False);fl=k.new(('dea23c','f8c960','ae7628','3a2210'),(.10,.90));k.shape(fl,[g(*p) for p in ((73,568),(148,561),(150,580),(113,592),(75,586))],30,puff=6.,round_=.6,smooth=False);bt=k.new(('6a4430','9a6a48','4a2c20','24140e'));k.limb(bt,[(*g(112,582),3.2),(*g(112.6,582),3.2)],34)
        for x in np.arange(80,146,4.):y=578+(x-76)*-.09;k.line([g(x,y+48),g(x+1.6,y+47.8)],'a06a22')
    z=k.new(('8a5a26','a87434','6a4018','3a2210'),(.1,.98));k.shape(z,[f(176,530),f(185,530),f(185,690),f(176,690)],24,puff=4.,round_=.3,smooth=False)
    def teeth(im,I,nl):h,w=I.shape;Y,X=np.mgrid[0:h,0:w];m=(I==z)&(np.abs(X-180)<2);im[m&(Y%4<2)]=hx('d6dae4');im[m&(Y%4>=2)]=hx('6c7080');return im
    k.tint(teeth)
    # 왼팔
    sl=k.new(SLEEVE3,(.26,.97));k.shape(sl,[f(*p) for p in ((-8,440),(10,424),(44,436),(48,446),(44,466),(46,486),(36,516),(34,540),(26,580),(18,660),(-60,660),(-60,470))],36,puff=30.,round_=.8)
    for p_,w in ((((46,462),(24,470),(-2,462)),-7),(((44,494),(20,504),(-6,494)),-8),(((34,536),(12,546),(-10,534)),-8)):k.fold(sl,[f(*p) for p in p_],w)
    cuff(k,f(27,426),(-.34,.94),26,18,40)
    sk=k.new(SKIN3,(.34,.95))
    k.limb(sk,[(*f(22,372),12,-4),(*f(28,350),11,-6),(*f(37,336),9,-9)],30)
    k.shape(sk,[f(*p) for p in ((6,424),(4,398),(12,374),(26,358),(40,346),(50,330),(59,317),(68,312),(76,316),(78,326),(74,340),(67,354),(61,372),(57,394),(52,416),(30,428))],38,puff=16.,round_=.9)
    k.line([f(*p) for p in ((44,345),(36,352),(26,360))],o);k.line([f(*p) for p in ((58,346),(63,349),(67,349))],o)
    x,y=f(69.5,322.5);a_=-1.12
    def nail(im,I,nl):h,w=I.shape;Y,X=np.mgrid[0:h,0:w];ca,sa=math.cos(a_),math.sin(a_);u=((X+.5-x)*ca+(Y+.5-y)*sa)/6.6;v_=(-(X+.5-x)*sa+(Y+.5-y)*ca)/5.;q=np.abs(u)**2.5+np.abs(v_)**2.5;im[(q<1.28)&(I==sk)]=hx('d9907a');im[(q<.80)&(I==sk)]=hx('ffd2c6');return im
    k.tint(nail);return k.done(cast=14)
def note():
    e=Env((-.30,-.70,.62),(1.0,.97,.92),(.60,.62,.72),(.44,.38,.34),'000000',steps=(.12,.34,.58,.86),tones=(0.,.40,.72,.94,1.08),rim_a=.12)
    g=GO(360,656,0,-16);floor_(g);A=out(shade(g,e,shadow_len=30,jitter=.03),None,90,Z=g.Z);b=GO(360,656,0,-16);book(b);B_=out(shade(b,e,shadow_len=30,jitter=.03),b.Z>-9e5,90,Z=b.Z);im=Image.fromarray(A);im.alpha_composite(Image.fromarray(thighs()))
    a=np.pad(B_[...,3]>0,((40,0),(20,0)))[:656,:360];b2=np.tile(B4,(170,100))[:656,:360]+.5;sh=np.zeros((656,360,4),np.uint8);s_=cv2.blur(np.roll(a,(-12,-8),(0,1)).astype(np.float32),(9,9));sh[...,3]=np.where(s_>b2*.96+.02,120,0);sh[...,:3]=(14,8,16);im.alpha_composite(Image.fromarray(sh));im.alpha_composite(Image.fromarray(B_));im.alpha_composite(Image.fromarray(upper()));return np.asarray(im),b
if __name__=='__main__':
    im,g=note();write(im,'cut1/img/notebook_bg.png');h=Image.open(OUT/'cut1/img/hand.png');c=Image.fromarray(im).copy();c.alpha_composite(h,(200,316),(0,0,160,340));show([im,c],'/tmp/z/note.png',2)
