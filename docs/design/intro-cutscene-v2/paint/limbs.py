# 시계 찬 팔, 펜 쥔 손. python3 limbs.py
from cel import *
def watch(k,c,z):
    """손목시계(바늘과 글자는 게임이 그린다)"""
    cx,cy=c;a=k.new(('2f9698','55c0bc','1f6a72','0f2e36'));k.limb(a,[(cx+25,cy-7,3.4),(cx+28.5,cy-8,3.)],z);b=k.new(('2f9698','55c0bc','1f6a72','0f2e36'));ang=np.linspace(0,2*math.pi,24,endpoint=False);k.shape(b,[(cx+math.cos(t)*25,cy+math.sin(t)*25) for t in ang],z+4,puff=7.,round_=.9)
    f=k.new(('4fbdb8','7ddad2','369a9c','1b5a62'),(-9,99));k.shape(f,[(cx+math.cos(t)*20.4,cy+math.sin(t)*20.4) for t in ang],z+9,puff=3.,round_=0.)
    def tick(im,I,nl):
        h,w=I.shape;Y,X=np.mgrid[0:h,0:w];x,y=X+.5-cx,Y+.5-cy;d=np.hypot(x,y);t=np.arctan2(y,x);m=(I==f);q=np.abs(((t/(math.pi/6)+.5)%1)-.5)*(math.pi/6)*d;im[m&(d>15.5)&(d<18.6)&(q<.62)]=hx('14424a');q=np.abs(((t/(math.pi/2)+.5)%1)-.5)*(math.pi/2)*d;im[m&(d>13.6)&(d<18.6)&(q<1.1)]=hx('14424a');s=(x+y)*.707;im[m&(np.abs(s+7)<2.2)&(d<18)&~((d>15.5)&(q<1.1))]=hx('9cebe2');im[m&(np.abs(s+1.8)<.8)&(d<18)&~((d>15.5)&(q<1.1))]=hx('86dfd6');return im
    k.tint(tick)
def cuff(k,c,d,w,l,z):
    """골지 소맷부리"""
    d=np.array(d,float);d/=np.hypot(*d);n=np.array([-d[1],d[0]]);c=np.array(c,float);P=lambda u,v:tuple(c+d*u+n*v);i=k.new(('3a2d33','4c3d42','271d25','130c12'));k.shape(i,[P(-l/2,-w),P(-l/2-2,0),P(-l/2,w),P(0,w*1.07),P(l/2,w*1.02),P(l/2+2,0),P(l/2,-w*1.02),P(0,-w*1.07)],z,puff=w*.8,round_=.8)
    for q in np.arange(-w*.86,w*.9,4.2):k.line([P(-l/2+1.5,q),P(l/2-1.5,q*1.02)],'271d25')
