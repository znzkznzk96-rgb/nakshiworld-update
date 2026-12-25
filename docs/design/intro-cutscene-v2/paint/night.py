# 4·5컷 밤 저수지: 하늘과 달, 먼 산, 숲, 불 켜진 마을. 물은 게임(water.gdshader)이 이 그림을 비춰 일렁이게 그린다
from base import *
from crag import *
from house import *
import reservoir as RV
from lake import moon_tex,moon_big,MR
NI=Env((.16,-.86,.48),(.40,.52,.88),(.17,.24,.54),(.11,.14,.28),'122a66',rim='b0d0ff',rim_a=.36)
WARM=C('ff9a40')
def bayer(h,w):return np.tile(B4,(h//4+1,w//4+1))[:h,:w]
def sky(w,h,hz,moon,seed=5,ox=0.,cl=1.,stars_=150):
    """밤하늘(도트 단위): 남색 그라데이션, 별, 달빛 받은 구름 띠, 달"""
    Y,X=np.mgrid[0:h,0:w].astype(np.float32);X+=ox;b=bayer(h,w);mx,my,mr=moon;d=np.hypot(X-mx,Y-my);t=np.clip(Y/hz,0,1)
    st=[(0.,'04061a'),(.35,'091030'),(.70,'12214f'),(1.,'243f78')];c=np.zeros((h,w,3),np.float32)
    for (a,ca),(b_,cb) in zip(st,st[1:]):m=(t>=a)&(t<=b_);c[m]=mixc(ca,cb,(t-a)/(b_-a))[m]
    gl=np.exp(-np.clip(d-mr,0,999)/(mr*.62));gl2=np.exp(-np.clip(d-mr,0,999)/(mr*2.3));c+=C('4a78d0')*(np.floor(gl*6+b+.5)/6*.42+np.floor(gl2*6+b+.5)/6*.20)[...,None];c=np.floor(np.clip(c,0,1)*26+b[...,None]*.9+.5)/26
    r=np.random.default_rng(seed)
    for i in range(stars_):
        x,y=int(r.integers(0,w)),int(hz*.86*r.random()**1.4);k=r.random()
        if np.hypot(x+ox-mx,y-my)<mr*1.35 or y>=h:continue
        q=.35+.65*r.random();c[y,x]=np.maximum(c[y,x],C('dce8ff')*q)
        if k>.93:
            for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                if 0<=x+dx<w and 0<=y+dy<h:c[y+dy,x+dx]=np.maximum(c[y+dy,x+dx],C('8fb0f0')*.62)
    # 달
    x,y=(X-mx)/mr,(Y-my)/mr;m=x*x+y*y<1;v=np.clip((moon_big(x,y)-.46)*1.50+.20,0,1);i=np.clip(np.floor(v*(len(MR)-1)+.5+b*.55),2,len(MR)-1).astype(int);c[m]=MR[i][m]
    # 구름: 옆으로 길게 찢어진 띠. 달 가까운 쪽 가장자리가 밝다
    if cl>0:
        wx=X+30*(fbm(X,Y,90,40,seed+20,3)-.5)*2;wy=Y+12*(fbm(X,Y,70,30,seed+21,3)-.5)*2+.10*(X-mx)*np.sign(X-mx)*0;f=fbm(wx,wy,120,17,seed+22,5,.55);band=sm(.0,.25,t)*sm(1.02,.55,t);H=f+.10*band-.02;D=H-(.60-.05*cl);D-=.16*sm(mr*1.25,mr*.7,d)
        gy,gx=np.gradient(cv2.GaussianBlur(H,(0,0),1.3));l2=np.maximum(d,1);e=-(gx*(X-mx)/l2+gy*(Y-my)/l2)*26;near=np.exp(-np.clip(d-mr,0,999)/110.);l=np.clip(.24+.30*near+e*(.30+.9*near)+D*1.1,0,1);rp=np.stack([hx(q) for q in '0d1740 16265a 243d7e 3d5ea4 6a8cc8 a6c4ec'.split()]);k=np.clip(np.floor(l*5.4+b*.8+.3),0,5).astype(int);a=np.clip(D*13,0,1);on=(a*1.5+b*.9)>.5;c[on]=rp[k][on]
    return np.clip(c,0,1)
def dwelling(g,x,y,w,seed,left,z,roof,wall_='8a6a50',fog=0.,k=1.,lit='ffc860',wins=2):
    h=w*.46;rh=w*.40;d=w*.36;house(g,x,y,w,d,h,rh,z,seed,wallc=wall_,roofc=roof,left=left,wins=wins,door=True,chim=.70 if seed%2 else .24,fog=fog,lit=lit,trim='c8b090',line=.5,basec='6a6a80',brick='8a5a44',worn='8a94b4',row=2.2)
    g.lit.append((x+w*.5,y-h*.30,None,WARM*.62*k,w*1.05));g.lit.append((x+w*.5,y+1.5,None,WARM*.55*k,w*.62))
    return (x+w*(.70 if seed%2 else .24)+(d*.62 if not left else -d*.62)*-1*0,y-h-rh*1.25)
def lamp(g,x,y,h,z,k=1.,R_=26):
    """기둥에 매단 등불"""
    body(g,[(x,y,.95,0,x,y-h,.8,0)],z,'4a3630',1.,line=.7);body(g,[(x-.4,y-h+.4,.6,0,x+h*.22,y-h+.4,.5,0)],z,'4a3630',1.,line=.7);lx,ly=x+h*.22,y-h+3.4;r=g.box(lx-3,ly-3.4,lx+3,ly+3.6);u,v=(r.X-lx)/1.9,(r.Y-ly)/2.5;g.put(r.sub((np.abs(u)<1)&(np.abs(v)<1)),'000000',(0,0,1),z+2,1,emis=mixc('fff4c0','ffa038',np.clip(np.hypot(u,v),0,1)).astype(np.float32),line=.5);g.put(g.box(lx-2.4,ly-3.6,lx+2.4,ly-2.4),'3a2a28',(0,-.5,.8),z+3,1,line=.4);g.lit.append((lx,ly,None,WARM*1.0*k,R_));return lx,ly
def biglamp(g,x,y,h,s,z,k=1.,R_=80):
    """가까운 길가의 등불: 나무 기둥에 매단 등"""
    log(g,x,y-h,x,y,2.1,z,int(x)+5,'7a5a44',line=.9);log(g,x-3,y-h+4,x+h*.24,y-h+4,1.3,z+1,int(x)+6,'7a5a44',line=.9,cap=False);lx=x+h*.20;lantern(g,lx,y-h+7,s,z+4,on='ffc860');cy=y-h+7+s*1.1;g.lit.append((lx,cy,None,WARM*1.35*k,R_));g.lit.append((lx,cy,z+8,C('ffd080')*.9*k,R_*.36));return lx,cy
def bank_(g,x0,x1,top,hz,z,seed,fog=0.):
    """마을 앞 땅: 풀과 흙. top(x)=윗선"""
    r=g.box(x0,min(top(x0),top(x1),top((x0+x1)/2))-14,x1,hz+3);t=top(r.X)+2.4*(fbm(r.X,r.X*0,9,1,seed,2)-.5);m=r.Y>t;f=fbm(r.X,r.Y,5,2.4,seed+1,3);A=mixc('41603e','6d8a48',sm(.38,.66,f));A=np.where((r.Y>hz-2.2+1.2*(fbm(r.X,r.X*0,5,1,seed+2,2)-.5))[...,None],C('5a4c44'),A);g.put(r.sub(m),A,((f-.5)*.6,-.72,.62),z,1,fog,line=.6);q=np.random.default_rng(seed);n=int((x1-x0)*2.2);xs=q.uniform(x0,x1,n);ys=top(xs)+q.uniform(0,1,n)**1.3*(hz-top(xs));grass(g,xs,ys+.6,np.full(n,z+1.)+ (ys-hz)*.05,seed+3,(1.4,3.6),('2f5a36','8aa848'),1.,fog)
def village_line(g,hz,sc=1.,seed=3,gap=(128,236),far=True):
    """물가 마을 한 줄: 가운데는 트이고 양쪽에 숲과 집"""
    q=np.random.default_rng(seed);W=360;mid=(gap[0]+gap[1])/2;hf=(gap[1]-gap[0])/2
    side=lambda x:np.clip((np.abs(x-mid)-hf)/(W/2-hf+20),0,1)
    if far:
        for x in np.arange(-6,368,4.6*max(sc,.6)):x=x+q.uniform(-1.5,1.5);h=(20+22*side(x)+q.uniform(-5,8))*sc;conifer(g,x,hz-1.5*sc,h,h*.36,int(q.integers(1e6)),-900+q.uniform(0,4),('173d50','28586a','4a7a80'),fog=.40)
    for x in np.arange(-10,372,7.*max(sc,.6)):
        x=x+q.uniform(-3,3);s_=side(x)
        if s_<=.02:continue
        h=(40+92*s_**.9+q.uniform(-10,20))*sc;conifer(g,x,hz-(4+8*s_)*sc,h,h*.35,int(q.integers(1e6)),-600+q.uniform(0,20),('12343e','235250','4a7a64'),fog=.12)
    top=lambda x:hz-(3.+9.*side(np.asarray(x,float)))*sc
    bank_(g,-2,gap[0]+16*sc,top,hz,-300,seed+1);bank_(g,gap[1]-16*sc,362,top,hz,-300,seed+2);smoke=[]
    H=[(4,2,34,1,0,'8a4a3a'),(46,-3,28,2,0,'5a6a80'),(82,1,30,3,0,'7a5636'),(-20,8,30,8,0,'6e6a7c'),(253,1,31,4,1,'7a5636'),(291,-3,27,5,1,'6e6a7c'),(322,3,34,6,1,'8a4a3a'),(112,-1,17,9,0,'6e6a7c'),(233,-2,17,10,1,'5a6a80')]
    for i,(x,dy,w,s,rt,rc) in enumerate(H):
        x=(x-180)*(1 if sc>.9 else (.98))+180;w=w*sc;y=float(top(x+w/2))+(2.5-dy*.5)*sc;smoke.append(dwelling(g,x,y,w,s,not rt,-200+dy*2,rc,('8a6a50','96785a','7a5c4a')[s%3]))
        skirt(g,x-3,x+w+3,y+1.4,-190+dy*2,s*7+1,cols=('274c38','4a7044','86a050'),big=.8*sc)
    for x,h in ((40,13),(76,12),(126,11),(246,11),(284,12),(318,13)):lamp(g,x,float(top(x))+4*sc,h*sc,-150,1.,24*sc)
    for x in (22,62,104,262,300,344):y=float(top(x))+2;k=q.uniform(5,8)*sc;crown(g,[(x,y-k*.4,k*.8,2.),(x+k*.7,y-k*.25,k*.6,3.),(x-k*.6,y-k*.2,k*.55,2.6)],int(q.integers(1e6)),-140,('244a38','44703f','86a24c'),(1.5,1.),1.,0.,.35)
    # 나루와 배
    for x0,x1 in ((104,140),(222,254)):
        for i in range(int((x1-x0)/3)):plank(g,(x0+i*3,hz-1.8*sc),(2.7,0),(0,1.6*sc),(0,-.7,.7),-100,'8a6a4c',i,line=.6)
        for x in np.arange(x0+2,x1,8):body(g,[(x,hz-3*sc,.8,0,x,hz+2.5,.8,0)],-98,'6a4c38',1.,line=.7)
    boat(g,88*1.,hz+1.2,19*sc+4,-90,3,'8a5236');boat(g,268,hz+1.4,20*sc+4,-90,4,'7a4a34','8a4a3a',flip=True);boat(g,152,hz+.6,13*sc+3,-91,5,'7a5a40','6a7a8a')
    return smoke
def hills_(g2,hz):
    """게임의 첫 낚시터와 같은 먼 산"""
    RV.HZ=hz;RV.hills(g2)
def far_plate(hz,moon,sc=1.,seed=3,gap=(128,236),mts=True,k=130,cl=1.,H=None):
    H=H or hz;s=sky(360,H,hz,moon,seed+2,cl=cl);la=np.zeros((H,360),bool);im=s.copy()
    if mts:
        T_=230;g2=G(540,T_+4);hills_(g2,T_);m=shade(g2,NI,fogmap=gaze(g2.Y,T_-190,T_,C('0f2054'),'2a4c94'),jitter=.06);sl=(slice(0,T_*S),slice(90*S,450*S));mh=int(118*sc)      # 봉우리를 낮게 눌러 달을 가리지 않게
        c=cv2.resize(m[sl],(360*S,mh*S),interpolation=cv2.INTER_AREA);a_=cv2.resize((g2.Z[sl]>-9e5).astype(np.float32),(360*S,mh*S),interpolation=cv2.INTER_AREA)>.5;c,a=shrink(c,a_);c=c*.50+C('0c1a44')*.34;b=bayer(*a.shape);c=np.floor(np.clip(c,0,1)*24+b[...,None]*.7+.5)/24;y0=hz-mh;e=min(H,hz);q=im[y0:e];q[a[:e-y0]]=c[:e-y0][a[:e-y0]]
    g=G(360,hz+4);sm_=village_line(g,hz,sc,seed,gap);i2=shade(g,NI,fogmap=gaze(g.Y,hz-120,hz,C('10214f'),'264580'),jitter=.05,ka=.70);c,a=shrink(i2[:H*S],g.Z[:H*S]>-9e5);c=ink(c,a,g.Z[:H*S],step=6,a=.5,dk=.62);im=np.where(a[...,None],c,im);q=quant(np.clip(im+bayer(H,360)[...,None]*.012,0,1),k);return (q*255+.5).astype(np.uint8),sm_
def halo(n=121):
    """등불 둘레에 번지는 빛(점으로 끊은 둥근 빛). 게임에서 더하기로 겹친다"""
    Y,X=np.mgrid[0:n,0:n].astype(np.float32);d=np.hypot(X-n//2,Y-n//2)/(n/2);v=np.clip(1-d,0,1)**2.1;v=np.floor(v*9+bayer(n,n)*.95+.5)/9;return np.dstack([np.full((n,n),255,np.uint8),np.full((n,n),158,np.uint8),np.full((n,n),70,np.uint8),(np.clip(v*.62,0,1)*255).astype(np.uint8)])
if __name__=='__main__':
    import time;t=time.time();a,sm_=far_plate(300,(182,90,54),cl=.5);print('%.1f'%(time.time()-t),sm_);f=lambda q:np.dstack([q,np.full(q.shape[:2],255,np.uint8)]);write(a,'cut4/img/far_a.png');write(halo(),'cut4/img/halo.png');show([f(a),Image.open(HERE.parents[1]/'intro-cutscene/cut4/proj/img/eye.png').convert('RGBA').crop((0,0,360,300))],'/tmp/z/far.png',2)
