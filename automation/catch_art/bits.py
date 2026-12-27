"""판과 카드에 얹는 것들: 이름판, 등급 글씨, 별, 솜씨 도장, 크기 도장과 꼬리표, 줄자, 관문(찌), 저울, 돋보기, 못, 금, 리본"""
from kit import *
from cardset import leaf,ring
TIERS=['치어','소형','보통','대형','월척','대물','괴물'];TC=['a8b0b8','7fcf5a','e8dcc0','5fc0ff','ffd24a','ff9a3c','ff4a4a']
def ramp(cs,n):
    c=np.array([rgba(x)[:3] for x in cs],float);t=np.linspace(0,len(cs)-1,n);i=np.minimum(t.astype(int),len(cs)-2);f=(t-i)[:,None];return c[i]*(1-f)+c[i+1]*f
def letter(t,px,cs,out='1a0f0a',edge=2,lite=.45,shadow=2,gap=0,glow=None):
    """굵은 도트 글씨: 위아래로 색이 흐르고, 왼쪽 위 모서리에 빛, 오른쪽 아래에 그늘, 두꺼운 테"""
    m=np.concatenate([np.pad(text_mask(c,px),((0,0),(0,px+gap))) if False else x for c in [t] for x in [text_mask(t,px)]],1);p=edge+shadow+1;m=np.pad(m,p);h,w=m.shape;ys=np.nonzero(m.any(1))[0];r=ramp(cs,ys[-1]-ys[0]+1);a=np.zeros((h,w,4))
    k3=np.ones((3,3),np.uint8);o=cv2.dilate(m.astype(np.uint8),k3,iterations=edge)>0;sh=np.zeros_like(o);sh[shadow:,:]=o[:-shadow,:] if shadow else o
    a[sh]=rgba(out,200);a[o]=rgba(out)
    row=np.zeros((h,3));row[ys[0]:ys[-1]+1]=r;c=np.repeat(row[:,None],w,1);up=m&~np.pad(m,((1,0),(0,0)))[:-1];lf=m&~np.pad(m,((0,0),(1,0)))[:,:-1];dn=m&~np.pad(m,((0,1),(0,0)))[1:];rt=m&~np.pad(m,((0,0),(0,1)))[:,1:]
    c[up|lf]=c[up|lf]*(1-lite)+255*lite;c[dn|rt]*=.72;a[m,:3]=c[m];a[m,3]=255;return a.clip(0,255).astype(np.uint8)
def paste(b,a,x,y):
    b=Image.fromarray(np.asarray(b).astype(np.uint8)) if not isinstance(b,Image.Image) else b;b.alpha_composite(Image.fromarray(np.asarray(a).astype(np.uint8)),(int(x),int(y)));return b