def fist():
    """시계를 보려고 가볍게 쥔 오른손. 시계 가운데 (191,162)"""
    k=Cel(360,320);c=np.array([191.,162.]);d=np.array([.966,.259]);n=np.array([-d[1],d[0]]);P=lambda u,v:tuple(c-d*u+n*v);R=lambda u0,v0,u1,v1,b,w,a:(*P(u0,v0),*P(u1,v1),b,w,a)
    sl=k.new(SLEEVE3,(.26,.97));k.shape(sl,[P(-46,-28),P(-58,-35),P(-74,-37),P(-84,-36),P(-104,-42),P(-124,-44),P(-160,-46),P(-210,-54),P(-260,0),P(-210,66),P(-160,60),P(-132,54),P(-116,55),P(-100,47),P(-82,45),P(-66,39),P(-54,37),P(-46,30),P(-42,0)],0,puff=30.,round_=.8)
    for p_,w in (((P(-60,-36),P(-66,-14),P(-60,8)),-6),((P(-68,40),P(-76,22),P(-74,2)),7),((P(-86,-37),P(-98,-16),P(-96,14)),-8),((P(-106,48),P(-116,26),P(-112,-2)),8),((P(-126,-44),P(-142,-18),P(-138,16)),-9),((P(-150,58),P(-160,34),P(-152,6)),8)):k.fold(sl,p_,w)
    cuff(k,P(-36,1),d,27,17,4)
    sk=k.new(SKIN3,(.36,.95))
    k.shape(sk,[P(-30,-20),P(-6,-19),P(16,-21),P(38,-28),P(62,-32),P(82,-29),P(92,-14),P(92,8),P(84,24),P(64,33),P(42,31),P(20,23),P(-4,20),P(-30,21)],2,puff=24.,round_=.75)
    # 말아 쥔 네 손가락
    F=((-22.5,78,100,8.6),(-8.5,80,111,9.6),(6.,80,114,10.),(20.5,76,109,9.8))
    for i,(v,u0,u1,r) in enumerate(F):k.limb(sk,[(*P(u0-14,v),r,-2),(*P(u0+8,v+.5),r,1),(*P(u1-r,v+3.5),r*.97,-3)],6+i*1.2,round_=.9)
    # 엄지
    k.shape(sk,[P(16,18),P(34,19),P(56,25),P(78,28),P(98,27),P(107,32),P(106,41),P(94,46),P(72,47),P(48,46),P(28,38),P(14,27)],13,puff=11.,round_=.95)
    o='8a4636'
    for (v0,_,a,r0),(v1,_,b,r1) in zip(F,F[1:]):q=(v0+r0+v1-r1)/2;e=min(a,b)-3;k.line([P(e,q+3.6),P(e-13,q+1.6),P(e-29,q+.4)],o)
    k.line([P(105,31.),P(92,27.),P(74,27.4),P(54,24.6),P(38,20.5)],o)
    x,y=P(98.5,35.5);a_=math.atan2(-d[1],-d[0])+.10
    def nail(im,I,nl):h,w=I.shape;Y,X=np.mgrid[0:h,0:w];ca,sa=math.cos(a_),math.sin(a_);u=((X+.5-x)*ca+(Y+.5-y)*sa)/6.6;v=(-(X+.5-x)*sa+(Y+.5-y)*ca)/4.8;q=np.abs(u)**2.5+np.abs(v)**2.5;im[(q<1.25)&(I==sk)]=hx('d9907a');im[(q<.80)&(I==sk)]=hx('ffd2c6');im[(q<.55)&(v<-.05)&(I==sk)]=hx('ffe9e0');return im
    k.tint(nail)
    # 시계 줄과 시계
    b=k.new(('2f9698','49b2b0','1f6a72','0f2e36'));k.shape(b,[P(13,-21.5),P(14,0),P(13,22),P(0,23.5),P(-13,22.5),P(-14,0),P(-13,-21.5),P(0,-23)],7,puff=15.,round_=1.);watch(k,(191.,162.),24);return k
