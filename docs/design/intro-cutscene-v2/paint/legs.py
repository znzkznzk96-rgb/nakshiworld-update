# 내려다본 두 다리와 작업화. 2컷 타일 바닥, 3컷 깨지는 바닥, 4컷 물가에서 같이 쓴다
from base import *
LEG=Env((-.42,-.60,.66),(1.0,.97,.90),(.60,.64,.74),(.46,.36,.32),'000000',steps=(.14,.34,.58,.88),tones=(0.,.38,.70,.94,1.12),rim='ffe9c8',rim_a=.16)
def boot(g,ax,ay,ang,sd,k=1.,z=0):
    """작업화 한 짝. (ax,ay)=발목, ang=발끝 방향, sd=바깥쪽(+1 오른발)"""
    ca,sa=math.cos(ang),math.sin(ang);P=lambda u,v:(ax+(u*ca-v*sa)*k,ay+(u*sa+v*ca)*k);q=lambda L:[(*P(u,v),r*k)+tuple(e) for u,v,r,*e in L];uv=lambda X,Y:(((X-ax)*ca+(Y-ay)*sa)/k,(-(X-ax)*sa+(Y-ay)*ca)/k)
    body(g,chain(q([(-20,0,20.5),(4,sd*.5,19.5),(40,sd*2.5,21),(70,sd*3.5,21.6),(86.5,sd*2.0,18.2)]),9),z,lambda X,Y,h:mixc('2c2226','1c1518',(np.abs(uv(X,Y)[0]/6.%1-.5)<.16)*1.),2.,flat=.6)                       # 밑창
    def leather(X,Y,h):
        u,v=uv(X,Y);n=fbm(u,v,12,12,5,3);A=mixc('5f3824','452819',sm(.35,.70,n));sc=fbm(u*.3+v,u-v*.3,3.,14,8,2);A=np.where((sc>.70)[...,None],A*1.16,A);cap=u>65-.030*v*v;A=np.where(cap[...,None],A*1.06,A);return np.where((np.abs(u-65+.030*v*v)<1.1)[...,None],C('2c1610'),A)
    def wr(X,Y,h):u,v=uv(X,Y);return sum(a*np.exp(-((u-c+.02*v*v)/1.7)**2) for c,a in ((49,-1.1),(42,-.9),(34,-.7)))*(np.abs(v)>6)
    body(g,chain(q([(-21,0,18.6,2),(4,sd*.5,17.8,2),(38,sd*2.4,18.4,1),(66,sd*3.5,19.8,2.5),(84.5,sd*2.0,17.2,1)]),9),z+3,leather,2.,wr,flat=.66)
    body(g,chain(q([(-12,0,17,20),(2,0,17,16)])),z+14,mixc if False else (lambda X,Y,h:mixc('4c2c1c','391f14',fbm(X,Y,8,8,6,3))),2.,flat=.7)                                                                   # 발목을 감싼 가죽
    r=g.box(ax-110*k,ay-110*k,ax+110*k,ay+110*k);u,v=uv(r.X,r.Y);v=v-sd*(.5+u*.045)
    st=(np.abs(u-68.2+.030*v*v)<.45)&(np.floor(v/1.7)%2==0)&(np.abs(v)<18);g.tint(r.sub(st&(np.abs(v)<17)),'b98a58',.85)                                                                                                  # 박음질
    hl=np.hypot((u-88)/6.,(v*ca*1.+4.5)/5.);g.tint(r.sub(hl<1),'b07f58',.38);g.tint(r.sub(hl<.5),'d3a67c',.35)
    t=r.sub((u>2)&(u<50)&(np.abs(v)<6.4-.05*np.clip(u-30,0,30)));g.put(t,mixc('4a2a1b','371d12',fbm(u,v,5,5,12,2)),(0,0,1),z+24,1,line=1.)                                                                                 # 혀
    for i,c in enumerate((8,17,26,35,44)):
        for s in (-1,1):
            e=np.hypot(u-c,v-s*8.4);g.put(r.sub(e<2.1),'d8c9a0',((u-c)/3,(v-s*8.4)/3,.8),z+25,1);g.put(r.sub(e<.9),'2a1a14',(0,0,1),z+25.2,1)
        if i<4:
            for s in (-1,1):
                a=np.clip((u-c)/9.,0,1);d=np.abs(v-s*8.4*(1-2*a))*.73;g.put(r.sub((d<1.25)&(u>c)&(u<c+9)),mixc('d8c49a','a98a5c',sm(0,1.2,d)),(0,0,1),z+27+(s>0)*.5,1,line=.9)
        g.put(r.sub((np.abs(u-c)<1.2)&(np.abs(v)<8.2)),'cdb588',(0,0,1),z+26,1,line=.9)
    for s in (-1,1):       # 매듭
        body(g,chain(q([(6,0,1.5),(2,s*7,1.4),(8,s*12,1.4),(11,s*7,1.3),(7,s*1,1.3)])),z+29,'d2bb8d',1.,line=.9);body(g,chain(q([(5,s*1,1.4),(-2,s*5,1.2),(-3,s*11,1.1)])),z+28,'c2a878',1.,line=.9)
