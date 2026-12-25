# 4컷 앞쪽 그림: 물밑 자갈, 시선을 내릴 때 지나가는 물가, 연구원이 앉은 풀밭
from night import *
ST=dict(alb='a39a92',dark='5c5660',warm='c0ac98')
NF=Env((.20,-.84,.50),(.38,.48,.76),(.15,.21,.43),(.09,.12,.23),'10245a',rim='c0dcff',rim_a=.44)
def rgba(g,k=96,step=4.,**kw):im=shade(g,NF,jitter=.06,shadow_len=20,ka=.80,**kw);return out(im,g.Z>-9e5,k,Z=g.Z,step=step,a=.5,dk=.45)
def bottom(w=360,h=460):
    """물밑: 달빛 비친 모래와 자갈. 아래로 갈수록 가깝다"""
    g=G(w,h);r=g.box(0,0,w,h);X,Y=r.X,r.Y;s=.42+Y/h*1.0;u,v=(X-w/2)/s,np.log(.42+Y/h)*h*1.05;n=fbm(u,v,30,18,3,4);f=fbm(X,Y,1.6,1.2,5,2);A=mixc('7a7480','5a5a70',sm(.35,.7,n))*(.84+.32*f)[...,None];g.put(r,A,((f-.5)*.5,-.35,.9),0,1)
    for k,(cs,th,z0) in enumerate(((9.,.40,2),(17.,.62,5))):
        f1,ed,c,cx,cy,ex,ey=wor(u,v,cs,cs*.60,11+k*7);R_=.26+.20*h01(c*91.,2);on=(h01(c*57.,3)>th)&(f1<R_);q=np.clip(f1/R_,0,1);dx,dy=(u-cx)/(cs*R_),(v-cy)/(cs*.60*R_);p=h01(c*33.,5);col=np.where((p<.5)[...,None],mixc('8a94b0','6a7494',h01(c*17.,6)),np.where((p<.8)[...,None],C('5a6284'),C('a08c86')))*(.88+.22*fbm(X,Y,2.4,1.8,13+k,2))[...,None];g.put(r.sub(on),col,(dx*.8,dy*.8-.1,np.sqrt(np.clip(1-q*q,0,1))+.25),z0+3*(1-q),1-.35*(q>.86),line=.8)
    q=np.random.default_rng(4)
    for i in range(7):x,y=q.uniform(-10,370),q.uniform(120,h);n_=int(q.integers(7,15));grass(g,np.full(n_,x)+q.uniform(-6,6,n_),np.full(n_,y),np.full(n_,12.),int(q.integers(999)),(12,34),('2f6a5c','6aa878'),2.2,0.,.3,.9)
    im=shade(g,Env((.16,-.70,.68),(.66,.76,.92),(.24,.32,.52),(.12,.16,.26),'000000',rim_a=.1),jitter=.06,shadow_len=10);return out(im,None,64,Z=g.Z,step=2.2,a=.4,dk=.55)
def passing(w=360,h=1000):
    """깨어난 자리 양옆의 갈대·바위·연잎(그림 전체 높이 1000, 수평선은 300)"""
    g=G(w,h)
    for i,(x,y,rx,ry) in enumerate(((-6,470,34,20),(26,486,20,12),(364,455,32,22),(334,474,20,12),(352,700,44,30),(8,742,40,26),(-14,900,40,40),(376,890,36,40),(318,482,9,5),(48,494,9,5))):rock(g,x,y,rx,ry,20+i,5+y*.02,wet=y+ry*.35,moss=.25,line=1.,**ST)
    for i,(x,y,rx,f) in enumerate(((66,560,15,1),(92,574,11,0),(44,586,17,0),(300,540,14,0),(322,556,18,1),(282,556,10,0),(338,580,14,0),(24,640,20,1),(60,660,14,0),(336,640,19,0),(302,664,13,1))):lily(g,x,y,rx,3+y*.01,40+i,bool(f),('24604c','6a9a5c'))
    reeds(g,-6,30,500,20,9,26,(46,96),cols=('2f5a3e','86a658'));reeds(g,330,366,488,20,19,26,(44,100),cols=('2f5a3e','86a658'));reeds(g,-8,24,760,30,29,24,(60,120),cols=('2f5a3e','86a658'));reeds(g,338,370,720,30,39,24,(60,130),cols=('2f5a3e','86a658'))
    return rgba(g)