def pen_hand():
    """펜 쥔 오른손. 펜 끝 (23,64). 펜 꼬리는 오른쪽으로 눕는다"""
    k=Cel(220,440);sl=k.new(SLEEVE3,(.26,.97))
    k.shape(sl,[(102,166),(112,158),(146,154),(159,160),(170,184),(176,200),(178,222),(190,250),(194,276),(204,310),(220,362),(238,470),(148,474),(136,380),(126,316),(116,290),(117,262),(108,232),(109,206),(101,184)],0,puff=30.,round_=.8)
    for p_,w in ((((102,186),(122,196),(146,192)),7),(((172,196),(156,212),(132,214)),-7),(((110,228),(132,242),(160,236)),8),(((190,254),(170,272),(142,272)),-8),(((118,288),(146,304),(178,294)),9),(((206,318),(182,340),(150,338)),-9),(((138,378),(166,392),(200,380)),9)):k.fold(sl,p_,w)
    cuff(k,(127,158),(.30,.95),26,17,4)
    sk=k.new(SKIN3,(.36,.95));o='8a4636'
    # 받치는 가운뎃손가락(그늘 속)
    dk=k.new(('d08a6e','dc9a7c','b06a54','5a2a24'));k.limb(dk,[(98,70,11),(76,68,10),(58,72,8.6)],-6)
    # 손등과 손바닥
    k.shape(sk,[(104,150),(99,134),(92,118),(86,102),(84,84),(90,66),(100,53),(112,47),(125,50),(134,60),(140,74),(143,94),(145,116),(150,146),(127,154)],2,puff=26.,round_=.75)
    # 펜: 손가락 끝에서 엄지와 검지 사이 골로
    a=math.radians(-3.);D=np.array([math.cos(a),math.sin(a)]);px=lambda t:tuple(np.array([23.,64.])+D*t)
    cut=lambda t0,t1:(lambda X,Y:np.abs((X-23)*D[0]+(Y-64)*D[1]-(t0+t1)/2)<(t1-t0)/2+.5)
    for t0,t1,r0,r1,c in ((0,5,.8,1.8,('f4efe4','ffffff','c0bcb8','3a3a48')),(5,16,2.2,4.2,('b8bac6','e4e6ee','83869a','2c2e40')),(15,19,4.8,4.8,('e8c468','fff0b0','b08a3c','4a3414')),(18,116,4.8,5.0,('35506e','5a7ca0','22344c','0e1826')),(115,119,5.4,5.4,('e8c468','fff0b0','b08a3c','4a3414')),(118,127,4.7,3.4,('2a3e58','48648a','1a283c','0e1826'))):k.limb(k.new(c,(.30,.88)),[(*px(t0),r0),(*px(t1),r1)],14,cut=cut(t0,t1))
    # 검지: 위에서 펜을 누른다. 엄지: 아래에서 받친다
    k.limb(sk,[(113,66,14.5,-8),(97,51,13.2,2),(79,43.5,11.4,10),(60,46.5,9.8,14),(46,57,7.8,15)],8,round_=.95)
    k.limb(sk,[(104,122,17,-10),(88,106,14.6,0),(70,92,11.8,9),(56,82,10.,14),(48,72,7.8,15)],8,round_=.95)
    k.line([(56,72),(66,78),(78,84),(88,86)],o,over=sk);k.line([(86,54),(93,58),(98,66)],o,over=sk)
    for x,y,a_,rx,ry in ((45.6,56,2.25,4.8,3.6),(49.6,74.6,math.pi*1.27,5.4,4.2)):
        def nail(im,I,nl,x=x,y=y,a_=a_,rx=rx,ry=ry):h,w=I.shape;Y,X=np.mgrid[0:h,0:w];ca,sa=math.cos(a_),math.sin(a_);u=((X+.5-x)*ca+(Y+.5-y)*sa)/rx;v=(-(X+.5-x)*sa+(Y+.5-y)*ca)/ry;q=np.abs(u)**2.5+np.abs(v)**2.5;im[(q<1.3)&(I==sk)]=hx('d9907a');im[(q<.78)&(I==sk)]=hx('ffd6ca');return im
        k.tint(nail)
    return k
class Foot:
    """위에서 내려다본 작업화 한 짝. A=발목, th=발끝 방향(도), m=안쪽(+1이면 v+가 안쪽)"""
    def __init__(s,A,th,m):t=math.radians(th);s.A=np.array(A,float);s.F=np.array([math.cos(t),math.sin(t)]);s.R=np.array([-math.sin(t),math.cos(t)])*m
    def __call__(s,u,v):return tuple(s.A+s.F*u+s.R*v)
    def uv(s,X,Y):x,y=X-s.A[0],Y-s.A[1];return x*s.F[0]+y*s.F[1],x*s.R[0]+y*s.R[1]
