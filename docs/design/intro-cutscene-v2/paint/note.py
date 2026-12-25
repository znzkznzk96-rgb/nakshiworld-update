# 1컷 수첩 화면: 복도 바닥, 펼친 수첩, 왼손, 조끼를 입은 몸. 헤드램프 빛은 게임(lamp.gdshader)이 비춘다
from kept import *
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
    ink='0e1220';cv=lambda x:top(x)-top(112)
    for i,(x,q,c,sz) in enumerate(((74,'조사 기록',ink,12),(74,'지하 복도',ink,10),(74,'· 형광등 정상',ink,10),(74,'· 벽지 얼룩 두 곳',ink,10),(74,'· 웅웅 소리 계속',ink,10),(74,'· 문은 전부 잠김',ink,10))):text(g,q,x,(top(112)+6 if i==0 else top(112)+9+12*i),c,1.,sz,cv)
    stroke(g,[(74,top(74)+19.5),(124,top(124)+19.5)],1.2,'d62a1c',0,1.)
    text(g,'약도',74,top(112)+84,ink,1.,10,cv);text(g,'같은 곳',91,top(112)+108,'d62a1c',1.,10,cv);text(g,'세 번째',91,top(112)+120,'d62a1c',1.,10,cv);text(g,'다시 확인할 것',91,top(112)+141,ink,1.,10,cv)
    ox,oy=127,302     # 약도: 방과 복도
    for a in ([(0,0),(46,0)],[(46,0),(46,34)],[(46,34),(0,34)],[(0,34),(0,0)],[(16,0),(16,14)],[(16,20),(16,34)],[(16,20),(32,20)],[(32,20),(32,34)],[(30,0),(30,12)]):stroke(g,[(ox+x,oy+y) for x,y in a],1.1,ink,0,.9)
    stroke(g,[(ox+38,oy+27),(ox+38,oy+7),(ox+23,oy+7),(ox+23,oy+14),(ox+7,oy+14)],1.0,'c8503c',0,.9);rr=g.box(ox+4,oy+11,ox+11,oy+18);g.tint(rr.sub(np.hypot(rr.X-ox-7,rr.Y-oy-14)<2.),'c8503c',.95)
    t=g.poly([(62,205),(80,203),(80,216),(62,218)]);g.put(t,'e8b84a',(0,0,1),.8,1,line=.8)                                                                                  # 책갈피
def low(a):
    """640칸 그림을 656칸 바탕의 아래쪽에 맞춘다"""
    o=np.zeros((656,360,4),np.uint8);o[16:]=a;return o
def note():
    e=Env((-.30,-.70,.62),(1.0,.97,.92),(.60,.62,.72),(.44,.38,.34),'000000',steps=(.12,.34,.58,.86),tones=(0.,.40,.72,.94,1.08),rim_a=.12)
    g=GO(360,656,0,-16);floor_(g);A=out(shade(g,e,shadow_len=30,jitter=.03),None,90,Z=g.Z);b=GO(360,656,0,-16);book(b);B_=out(shade(b,e,shadow_len=30,jitter=.03),b.Z>-9e5,90,Z=b.Z);im=Image.fromarray(A);im.alpha_composite(Image.fromarray(low(body())))
    a=np.pad(B_[...,3]>0,((40,0),(20,0)))[:656,:360];b2=np.tile(B4,(170,100))[:656,:360]+.5;sh=np.zeros((656,360,4),np.uint8);s_=cv2.blur(np.roll(a,(-12,-8),(0,1)).astype(np.float32),(9,9));sh[...,3]=np.where(s_>b2*.96+.02,120,0);sh[...,:3]=(14,8,16);im.alpha_composite(Image.fromarray(sh));im.alpha_composite(Image.fromarray(B_));H=low(left_hand());H=np.concatenate([np.repeat(H[:,:1],3,1),H[:,:-3]],1);       # 책 가장자리에 손가락이 닿게 세 칸 오른쪽으로
    ha=H[...,3]>0;sh[...,3]=np.where(np.roll(ha,(4,4),(0,1))&~ha&(B_[...,3]>0),70,0);im.alpha_composite(Image.fromarray(sh));im.alpha_composite(Image.fromarray(H));return np.asarray(im),b
def ink_():
    """지금 쓰는 글씨: 손글씨 모양은 그대로, 두 번 그은 굵기로 까맣게"""
    m=rd(SRC/'cut1/proj/img/ink0.png')[...,3]>0;b=np.zeros((m.shape[0],m.shape[1]+2),bool);b[:,:-2]|=m;b[:,1:-1]|=m;return rgba(np.full(b.shape+(3,),(10,12,24)),b)
if __name__=='__main__':
    write(ink_(),'cut1/img/ink0.png');write(pen_hand(),'cut1/img/hand.png');im,g=note();write(im,'cut1/img/notebook_bg.png');h=Image.open(OUT/'cut1/img/hand.png');c=Image.fromarray(im).copy();c.alpha_composite(h,(200,316),(0,0,160,340));show([im,c],'/tmp/z/note.png',2)