def meadow(w=360,h=640):
    """연구원이 앉은 물가 풀밭. 물가 선은 y 430 안팎"""
    g=G(w,h);r=g.box(0,380,w,h);X,Y=r.X,r.Y;top=lambda x:436-20*np.exp(-((np.asarray(x,float)-6)/52)**2)-26*np.exp(-((np.asarray(x,float)-360)/60)**2)+4*np.sin(np.asarray(x,float)/27.+1)
    t=top(X)+2.6*(fbm(X,X*0,7,1,3,2)-.5)*2;d=Y-t;f=fbm(X,Y,7,3.,5,3);f2=fbm(X,Y,46,26,6,3);A=mixc('3c5a44','5f7e50',sm(.35,.7,f2))*(.82+.34*f)[...,None];sd=d<8+5*(fbm(X,X*0,12,1,7,2)-.5)*2;A=np.where(sd[...,None],mixc('7a7078','5a5468',f),A);g.put(r.sub(d>0),A,((f-.5)*.7,-.62,.72),0+0*X,1,line=.8)
    q=np.random.default_rng(8)
    for y in np.arange(446,650,5.):
        n=int(150+ (y-446)*.55);xs=q.uniform(-4,364,n);ys=y+q.uniform(-3,3,n);k=np.interp(ys,[440,640],[.75,1.9]);m=(ys>top(xs)+9);cl=(fbm(xs[None].astype(np.float32),ys[None].astype(np.float32),26,14,9,2)[0]>.40);m&=cl|(q.random(n)<.35);grass(g,xs[m],ys[m],2+(ys[m]-440)*.05,int(q.integers(1e6)),(3.*float(k.mean()),7.*float(k.mean())),('2f5640','8cae66'),1.1*float(k.mean()),0.,.3,.9)
    for i,(x,y,rx,ry) in enumerate(((22,430,22,12),(-4,440,24,18),(338,418,26,18),(362,432,26,22),(308,434,13,7),(56,470,8,5),(332,540,12,7),(348,546,8,5),(34,600,16,9),(14,612,20,12),(246,470,7,4),(340,610,18,11))):rock(g,x,y,rx,ry,60+i,6+(y-420)*.06,moss=.35,line=1.,**ST)
    reeds(g,-6,26,452,16,9,18,(30,64),cols=('2f5a3e','86a658'));reeds(g,334,366,440,16,19,18,(30,70),cols=('2f5a3e','86a658'));reeds(g,-10,34,668,30,29,20,(50,100),cols=('24483a','5f8248'));reeds(g,326,372,668,30,39,20,(50,96),cols=('24483a','5f8248'))
    biglamp(g,46,528,74,13,20,1.3,104);g.lit.append((66,540,None,WARM*1.5,84));boat(g,300,470,62,8,3,'7a4c34','8a4a3a')
    for i in range(46):       # 들꽃
        x,y=q.uniform(4,356),q.uniform(470,636)
        if 96<x<226 and 540<y<590:continue
        c=('e8ecff','ffd8a0','c8b0ff')[i%3];s=np.interp(y,[470,640],[.8,1.5]);grass(g,np.full(3,x)+q.uniform(-1,1,3),np.full(3,y),np.full(3,14.+(y-440)*.05),i,(5*s,8*s),('3c6a46','8cae66'),1.,0.,.3,.6);yy=y-7*s;dabs(g,np.array([[x+math.cos(a)*1.3*s,yy+math.sin(a)*1.1*s,1.1*s,.9*s,a,0,-.4,.9,*C(c),24+(y-440)*.05,1,0,.5,.5,.3] for a in np.arange(5)*1.256]+[[x,yy,.8*s,.8*s,0,0,-.4,.9,*C('ffc84a'),25+(y-440)*.05,1,0,0,.3,0]]))
    return rgba(g,110)
def dry(f):
    """앉은 연구원 그림에서 바닥에 붙은 파란 물웅덩이만 지운다(젖은 땅은 게임이 그린다)"""
    a=np.array(Image.open(HERE.parents[1]/('intro-cutscene/cut4/proj/img/%s.png'%f)).convert('RGBA'));r,gg,b=(a[...,i].astype(int) for i in range(3));Y=np.arange(a.shape[0])[:,None];m=(a[...,3]>0)&(Y>96)&(b>r+14)&(b>90);k,l,st,_=cv2.connectedComponentsWithStats(((a[...,3]>0)&~m).astype(np.uint8),connectivity=8);big=1+int(np.argmax(st[1:,4]));a[l!=big]=0;return a
if __name__=='__main__':
    for q in ('sit','sit2'):write(dry(q),'cut4/img/%s.png'%q)
    show([Image.open(OUT/'cut4/img/sit.png'),Image.open(OUT/'cut4/img/sit2.png')],'/tmp/z/sit.png',4,bg=(40,70,70))
    f=lambda q:np.dstack([q,np.full(q.shape[:2],255,np.uint8)]) if q.shape[2]==3 else q
    b=bottom();write(b,'cut4/img/bottom.png');p=passing();write(p,'cut4/img/passing.png');m=meadow();write(m,'cut4/img/meadow.png');show([f(b),p[340:980],m],'/tmp/z/shore.png',2,bg=(18,40,92))