def boot(k,P,z):
    so=k.new(SOLE3,(.10,.95));ed=[(102,-1),(98,-11),(87,-18.5),(68,-20.5),(46,-17),(26,-15),(6,-17),(-12,-16),(-20,0),(-12,17),(6,18),(26,17),(46,20),(66,24),(84,23),(97,14)];k.shape(so,[P(u,v) for u,v in ed],z,puff=5.,round_=.6)
    bt=k.new(BOOT3,(.30,.95));k.shape(bt,[P(u-(3.4 if u>60 else 0),v*.86) for u,v in ed],z+3,puff=15.,round_=1.0)
    cap=k.new(('8f5432','bb7a4a','613522','24120f'),(.30,.93));k.shape(cap,[P(u,v) for u,v in ((98,-1),(94.5,-9.5),(84,-15.6),(70,-17),(64,-16),(68.5,-7),(70,1.5),(68,10),(62.5,18.6),(68,20.4),(82,19.4),(93.5,11.6))],z+4,puff=13.,round_=1.05)
    # 혀와 끈 구멍 줄
    tg=k.new(('5f3522','7a4a30','42241a','24120f'),(.2,.99));k.shape(tg,[P(u,v) for u,v in ((60,0),(56,-6),(34,-6.4),(8,-7),(-8,-7),(-8,8),(8,8),(34,8.4),(56,7.4))],z+12,puff=8.,round_=.5)
    # 발목을 감싼 목과 두툼한 테두리
    sh=k.new(BOOT3,(.32,.93));k.shape(sh,[P(u,v) for u,v in ((17,-7),(12,-17),(-2,-22),(-20,-25),(-38,-22),(-44,0),(-38,23),(-20,26),(-2,23),(12,18),(17,8.6),(18.5,.8))],z+13,puff=12.,round_=1.05)
    tg2=k.new(('5f3522','7a4a30','42241a','24120f'),(.2,.99));k.shape(tg2,[P(u,v) for u,v in ((20,-5.4),(8,-6.6),(-10,-7.6),(-24,-8.6),(-34,-8),(-36,.6),(-34,9.4),(-24,9.8),(-10,8.8),(8,7.8),(20,6.6))],z+16,puff=8.,round_=.5)
    # 끈
    lc=k.new(('e6d3a8','fff4d2','bb9c68','4a3018'),(.1,.9));U=[54,42,30,18,5,-9]
    for i,(a,b) in enumerate(zip(U,U[1:])):
        for s_ in (-1,1):k.limb(lc,[(*P(a,s_*7.6+.6),1.5),(*P(b,-s_*7.6+.6),1.5)],z+22+i*.5+(s_>0)*.3,round_=.5)
    k.limb(lc,[(*P(56,-7.4),1.5),(*P(56,8.4),1.5)],z+22,round_=.5)
    q=P(-10,.6)
    for s_ in (-1,1):
        k.limb(lc,[(*q,1.4),(*P(-5,s_*9+.6),1.5),(*P(-12,s_*15+.6),1.5),(*P(-17,s_*9+.6),1.4),(*P(-11,s_*1.5+.6),1.3)],z+28,round_=.5);k.limb(lc,[(*q,1.3),(*P(-19,s_*5+.6),1.3),(*P(-27,s_*8.5+.6),1.2)],z+27,round_=.5)
    k.limb(k.new(('f2e2bc','fff4d2','c8a870','4a3018'),(.1,.9)),[(*P(-9,.6),2.),(*P(-11.5,.6),2.)],z+31,round_=.5)
    # 앞코 박음질
    for v in np.arange(-13,17,3.):a=P(66.5-.030*(v-1.5)**2,v);k.line([a,a],'d9a968')
    return bt
def trouser(k,ax,side,z=34):
    """바지 한쪽. 뼈대 ax를 따라 발목 주름 → 종아리 → 무릎 → 허벅지 굵기. side=바깥쪽(-1 왼쪽, 1 오른쪽)"""
    p=np.array(spline(np.array(ax,float),24));d=np.gradient(p,axis=0);d/=np.hypot(d[:,0],d[:,1])[:,None];n=np.stack([d[:,1],-d[:,0]],1);n*=np.where(n[:,:1]*side<0,-1,1);l=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]
    def P(u,v):q=[np.interp(u,l,p[:,i])+v*np.interp(u,l,n[:,i]) for i in (0,1)];return (q[0]+(u-l[-1])*d[-1,0]*(u>l[-1])+min(u,0)*d[0,0],q[1]+(u-l[-1])*d[-1,1]*(u>l[-1])+min(u,0)*d[0,1])
    W=((-3,24,24),(3,30,29),(12,34.5,33),(21,34,31.5),(28,29.5,28),(38,30,28.5),(54,34.5,31),(74,37.5,32.5),(94,36.5,32),(108,36,33),(122,41.5,37.5),(138,46.5,41),(156,48,42),(174,48,42),(200,52,45),(240,60,51),(290,70,58))
    t=k.new(PANT3,(.27,.93));kn=P(140,4)
    knee=lambda X,Y,D:9*np.exp(-(((X-kn[0])**2+(Y-kn[1])**2)/30.**2))
    k.shape(t,[P(u,o) for u,o,_ in W]+[P(u,-i) for u,_,i in W[::-1]]+[P(2.5,-10),P(3,10)],z,puff=36.,round_=.8,bump=knee)
    # 옆선(박음질)
    k.line([P(u,-i*.70) for u,_,i in W[4:]],PANT3[3]);k.line([P(u,-i*.70-1.4) for u,_,i in W[4:]],PANT3[2])
    F=(((26,30),(33,10),(30,-10),5.5),((27,-28),(35,-14),(35,2),-5),((40,30),(48,12),(45,-4),5.5),
       ((108,-33),(103,-14),(107,8),7),((110,-33),(117,-12),(113,12),-7.5),((104,36),(110,20),(108,4),-5.5),((166,48),(158,30),(161,8),6),((168,-42),(163,-22),(167,-2),-7),((198,50),(190,26),(194,2),8))
    for a_,b_,c_,w in F:k.fold(t,[P(*a_),P(*b_),P(*c_)],w*(1 if side<0 else -1))
    return t