TR=('3d3133','2b2224')
def leg(g,p,z,seed,L):
    """바지 다리. p=[(x,y,반폭,앞뒤)…] 발목 → 무릎. 발목 쪽 끝은 접어 박은 단"""
    d=np.array(p[1][:2],float)-p[0][:2];d/=np.hypot(*d);R0_=p[0][2]+1.5;t=lambda X,Y:(X-p[0][0])*d[0]+(Y-p[0][1])*d[1];sd=lambda X,Y:-(X-p[0][0])*d[1]+(Y-p[0][1])*d[0]
    e=lambda X,Y:t(X,Y)+7.5*np.sqrt(np.clip(1-(sd(X,Y)/R0_)**2,0,1));ff=folds(L)
    q=[(p[0][0]-d[0]*16,p[0][1]-d[1]*16,p[0][2],p[0][3])]+list(p)
    body(g,chain(q,14),z,lambda X,Y,h:np.where((e(X,Y)<5.4)[...,None],mixc(*TR,.15*np.ones_like(X)),cloth_c(*TR,seed)(X,Y,h)),2.,lambda X,Y,D:ff(X,Y,D)-1.4*np.exp(-((e(X,Y)-5.6)/.9)**2),flat=.62,cut=lambda X,Y:e(X,Y)>0)
    r=g.box(p[0][0]-40,p[0][1]-40,p[0][0]+40,p[0][1]+40);g.tint(r.sub((np.abs(e(r.X,r.Y)-3.9)<.5)&(np.floor(sd(r.X,r.Y)/1.8)%2==0)&(np.abs(sd(r.X,r.Y))<R0_-2)),'8a7270',.7)
    for x0,y0,x1,y1,w,a in L:
        if w>3.4:stroke(g,[(x0,y0),((x0+x1)/2-(y1-y0)*.07,(y0+y1)/2+(x1-x0)*.07),(x1,y1)],1.3,'1d1518',0,.5)
def legs(g):
    """왼다리·오른다리. 화면 아래로 갈수록 눈에 가깝다"""
    boot(g,143,424,math.radians(-112),-1,1.0);boot(g,221,438,math.radians(-70),1,1.0)
    leg(g,[(150,426,24,22),(139,450,29,24),(116,494,38,30),(74,566,50,38),(26,668,64,48)],14,41,[(126,436,170,452,3.6,5.),(108,462,152,466,5.,4.6),(132,482,160,470,4.4,4.4),(88,520,120,512,5.4,4.),(66,566,104,574,7.,4.),(48,616,110,640,8.,4.)])
    leg(g,[(214,440,24,22),(225,464,29,24),(247,506,38,30),(289,574,50,38),(338,672,64,48)],14,42,[(194,466,238,450,3.6,5.),(212,480,256,476,5.,4.6),(204,484,232,496,4.4,4.4),(244,526,276,534,5.4,4.),(260,588,298,580,7.,4.),(254,654,316,630,8.,4.)])
AX=(((150,426),(139,450),(116,494),(74,566),(26,668)),((214,440),(225,464),(247,506),(289,574),(338,672)))
def height(a,w=360,h=640):
    """다리 높이 지도: 작업화 밑창 0 → 바짓단 .16 → 무릎 1. 물이 차오르는 선을 다리 둘레를 따라 둥글게 긋는 데 쓴다"""
    Y,X=np.mgrid[0:h,0:w].astype(np.float32);X+=.5;Y+=.5;H=np.full((h,w),9.,np.float32);D=np.full((h,w),1e9,np.float32)
    for ax in AX:
        p=np.array(spline(np.array(ax,float),12));l=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]
        for (x0,y0),(x1,y1),l0 in zip(p[:-1],p[1:],l):
            dx,dy=x1-x0,y1-y0;L=math.hypot(dx,dy);t=((X-x0)*dx+(Y-y0)*dy)/L;sd=np.abs(-(X-x0)*dy+(Y-y0)*dx)/L;R0=24+.115*(l0);tc=t+R0*.33*np.sqrt(np.clip(1-(sd/R0)**2,0,1));d=np.hypot(X-x0-dx*np.clip(t/L,0,1),Y-y0-dy*np.clip(t/L,0,1));m=d<D;D=np.where(m,d,D);H=np.where(m,.16+.84*np.clip((l0+tc)/l[-1],-.2,1),H)
    ds=cv2.distanceTransform(np.pad((a>0).astype(np.uint8),1),cv2.DIST_L2,5)[1:-1,1:-1]
    for x0,y0,an,hem in ((143,424,-112,AX[0][0]),(221,438,-70,AX[1][0])):      # 작업화: 발등이 발끝보다 높다
        ca,sa=math.cos(math.radians(an)),math.sin(math.radians(an));u=(X-x0)*ca+(Y-y0)*sa;v=-(X-x0)*sa+(Y-y0)*ca;m=(np.abs(v)<27)&(u>-4)&(H<.20);H=np.where(m,np.clip((.030+.125*np.clip(1-(u-4+.02*v*v)/98,0,1))*np.clip(ds/3.5,.3,1),0,.158),H)
    return np.where(a>0,np.clip(H,0,1),1)
def layer(w=360,h=640):
    g=G(w,h);legs(g);im=shade(g,LEG,shadow_len=26,jitter=.03);return out(im,g.Z>-9e5,64,Z=g.Z),g
if __name__=='__main__':
    im,g=layer();write(im,'cut2/img/legs.png');show([im,Image.open(HERE.parents[3]/'game/art/intro/cut2/img/plate.png').convert('RGBA')],'/tmp/z/legs.png',2,bg=(190,214,206))
