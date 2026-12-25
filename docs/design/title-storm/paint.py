# 폭풍 타이틀의 배경. 1u = 도트 한 칸 = 폰 3픽셀(가로 360칸, 컷신·낚시터와 같은 굵기). python3 paint.py [이름…] → game/art/title_sea
# 풍경은 같은 그림을 두 번 비춘다: _d 어두운 밤, _l 번개가 비친 순간. 게임이 번쩍임에 맞춰 섞는다
#   far 산과 마을 / cloud1·cloud2 옆으로 이어지는 먹구름 / wall 물속 골짜기 벽 / weed 물풀 / moon 컷신과 같은 달 / giant 거대한 물고기 / bolt 번개
import sys,pathlib
HERE=pathlib.Path(__file__).resolve().parent;REPO=HERE.parents[2]
sys.path.insert(0,str(REPO/'docs/design/intro-cutscene-v2/paint'))
from base import *
from crag import *
from nature import *
from house import *
import night as NT
from lake import moon_big,MR
DST=REPO/'game/art/title_sea';DST.mkdir(parents=True,exist_ok=True)
def save(im,f):Image.fromarray(im).save(DST/f,compress_level=9);print(f,im.shape[1],im.shape[0],(DST/f).stat().st_size//1024,'KB',flush=True)
W=360
# 밤: 구름 사이로 스민 푸른빛 조금. 번개: 뒤에서 치는 차갑고 센 빛 + 구름에 되비친 빛
DARK=Env((-.20,-.86,.46),(.17,.28,.37),(.07,.115,.165),(.03,.05,.075),'0a1420',steps=(.12,.36,.62,.86),tones=(0.,.28,.58,.90,1.12),rim='5a90a8',rim_a=.42)
LIT=Env((.62,-.52,.30),(.78,.98,1.10),(.13,.22,.30),(.05,.09,.13),'5a8ca6',steps=(.10,.30,.55,.80),tones=(0.,.26,.62,1.0,1.3),rim='f4ffff',rim_a=.95)
def two(g,name,k=72,fog=None,lights=((),()),dk=.45,step=5,fade=None,**kw):
    """같은 그림을 밤과 번개 빛으로 한 벌씩"""
    m=g.Z>-9e5
    for e,s,f,l in ((DARK,'d',fog and fog[0],lights[0]),(LIT,'l',fog and fog[1],lights[1])):
        im=shade(g,e,jitter=.05,shadow_len=26,ka=.8,fogmap=f,lights=l,**kw)
        if fade is not None:im=im*fade[...,None]
        save(out(im,m,k,Z=g.Z,step=step,a=.5,dk=dk),name+'_'+s+'.png')
# ── 산과 마을 ──
HZ=200
def far():
    """양쪽에 깎아지른 산, 가운데는 트인 먼바다. 물가에 솔숲과 불 켜진 집"""
    g=G(W,HZ+8);X,Z=np.meshgrid(np.arange(0,W,.5),np.arange(0,110,1.));wx=(fbm(X,Z,24,24,61,3)-.5)*20;h=np.zeros(X.shape,np.float32)
    for px,pz,ph,pr in ((-14,60,196,74),(26,34,168,50),(58,62,128,46),(88,40,88,40),(116,66,46,34),(374,60,192,72),(334,34,160,50),(300,64,118,44),(270,40,80,38),(244,66,40,32),(180,20,20,60)):q=np.hypot((X+wx-px)/pr,(Z-pz)/pr*.8);h=np.maximum(h,ph*np.clip(1-q,0,1)**1.08)
    h=h+ridged(X+wx*.5,Z,17,(34,17,8),.42)*np.clip(h/24,0,1)-4;h=cv2.GaussianBlur(erode(h,90000,7,ero=.30),(0,0),.7);L=Land(g,h,.5,0,HZ,7,-3000);r,D,V,N=L.region();r.m&=V>-1;f=fbm(r.X,V,9,6,31,3);sn=V*.0
    A=mixc('6a7a94','3a465e',f);k=(V+(f-.5)*36-np.abs(N[...,0])*10)>118;A=np.where(k[...,None],C('b8c8dc'),A);g.put(r,A,(N[...,0]+(f-.5)*.4,N[...,1],N[...,2]),-3000-D,1,np.clip(.16+.44*sm(0,110,D)+.35*sm(26,0,V),0,.8))
    NT.village_line(g,HZ,.62,5,(120,240));g.lit=[(x,y,z,np.asarray(c)*.75,R_) for x,y,z,c,R_ in g.lit]
    gz=lambda a,b:gaze(g.Y,HZ-120,HZ,C(a),b)
    two(g,'far',110,fog=(gz('0c1826','1c3440'),gz('3c6880','8cc0d0')),dk=.55)
from scene import gaze
# ── 먹구름 ──
def tile_(f,w,o=130):
    """f(X,Y)로 만든 무늬를 옆으로 이어지게 한다. 오른쪽 끝 o칸을 왼쪽 바깥과 섞는다"""
    t=np.clip((np.arange(w,dtype=np.float32)-(w-o))/o,0,1);t=t*t*(3-2*t);return lambda X,Y:f(X,Y)*(1-t)+f(X-w,Y)*t
def lobes(X,Y,px,py,seed,w):
    """둥근 구름 덩이: 칸마다 공 하나씩 놓고 가장 높은 겉면만 남긴다(옆으로 이어진다)"""
    n=max(1,round(w/px));px=w/n;ix=np.floor(X/px).astype(int);iy=np.floor(Y/py).astype(int);o=np.zeros_like(X)
    def h(a,b,k):v=np.sin((a%n)*127.1+b*311.7+k*74.7+seed*19.19)*43758.5453;return (v-np.floor(v)).astype(np.float32)
    for dy in (-1,0,1):
        for dx in (-1,0,1):a,b=ix+dx,iy+dy;cx=(a+.5+(h(a,b,1)-.5)*.8)*px;cy=(b+.5+(h(a,b,2)-.5)*.8)*py;r=.62+.38*h(a,b,3);o=np.maximum(o,np.sqrt(np.clip(r*r-((X-cx)/px)**2-((Y-cy)/py)**2,0,None))+h(a,b,4)*.10)
    return o
def clouds(name,h,seed,base,edge,sizes,w=540):
    """부글부글 끓는 먹구름 한 겹. base(Y)=자리마다 구름이 모이는 정도, sizes=큰 덩이부터 작은 덩이까지"""
    Y,X=np.mgrid[0:h,0:w].astype(np.float32);b=np.tile(B4,(h//4+1,w//4+1))[:h,:w];F=lambda sx,sy,sd,o=4:tile_(lambda x,y:fbm(x,y,sx,sy,sd,o),w)(X,Y);wx,wy=(F(60,44,seed+1,3)-.5)*26,(F(52,34,seed+2,3)-.5)*18
    H=sum(a*lobes(X+wx*(1-.2*i),Y+wy*(1-.2*i),px,py,seed+10*i,w) for i,(a,(px,py)) in enumerate(zip((1.,.52,.26,.13),sizes)))/1.3+.35*(F(90,50,seed+3,3)-.5);D=H-.62+base(Y)+(F(80,60,seed+7,3)-.5)*edge;on=(np.clip(D*9,0,1)*1.4+b*.9)>.55
    gy,gx=np.gradient(cv2.GaussianBlur(H,(0,0),.8));hy,hx_=np.gradient(cv2.GaussianBlur(H,(0,0),5.));hole=np.clip((cv2.GaussianBlur(H,(0,0),6.)-H)*1.6,0,1);thin=np.exp(-np.clip(D,0,9)/.13)
    def tone_(L,k1,k2,k3,add,ramp,k4):v=np.clip(add-(gx*L[0]+gy*L[1])*k1*.6/np.sqrt(1+(k1*gx)**2+(k1*gy)**2)-(hx_*L[0]+hy*L[1])*k2+thin*k3-hole*k4,0,1);rp=np.stack([hx(q) for q in ramp.split()]);m=len(rp)-1;return rp[np.clip(np.floor(v*(m+.5)+b*.55+.3),0,m).astype(int)]
    for q,c in (('d',tone_((-.35,-.9),15.,8.,.12,.36,'060a14 0a111e 101a2c 18263c 23364f 324a66 456280',.55)),('l',tone_((.45,.85),16.,13.,.42,.36,'101c30 1d334f 31557a 4f80a8 7db0d0 b4dcee f4fdff',.75))):save(np.dstack([(np.clip(np.where(on[...,None],c,c[on].mean(0)),0,1)*255+.5).astype(np.uint8),(on*255).astype(np.uint8)]),name+'_'+q+'.png')
def cloud1():clouds('cloud1',176,31,lambda y:.74-.0082*y-np.clip((y-150)/26,0,1)**2*.8,.60,((92,52),(44,28),(20,14),(10,8)))
def cloud2():clouds('cloud2',130,77,lambda y:.62-.0100*y-np.clip((y-104)/26,0,1)**2*.8,.55,((120,60),(56,34),(24,16),(11,8)))
# ── 물속 골짜기 ──
def rot(p,o,a):c,s=math.cos(a),math.sin(a);return [(o[0]+(x-o[0])*c-(y-o[1])*s,o[1]+(x-o[0])*s+(y-o[1])*c) for x,y in p]
def door(g,x,y,a):
    """컷신 복도의 노란 문. 바위 턱에 비스듬히 걸려 살짝 열려 있다"""
    f=lambda p:rot(p,(x,y),a);w,h=24,44
    g.put(g.poly(f([(x-3,y-h-3),(x+w+3,y-h-3),(x+w+3,y+6),(x-3,y+6)])),'6a5426',(0,-.1,1),60,1,line=1.);g.put(g.poly(f([(x,y-h),(x+w,y-h),(x+w,y+6),(x,y+6)])),'100c06',(0,0,1),60.5,1)
    r=g.poly(f([(x+w-6,y-h),(x+w,y-h),(x+w,y+6),(x+w-6,y+6)]));g.put(r,'ffe9a0',(0,0,1),61,1,emis=C('ffd870')*.62)
    r=g.poly(f([(x,y-h),(x+w-6,y-h+2.4),(x+w-6,y+6),(x,y+6)]));n=fbm(r.X,r.Y,2.2,14,4,3);g.put(r,mixc('b89838','d8bc58',n),(-.2,-.15,1),62,1,line=.9)
    for y0,y1 in ((.90,.56),(.46,.08)):r=g.poly(f([(x+3,y-h*y0),(x+w-9.5,y-h*y0+1.4),(x+w-9.5,y-h*y1),(x+3,y-h*y1)]));g.put(r,'94782a',(-.35,.35,1),62.3,1,line=.6)
    k=f([(x+w-9.2,y-h*.50)])[0];r=g.box(k[0]-1.6,k[1]-1.6,k[0]+1.6,k[1]+1.6);g.put(r.sub(np.hypot(r.X-k[0],r.Y-k[1])<1.3),'f6e6a8',(0,-.4,1),63,1);return f([(x+w-3,y-h*.45)])[0]
WH=660
def wall():
    """물낯 바로 아래에서 시작해 끝없이 내려가는 골짜기의 두 벽. 가운데는 비어 있다(그림의 0줄 = 물낯)"""
    g=G(W,WH);R=np.random.default_rng(6);kw=dict(alb='5a8494',dark='1e3c4c',warm='6a9aa0',stain=.3)
    def edge(side,base,amp,seed,z,big,off=0.):
        ys=np.arange(-10,WH+14,9.);w=base(ys)+amp*(np.array([fbm(np.float32([[y]]),np.float32([[seed*3.1]]),38,1,seed,4)[0,0] for y in ys])-.5)*2+4*np.sin(ys*.11+seed);w=np.maximum(w,3);p=[(x if side<0 else W-x,y) for x,y in zip(w,ys)];p=p+[(-6 if side<0 else W+6,WH+14),(-6 if side<0 else W+6,-10)];cliff(g,p,z,seed,big,0.,.9,3.4,**kw)
    t=lambda y:np.clip(y/WH,0,1)
    edge(-1,lambda y:22+24*t(y)+10*np.sin(y*.013+1),13,31,6,(26.,40.));edge(1,lambda y:20+28*t(y)+10*np.sin(y*.012+3),13,37,6,(26.,40.))
    edge(-1,lambda y:6+30*sm(120,420,y)+7*np.sin(y*.021),9,41,26,(22.,30.));edge(1,lambda y:8+32*sm(90,460,y)+7*np.sin(y*.019+2),9,47,26,(22.,30.))
    for x,y,rx,ry,s in ((30,330,30,20,3),(6,352,34,30,5),(48,470,26,18,8),(338,250,26,17,11),(352,276,32,28,12),(316,420,28,18,14),(350,446,40,30,15),(20,560,56,30,17),(336,580,60,34,18),(352,44,24,15,21),(341,104,21,15,22),(355,168,26,20,23),(7,58,25,17,24),(17,128,19,14,25),(4,208,28,22,26)):rock(g,x,y,rx,ry,s,z=40+s*.1,cell=(.5,.7),line=.8,alb='56808e',dark='1c3846',warm='6a98a0')
    L=door(g,14,316,-.12);g.lit+=[(L[0]+3,L[1],64,C('ffcf60')*.95,46),(L[0]+1,L[1]+12,64,C('ffcf60')*.45,28)]
    f=np.clip(1-.80*sm(180,620,g.Y),0,1)*(.12+.88*sm(18,84,g.Y));two(g,'wall',72,lights=((),((180.,-60.,70.,C('bff2ff')*1.5,620.),)),fade=f);print('문틈',L)
def kelp(g,x,y,h,seed,z,w=5.,c=('12504c','3f9c6c')):
    """바위에서 자란 넓은 물풀 한 잎"""
    q=np.random.default_rng(seed);k,ph,ln=q.uniform(1.1,1.7),q.uniform(0,6.28),q.uniform(-.10,.10);A=q.uniform(4,8);r=g.box(x-34,y-h,x+34,y);t=np.clip((y-r.Y)/h,0,1);f=2*np.pi*k*t+ph
    xc=x+A*np.sin(f)*t**.7+ln*h*t;wd=w*(.55+.45*np.sin(np.pi*np.clip(t*1.15,0,1)))*np.clip((1-t)*7,0,1)**.7+.7*np.sin(t*h/3.3+ph);d=(r.X-xc)/np.maximum(wd,.3);m=(np.abs(d)<1)&(t<.995);v=.5+.5*np.cos(f)*np.sign(d)
    g.put(r.sub(m),mixc(c[0],c[1],np.clip(.12+.62*t+.30*v-.22*(np.abs(d)<.16)+.18*(fbm(r.X,r.Y,3.,9,seed,2)-.5),0,1)),(d*.55+np.cos(f)*.35,-.35,.8),z,1,line=.8)
def weed():
    a,b,p=('0e3e44','2f7c70'),('10344e','357898'),('2c2248','64508a')
    for n,it in (('weed1',((14,150,3,5.4,a),(28,190,5,6.,b),(42,120,8,4.6,a),(8,110,12,4.4,p),(54,82,21,4.,b))),('weed2',((58,170,4,6.,b),(44,206,7,6.,a),(30,130,9,4.8,a),(64,120,22,4.6,p),(18,88,13,4.,b)))):
        g=G(74,220);[kelp(g,x,218,h,s,10+i,w,c) for i,(x,h,s,w,c) in enumerate(it)];two(g,n,30,step=4,dk=.42,fade=1-.88*sm(120,206,g.Y))      # 밑동은 어둠에 묻힌다
# ── 달 ──
def moon(r=96):
    """컷신과 같은 달. 둘레의 달무리는 도트를 성기게 찍어 번지게 한다"""
    n=2*r+160;Y,X=np.mgrid[0:n,0:n].astype(np.float32);x,y=(X-n/2+.5)/r,(Y-n/2+.5)/r;m=x*x+y*y<1;b=np.tile(B4,(n//4+1,n//4+1))[:n,:n];v=np.clip((moon_big(x,y)-.46)*1.5+.2,0,1);i=np.clip(np.floor(v*(len(MR)-1)+.5+b*.62),2,len(MR)-1).astype(int)
    d=np.hypot(X-n/2+.5,Y-n/2+.5)-r;g=.62*np.exp(-np.clip(d,0,999)/13.)+.27*np.exp(-np.clip(d,0,999)/30.)-.024;h=np.clip(np.floor(np.clip(g,0,1)*18+b+.5),0,18)/18;c=np.where(m[...,None],MR[i],C('5f8ae6'));save(np.dstack([(np.clip(c,0,1)*255+.5).astype(np.uint8),(np.where(m,1,np.where(d<78,h*.62,0))*255).astype(np.uint8)]),'moon.png')
# ── 원래 그림에서 줄인 것: 거대한 물고기, 배 ──
def small(f,box,w,k,sharp=.45):
    """크게 그려 둔 도트 그림을 이 화면의 도트로 또렷하게 줄인다"""
    im=np.array(Image.open(REPO.parent/'proj5/art/title55'/f).convert('RGBA').crop(box)).astype(np.float32)/255;h=round(im.shape[0]*w/im.shape[1]);A=cv2.resize(im[...,3],(w,h),interpolation=cv2.INTER_AREA);c=cv2.resize(im[...,:3]*im[...,3:],(w,h),interpolation=cv2.INTER_AREA)/np.maximum(A,1e-3)[...,None];m=A>.5
    q=m.astype(np.float32);b=cv2.GaussianBlur(c*q[...,None],(0,0),.9)/np.maximum(cv2.GaussianBlur(q,(0,0),.9),1e-3)[...,None];c=np.clip(c+(c-b)*sharp,0,1);c=quant(np.where(m[...,None],c,c[m].mean(0)),k);return np.dstack([(c*255+.5).astype(np.uint8),(m*255).astype(np.uint8)])
def giant():
    """화면 폭(360칸)만큼만 남긴다. 그림의 0줄 = 물낯에서 16칸 아래, 눈 = (236,109)"""
    f=small('guardian.png',(12,7,940,1658),440,88);x=int(round(583*440/928))-236;save(f[:620,x:x+W],'giant.png')
def boat():save(small('boat.png',(215,140,1579,794),104,40,.6),'boat.png')
def glow():
    """등불 둘레의 빛. 도트를 성기게 찍어 번지게 한다"""
    n=96;Y,X=np.mgrid[0:n,0:n].astype(np.float32);d=np.hypot(X-n/2+.5,Y-n/2+.5)/(n/2);b=np.tile(B4,(n//4,n//4));a=np.clip(np.floor(np.clip(.95*np.exp(-d*3.6)-.03,0,1)*9+b),0,9)/9;save(np.dstack([np.full((n,n,3),255,np.uint8),(a*255).astype(np.uint8)]),'glow.png')
# ── 번개 ──
def bolt():
    """여섯 가지 번개를 옆으로 이어 붙인 한 장(칸마다 300x310). R 줄기 굵기, G 위에서부터 뻗어 나가는 순서, B 둘레의 빛"""
    n,w,h=6,300,310;o=np.zeros((h,n*w,4),np.uint8)
    for i in range(n):
        q=np.random.default_rng(40+i);core=np.zeros((h,w),np.float32);order=np.ones((h,w),np.float32)
        def path(a,b,rough):
            P=[np.array(a,float),np.array(b,float)];d=np.hypot(*(P[1]-P[0]))*rough
            while np.hypot(*(P[1]-P[0]))>5:
                N=[P[0]]
                for u,v in zip(P,P[1:]):t=v-u;m=(u+v)/2+np.array([-t[1],t[0]])/max(1e-6,np.hypot(*t))*q.normal(0,d)+np.array([q.normal(0,d*.25)]*2);N+=[m,v]
                P=N;d*=.56
            return P
        def draw(P,lv,o0,o1,depth):
            L=np.r_[0,np.cumsum([np.hypot(*(v-u)) for u,v in zip(P,P[1:])])];L=L/L[-1]
            for j,(u,v) in enumerate(zip(P,P[1:])):
                t=np.zeros((h,w),np.uint8);wd=2 if depth==0 else 1;cv2.line(t,(int(round(u[0])),int(round(u[1]))),(int(round(v[0])),int(round(v[1]))),1,wd);k=(t>0);f=lv*(1-.45*L[j]*(depth>0));order[k]=np.minimum(order[k],o0+(o1-o0)*L[j]);core[k]=np.maximum(core[k],f)
                if depth<3 and j>1 and q.random()<(.13,.11,.07)[depth]:
                    r=v-u;an=math.atan2(r[1],r[0])+q.choice([-1,1])*q.uniform(.35,.95);ln=(h*.42*(1-L[j]*.55))*q.uniform(.35,1.)*(.62**depth);e=v+np.array([math.cos(an),abs(math.sin(an))*.9+.15])*ln;oo=o0+(o1-o0)*L[j];draw(path(v,e,.10),lv*(.60,.62,.7)[depth],oo,min(1,oo+.35),depth+1)
        draw(path((150+q.uniform(-26,26),-6),(150+q.uniform(-44,44),h-(8 if i<4 else 70)),.085),1.,0.,1.,0)
        g=np.zeros((h,w),np.float32)
        for th,sg,a in ((.9,15.,.62),(.9,5.,.55),(.45,5.,.40),(.2,3.,.30)):d=cv2.distanceTransform((core<th).astype(np.uint8),cv2.DIST_L2,5);g=np.maximum(g,a*np.exp(-d/sg)) if sg!=5. else g+a*np.exp(-d/sg)*(1-g)
        order=cv2.erode(order,np.ones((9,9),np.uint8));o[:,i*w:(i+1)*w]=(np.dstack([core,order,np.clip(g,0,1),np.ones_like(g)])*255+.5).astype(np.uint8)
    save(o,'bolt.png')
if __name__=='__main__':
    import time
    for f in sys.argv[1:] or ['far','cloud1','cloud2','wall','weed','moon','giant','boat','glow','bolt']:t=time.time();globals()[f]();print('  %s %.1f초'%(f,time.time()-t),flush=True)