def two_legs():
    """왼다리·오른다리"""
    k=Cel(360,640);L=Foot((143,424),-107,1);Rr=Foot((222,438),-73,-1);k.F=(L,Rr);k.B=[];k.TR=[]
    for P in (L,Rr):k.B.append((len(k.P),boot(k,P,0),len(k.P)))
    for i,ax in enumerate(AX):k.TR.append(trouser(k,ax,-1 if i==0 else 1))
    return k
AX=(((149,452),(136,486),(114,528),(88,586),(48,690)),((216,466),(229,500),(251,542),(277,600),(317,704)))
def heights(k,a,w=360,h=640):
    """다리 높이 지도: 밑창 0 → 부츠 목 .16 → 무릎 위 1"""
    I=k._in(k.I);Y,X=np.mgrid[0:h,0:w].astype(np.float32);X+=.5;Y+=.5;H=np.ones((h,w),np.float32);ds=cv2.distanceTransform(np.pad((a>0).astype(np.uint8),1),cv2.DIST_L2,5)[1:-1,1:-1]
    for P,(i0,_,i1),tr,ax in zip(k.F,k.B,k.TR,AX):
        u,v=P.uv(X,Y);m=(I>=i0)&(I<i1);H=np.where(m,np.where(u>14,(.025+.075*np.clip(1-(u-14+.02*v*v)/90,0,1))*np.clip(ds/3.5,.3,1),.100+.055*np.clip((14-u+.018*v*v)/56,0,1)),H);m=I==tr;p=np.array(spline(np.array(ax,float),12));l=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))];D=np.full((h,w),1e9,np.float32);Q=np.zeros((h,w),np.float32)
        for (x0,y0),(x1,y1),l0 in zip(p[:-1],p[1:],l):
            dx,dy=x1-x0,y1-y0;L_=math.hypot(dx,dy);t=((X-x0)*dx+(Y-y0)*dy)/L_;sd=np.abs(-(X-x0)*dy+(Y-y0)*dx)/L_;R0=27+.13*l0;tc=t+R0*.33*np.sqrt(np.clip(1-(sd/R0)**2,0,1));d=np.hypot(X-x0-dx*np.clip(t/L_,0,1),Y-y0-dy*np.clip(t/L_,0,1));n=d<D;D=np.where(n,d,D);Q=np.where(n,.165+.835*np.clip((l0+tc)/l[-1],0,1),Q)
        H=np.where(m,Q,H)
    return np.where(a>0,np.clip(H,0,1),1)
if __name__=='__main__':
    D=HERE.parents[3]/'game/art/intro';f=fist().done();h=pen_hand().done();write(f,'cut2/img/arm.png');write(h,'cut1/img/hand.png')
    k=two_legs();l=k.done(cast=18);write(l,'cut2/img/legs.png');write((heights(k,l[...,3])*255+.5).astype(np.uint8),'cut2/img/legs_h.png');show([l[300:],np.asarray(Image.open(D/'cut2/img/plate.png').convert('RGBA'))[300:]],'/tmp/z/limb2.png',3,bg=(170,200,190))
    show([h[:260],f[70:290,40:],np.asarray(Image.open(D/'cut2/img/arm.png').convert('RGBA'))[70:290,40:]],'/tmp/z/limb.png',3,bg=(150,176,170))