# ── 이름판 5 (도트 228x40)
def name_plate(k):
    g=G(342,60)
    if k==0:
        props.plank(g,(8,10),(326,0),(0,40),(0,-.1,1),4,'a87040',3,wear=.6,dark=.28,line=1.2)
        for x in (22,320):rivet(g,x,30,8,'b8b4b0',3)
        for i,(x,a) in enumerate(((10,2.6),(14,3.5),(332,.4),(328,-.5))):leaf(g,x,14 if i%2 else 46,17,5,a,10,['4e8a2e','6aa83a'][i%2])
    elif k==1:slab(g,6,8,336,52,20,3,lambda r,d:C('a3b5c8')*(.82+.36*fbm(r.X,r.Y,40,8,5,3))[...,None],4,4);slab(g,14,15,328,45,14,8,lambda r,d:C('1f5aa6')*(.84+.3*fbm(r.X,r.Y,50,14,6,3))[...,None],1.6,-.4,line=.7);[rivet(g,x,30,11,'e0ecf8',2.6) for x in (22,320)]
    elif k==2:slab(g,10,8,332,52,6,3,lambda r,d:C('352a48')*(.75+.6*fbm(r.X,r.Y,60,6,5,3))[...,None],4,4);slab(g,18,15,324,45,4,8,lambda r,d:C('5a3a92')*(.8+.4*fbm(r.X,r.Y,50,14,6,3))[...,None],1.6,-.4,line=.7);[crystal(g,x,30,l,5.4,a,12,c,.2) for x,l,a,c in ((14,20,2.7,'b57cf5'),(14,17,3.7,'d2a4ff'),(328,20,.4,'b57cf5'),(328,17,-.6,'d2a4ff'))]
    elif k==3:
        slab(g,12,6,330,54,8,3,lambda r,d:C('d49a2c')*(.78+.45*fbm(r.X,r.Y,16,12,5,3))[...,None],5,5);slab(g,22,14,320,46,4,9,lambda r,d:C('8c1c14')*(.84+.32*fbm(r.X,r.Y,60,14,6,3))[...,None],1.8,-.4,line=.8)
        for x,s in ((14,-1),(328,1)):
            for dy,rr in ((-1,1),(1,1)):P=props.bez((x-s*6,30+dy*18),(x+s*16,30+dy*22),(x+s*6,30+dy*3),12);r,L,Q,tx,ty,ra=props.tube(g,[(a,b,max(1.3,5*math.sin(math.pi*(.15+.85*i/11)))) for i,(a,b) in enumerate(P)],1);g.put(r,C('e2ab38')*(.86+.3*fbm(r.X,r.Y,9,9,6,2))[...,None],props.round_n(Q,tx,ty),12+np.sqrt(np.clip(1-Q*Q,0,1))*3,1,line=1.1)
    else:
        slab(g,8,8,334,52,20,3,lambda r,d:mixc('0a1030','26388a',sm(.3,.75,fbm(r.X,r.Y,60,30,4,4))),4,4);ring(g,8,8,334,52,20,3.2,9,lambda r,d:mixc('5df2d0','ff9ad8',sm(20,320,r.X))*.6,1,line=.6,emis=lambda r,d:mixc('5df2d0','ff9ad8',sm(20,320,r.X))*.4)
        for x in (24,318):
            P=[(x+math.cos(i*math.pi/4)*(9 if i%2==0 else 2.8),30+math.sin(i*math.pi/4)*(9 if i%2==0 else 2.8)) for i in range(8)];r=g.poly(P);g.put(r,'fff6d0',((r.X-x)/14,(r.Y-30)/14,.8),14,1,line=.8,emis=C('ffe9a0')*.3)
    return lit(g,k=64)
# ── 등급 글씨 5 (띠 위에 얹는다)
GRADE=[('노멀',['f4efe2','d8cdb4','a89a80'],'2e2114'),('레어',['e6fbff','6fc4ff','2a78e0'],'0c2450'),('유니크',['fbe9ff','cf95ff','8a4ae0'],'260e4c'),('전설',['fff8c8','ffc63a','e07a10'],'4a1604'),('신화',['c8fff0','8ab8ff','ff9ae0'],'0a1038')]
def grade_plate(k):
    t,cs,o=GRADE[k];L=letter(t,2,cs,o,2,.5,2);w=L.shape[1]+64;h=46;g=G(int((w+8)*1.5),int((h+8)*1.5));x0,y0,x1,y1=10,12,(w+8)*1.5-10,(h+8)*1.5-12
    col=[('8a6238','5c3a20'),('2a64b4','a9bccf'),('5a3a92','2b2140'),('9c2218','d49a2c'),('16245a','5fa8c8')][k]
    for s,xx in ((-1,x0),(1,x1)):      # 접힌 띠 꼬리
        p=[(xx+s*-6,y0+12),(xx+s*4,y0+12),(xx+s*-2,(y0+y1)/2+7),(xx+s*4,y1+4),(xx-s*16,y1+4),(xx-s*16,y0+12)];r=g.poly(p);g.put(r,C(col[0])*.55,(0,.2,.9),0,1,line=1.)
    slab(g,x0+10,y0-4,x1-10,y1-6,6,4,lambda r,d:C(col[1])*(.84+.34*fbm(r.X,r.Y,24,8,5+k,3))[...,None],3.6,4);slab(g,x0+15.5,y0+1.5,x1-15.5,y1-11.5,4,9,lambda r,d:C(col[0])*(.84+.32*fbm(r.X,r.Y,50,12,6+k,3))[...,None],1.4,-.4,line=.7)
    b=lit(g,k=48);b=paste(b,L,(b.shape[1]-L.shape[1])//2,(b.shape[0]-L.shape[0])//2-3);return np.asarray(b)
# ── 별 5가지 재질
def star(k,r0=24.5):
    col=['4cb4ff','f07838','c4d4ea','ffb81c','f0e4ff'][k];n=int(r0*2+9);g=G(n,n);c=n/2;P=[(c+math.cos(-math.pi/2+i*math.pi/5)*(r0 if i%2==0 else r0*.46),c+math.sin(-math.pi/2+i*math.pi/5)*(r0 if i%2==0 else r0*.46)) for i in range(10)]
    for i in range(10):
        a,b=P[i],P[(i+1)%10];mx,my=(a[0]+b[0])/2-c,(a[1]+b[1])/2-c;l=math.hypot(mx,my);r=g.poly([(c,c),a,b]);side=1 if i%2==0 else -1;tx,ty=-(b[1]-a[1]),(b[0]-a[0]);tl=math.hypot(tx,ty);nx,ny=-tx/tl,-ty/tl
        A=C(col) if k<4 else mixc(['46e8d0','6a9cff','ff6ccc','ffc850','6cf0a0'][i//2],'ffffff',np.full(r.X.shape,.10));g.put(r,A,(nx*.75+side*.1,ny*.75,.62),4+(1-np.hypot(r.X-c,r.Y-c)/r0)*5,1,line=1.1,emis=C(col)*[.16,.10,.05,.10,.12][k])
    a=lit(g,k=24,ks=.95,ka=.55);m=a[...,3]>0;o=cv2.dilate(np.pad(m,2).astype(np.uint8),np.ones((3,3),np.uint8))>0;z=np.zeros(o.shape+(4,),np.uint8);z[o]=rgba(['143a5c','5c1e0a','2c3644','5c2c04','28305c'][k]);z[2:-2,2:-2][m]=a[m];return z
# ── 솜씨 도장
def seal(k):
    t,cw,ci,cl=[('S','d99a22','fff2b8','8a1a14'),('A','b8242e','ffb8a8','7a1420'),('B','2a66b4','c8e6ff','173f78'),('C','7d6a54','e2d2b4','4a3a28')][k];g=G(96,108)
    for s in (-1,1):
        p=[(48+s*4,62),(48+s*24,56),(48+s*31,98),(48+s*21,92),(48+s*13,101)];r=g.poly(p);g.put(r,C(cl)*(.86+.2*fbm(r.X,r.Y,4,14,3,2))[...,None],(s*.2,-.1,1),0,1,line=1.)
    r=g.box(4,4,92,92);x,y=r.X-48,r.Y-46;a=np.arctan2(y,x);q=np.hypot(x,y);R0=33+2.6*np.sin(a*5+k*2)+1.7*np.sin(a*9+1.3*k)+1.1*np.sin(a*3+4)
    if k==0:R0=33+1.7*np.cos(a*16)
    d=R0-q;A=C(cw)*(.86+.26*fbm(r.X,r.Y,14,14,9+k,3))[...,None];t1=np.clip(d/7,0,1);nx,ny=x/q*(1-t1)*1.1,y/q*(1-t1)*1.1;ins=(q<25)&(q>21.5);nx=np.where(ins,-x/q*.7,nx);ny=np.where(ins,-y/q*.7,ny);g.put(r.sub(d>0),A,(nx,ny,.85),6+t1*4-(q<23)*1.5,1,line=1.3)
    if k==0:      # 월계 잎
        for s in (-1,1):
            for i in range(5):b=math.pi/2+s*(.55+i*.42);leaf(g,48+math.cos(b)*25,46+math.sin(b)*25,8,2.4,b+s*1.9,12,'ffe07a')
    b=lit(g,k=40,ks=.95,ka=.5);L=letter(t,2,[ci,ci,cw],cl,1,.5,1);return np.asarray(paste(b,L,32-L.shape[1]//2,30.5-L.shape[0]//2))
def inked(m,col,seed,wear=.30):
    h,w=m.shape;yy,xx=np.mgrid[0:h,0:w].astype(np.float32);n=fbm(xx,yy,5,5,seed,3);e=fbm(xx,yy,22,14,seed+3,2);a=np.zeros((h,w,4),np.uint8);k=m&(n*.6+e*.5>wear);a[k]=rgba(col);d=m&k&(n>.60);a[d]=tuple(int(v*.80) for v in rgba(col)[:3])+(255,);return a
def size_stamp(k):
    t,px,pad,col=[('월척',3,9,'c8281e'),('대물',4,11,'c8281e'),('괴물',5,14,'a8141a')][k];m=text_mask(t,px);h,w=m.shape[0]+pad*2+8,m.shape[1]+pad*2+8;b=np.zeros((h,w),bool);b[2:-2,2:-2]=1;t1=3+k;b[2+t1:-2-t1,2+t1:-2-t1]=0
    if k>=1:b[2+t1+2:-2-t1-2,2+t1+2:-2-t1-2]=1;b[2+t1+3:-2-t1-3,2+t1+3:-2-t1-3]=0
    y0,x0=(h-m.shape[0])//2,(w-m.shape[1])//2;b[y0:y0+m.shape[0],x0:x0+m.shape[1]]|=m
    if k==2:      # 할퀸 자국
        yy,xx=np.mgrid[0:h,0:w]
        for i in range(3):c=w*.26+i*w*.17;b[np.abs((xx-c)+(yy-h/2)*.45)<np.clip(3.2-np.abs(yy-h/2)/h*6.2,0,9)]=0
    b[[2,2,-3,-3],[2,-3,2,-3]]=0;return on_paper(np.asarray(inked(b,col,20+k,.20)),k)
def on_paper(ink,k):
    """도장이 찍힌 종이: 어떤 판과 물고기 위에서도 읽힌다. 가장자리는 손으로 찢은 결"""
    h,w=ink.shape[:2];p=9;H,W=h+p*2,w+p*2;R=np.random.default_rng(60+k);yy,xx=np.mgrid[0:H,0:W].astype(float)
    def rough(n,s):v=np.interp(np.arange(n),np.arange(0,n+s,s),R.uniform(-1.9,1.9,len(np.arange(0,n+s,s))));return v+R.uniform(-.7,.7,n)
    m=(xx>4+rough(H,9)[:,None])&(xx<W-5+rough(H,9)[:,None])&(yy>4+rough(W,9)[None])&(yy<H-5+rough(W,9)[None]);n=fbm(xx*1.,yy*1.,26,18,31+k,3);c=np.array(rgba('f4e4c0')[:3],float)*(.90+.18*n)[...,None];d=cv2.distanceTransform(np.pad(m,1).astype(np.uint8),cv2.DIST_L2,5)[1:-1,1:-1]
    c=np.where((d<2.2)[...,None],c*np.array([1.06,1.05,1.02]),c);c=np.where(((d<4)&(yy>H/2)|(d<3)&(xx>W*.7))[...,None],c*np.array([.86,.78,.66]),c);a=np.zeros((H+4,W+4,4),np.uint8);o=np.zeros((H+4,W+4),bool);o[2:-2,2:-2]=m;e=cv2.dilate(o.astype(np.uint8),np.ones((3,3),np.uint8))>0;s=np.zeros_like(o);s[3:,2:]=e[:-3,:-2];a[s]=(8,6,14,120);a[e]=rgba('3a1c10');a[2:-2,2:-2][m]=np.dstack([c.clip(0,255),np.full((H,W),255)])[m].astype(np.uint8)
    q=quant(a[o][...,:3].astype(np.float32)[None]/255,20)[0];a[o,:3]=(q[0]*255+.5).astype(np.uint8);t=ink[...,3]>0;y=x=p+2;f=a[y:y+h,x:x+w,:3];f[t]=(f[t]*.12+ink[...,:3][t]*.88).astype(np.uint8);return a
def size_tag(k):
    """크기 꼬리표: 끈이 달린 종이. 크기 색 띠"""
    t=TIERS[k];m=text_mask(t,1,0);w=m.shape[1]*1+34;g=G(int((w+6)*1.5),42);x1=(w+4)*1.5;c=TC[k];p=[(4,21),(14,7),(x1,7),(x1,35),(14,35)];r=g.poly(p);A=C('f6ead0')*(.92+.12*fbm(r.X,r.Y,20,12,k,3))[...,None];A=np.where((r.X>x1-9)[...,None],C(c)*.9,A);d=np.hypot(r.X-15,r.Y-21);r.m&=d>2.6;g.put(r,A,(0,-.05,1),2,1,line=1.3);q=g.box(8,14,22,28);dd=np.hypot(q.X-15,q.Y-21);g.put(q.sub((dd<5)&(dd>2.6)),'b8862c',((q.X-15)/6,(q.Y-21)/6,.6),3,1,line=.8)
    b=lit(g,k=24);h=b.shape[0];y=(h-m.shape[0])//2;x=17;b=b.copy();ink=rgba('3a2414');mm=np.zeros(b.shape[:2],bool);mm[y:y+m.shape[0],x:x+m.shape[1]]=m;b[mm]=ink;return b
# ── 줄자, 관문, 저울, 돋보기
def tape():
    g=G(78,78);slab(g,7,9,71,71,14,2,lambda r,d:C('e0a81e')*(.86+.24*fbm(r.X,r.Y,20,20,3,3))[...,None],5,6);r=g.box(16,16,64,64);d=np.hypot(r.X-39,r.Y-40);g.put(r.sub(d<21),C('3a3f48'),((r.X-39)/40,(r.Y-40)/40,1),9,1,line=1.);g.put(r.sub(d<16.5),mixc('d8dde4','8a929c',sm(0,16,d)),((r.X-39)/22,(r.Y-40)/22,.8),11,1,line=.6);g.put(r.sub(d<5),'c8322a',((r.X-39)/6,(r.Y-40)/6,.6),14,1,line=.8);slab(g,55,3,70,13,3,1,'c8322a',2,2);slab(g,0,58,14,72,2,1,'5a6068',2,2);return lit(g,k=36)
def float_(k,on):
    c=TC[k] if on else '9aa0a8';g=G(24,54);cx=12
    r,L,Q,tx,ty,ra=props.tube(g,[(cx,3,1.2),(cx,16,1.3)],2);g.put(r,'f4f4ec' if on else 'b8bcc0',props.round_n(Q,tx,ty),1,1,line=.8)
    b=g.box(1,12,23,46);rx,ry=8.6,13.5;x,y=(b.X-cx)/rx,(b.Y-28)/ry;d=x*x+y*y;A=np.where((y<.05)[...,None],C(c),C('f6f2e4' if on else 'c4c8cc'));A=np.where((np.abs(y-.05)<.10)[...,None],C('2a2a30'),A);g.put(b.sub(d<1),A,(x,y,np.sqrt(np.clip(1-d,0,1))+.1),4,1,line=1.3,emis=C(c)*(.30 if on else 0))
    r,L,Q,tx,ty,ra=props.tube(g,[(cx,41,1.3),(cx,51,1.0)],2);g.put(r,'5a5f68',props.round_n(Q,tx,ty),2,1,line=.8);return lit(g,k=20,ks=.95,ka=.55)
def dial(n=17):
    out=[]
    for i in range(n):
        g=G(84,108);r,L,Q,tx,ty,ra=props.tube(g,[(42,2,2),(42,16,2)],2);g.put(r,'8a929c',props.round_n(Q,tx,ty),1,1,line=1.);b=g.box(4,12,80,90);d=np.hypot(b.X-42,b.Y-50);u=(b.X-42)/36;v=(b.Y-50)/36
        g.put(b.sub(d<35),C('c8902c')*(.84+.3*fbm(b.X,b.Y,12,12,3,2))[...,None],(u*.8,v*.8,.7),4,1,line=1.4);g.put(b.sub(d<28),C('f6efd8')*(1-.16*sm(18,28,d))[...,None],(0,0,1),6,1,line=.8)
        for k in range(17):
            a=math.radians(-120+k*15)-math.pi/2;l=5 if k%4==0 else 2.6;p0,p1=(42+math.cos(a)*25,50+math.sin(a)*25),(42+math.cos(a)*(25-l),50+math.sin(a)*(25-l));r,L,Q,tx,ty,ra=props.tube(g,[p0+(.8,),p1+(.8,)],2);g.put(r,'c8322a' if k>=13 else '5a4630',(0,0,1),7,1)
        a=math.radians(-120+i*240/(n-1))-math.pi/2;c,s=math.cos(a),math.sin(a);r=g.poly([(42+c*21,50+s*21),(42-s*2.6-c*6,50+c*2.6-s*6),(42+s*2.6-c*6,50-c*2.6-s*6)]);g.put(r,'d8281e',(-s*.3,c*.3,.9),9,1,line=.8);g.put(b.sub(np.hypot(b.X-42,b.Y-50)<3.6),'e8c060',(0,0,1),11,1,line=1.)
        r,L,Q,tx,ty,ra=props.tube(g,[(42,86,2.2),(42,92,2.2),(47,97,1.9),(46,103,1.7),(40,104,1.4),(37,100,1.)],4);g.put(r,'9aa2ac',props.round_n(Q,tx,ty),3,1,line=1.1);out.append(lit(g,k=36))
    return sheet(out)
def lens():
    g=G(162,206);cx,cy=78,78;r,L,Q,tx,ty,ra=props.tube(g,[(122,124,7),(132,136,8),(146,156,8.6),(154,168,7)],4);g.put(r,C('8a4a24')*(.8+.4*props.grain(L,Q*8,3))[...,None],props.round_n(Q,tx,ty),2,1,line=1.4)
    r,L,Q,tx,ty,ra=props.tube(g,[(114,115,6),(124,127,6.6)],3);g.put(r,'d8a83a',props.round_n(Q,tx,ty),8,1,line=1.2);b=g.box(0,0,160,160);d=np.hypot(b.X-cx,b.Y-cy);q=np.clip((d-64)/7,-1,1);m=np.abs(d-64)<7;g.put(b.sub(m),C('d8a02c')*(.8+.36*fbm(b.X,b.Y,10,10,4,3))[...,None],((b.X-cx)/d*q,(b.Y-cy)/d*q,np.sqrt(np.clip(1-q*q,0,1))+.1),10+np.sqrt(np.clip(1-q*q,0,1))*4,1,line=1.4)
    a=lit(g,k=44);h,w=a.shape[:2];yy,xx=np.mgrid[0:h,0:w];dx,dy=xx+.5-52,yy+.5-52;d=np.hypot(dx,dy);v=a[...,3]==0;s=v&(d<38)&(d>31)&(dx+dy<-26);a[s]=(255,255,255,120);s=v&(d<38)&(d>34)&(dx+dy>34);a[s]=(200,230,255,70);e=v&(d<39)&(d>36.4);a[e&(a[...,3]==0)]=(20,40,60,110);return a
def nail(k):
    g=G(18,24);t=[.25,-.3,.7][k];c,s=math.cos(t),math.sin(t);T=lambda u,v:(9+c*u-s*v,12+s*u+c*v);r=g.poly([T(-1.5,-6),T(1.5,-6),T(.4,9),T(-.4,9)]);g.put(r,'9aa0a8',(-.4,0,.8),1,1,line=1.);r=g.poly([T(-4.2,-9),T(4.2,-9),T(4.2,-6),T(-4.2,-6)]);g.put(r,'c8ccd2',(0,-.6,.7),3,1,line=1.1);return lit(g,k=8)
def ribbon():
    """최대어 띠(펼친 모습). 양끝 말린 자리는 roll"""
    t=letter('최대어 갱신',2,['fffbe0','ffe27a','f0a020'],'5a1408',2,.5,2);w=t.shape[1]+40;g=G(int(w*1.5),72);r=g.poly([(4,16),(w*1.5-4,16),(w*1.5-4,58),(4,58)]);f=np.sin(r.X/19)*.5+np.sin(r.X/7+2)*.18;A=C('b82420')*(.90+.14*f+.10*fbm(r.X,r.Y,30,5,3,3))[...,None];e=np.minimum(r.Y-16,58-r.Y);A=np.where(((e>3)&(e<5.6))[...,None],C('f0c040'),A);g.put(r,A,(np.cos(r.X/19)*.35,-.05,1),2,1,line=1.3);b=lit(g,k=36);return np.asarray(paste(b,t,(b.shape[1]-t.shape[1])//2,(b.shape[0]-t.shape[0])//2+1))
def roll():
    g=G(24,78);r,L,Q,tx,ty,ra=props.tube(g,[(12,12,7.6),(12,64,7.6)],2);g.put(r,C('a01c1a')*(.85+.3*((L*1.0%46)>3)*((L*1.0%46)<43))[...,None],props.round_n(Q,tx,ty),2,1,line=1.4);
    for y in (9,67):slab(g,3,y-5,21,y+5,4,8,'e8b838',2.4,3)
    return lit(g,k=20)
def pack(L,name,gap=0):
    """크기가 다른 그림을 가로로 잇는다 → (그림, 칸 목록)"""
    h=max(a.shape[0] for a in L);x=0;o=np.zeros((h,sum(a.shape[1]+gap for a in L),4),np.uint8);R=[]
    for a in L:o[:a.shape[0],x:x+a.shape[1]]=a;R.append([x,0,a.shape[1],a.shape[0]]);x+=a.shape[1]+gap
    save(o,name);return R
if __name__=='__main__':
    import json
    A={'name':[name_plate(k) for k in range(5)],'grade':[grade_plate(k) for k in range(5)],'star':[star(k) for k in range(5)],'seal':[seal(k) for k in range(4)],'stamp':[size_stamp(k) for k in range(3)],'tag':[size_tag(k) for k in range(7)],'float':[float_(k,o) for k in range(7) for o in (0,1)],'nail':[nail(k) for k in range(3)],'tape':[tape()],'lens':[lens()],'ribbon':[ribbon()],'roll':[roll()]}
    M={k:pack(v,k) for k,v in A.items()};d=dial();save(d,'dial');M['dial']=[[i*56,0,56,72] for i in range(17)];save(star(3,r0=9.5),'star_s')      # 받은 것 줄에 놓는 작은 별
    (OUT/'cells.json').write_text(json.dumps(M,separators=(',',':')))
    look(A['name'],cols=2,z=1,f='/tmp/ca/b1.png');look(A['grade']+A['stamp']+A['ribbon'],cols=3,z=1,f='/tmp/ca/b2.png');look(A['star']+A['seal']+A['tag']+A['float'][6:]+A['nail']+A['tape']+A['roll']+[d[:,:56],d[:,56*9:56*10]]+A['lens'],cols=8,z=2,f='/tmp/ca/b3.png');print(M['dial'][0],d.shape,{k:v[0] for k,v in M.items()})
