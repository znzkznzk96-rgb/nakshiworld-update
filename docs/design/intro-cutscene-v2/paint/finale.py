# 5컷: 커다란 달을 등지고 선 두 실루엣. 하늘·먼 물가·앞 부두를 따로 그려 카메라가 올라갈 때 다르게 움직인다
from shore import *
HZ5,M5=452,(180,258,168)
def moon_big(x,y,seed=3):
    """화면을 채우는 달: 작은 구덩이와 밝은 줄기까지"""
    q=np.random.default_rng(seed);v=moon_tex(x,y,seed)+.07*(fbm(x,y,.045,.045,seed+9,3)-.5);d0=np.hypot(x,y)
    for i in range(150):
        a,k=q.uniform(0,6.283),math.sqrt(q.random())*.96;cx,cy=math.cos(a)*k,math.sin(a)*k;r=q.choice([.016,.024,.036,.055],p=[.45,.30,.17,.08])*q.uniform(.8,1.25);sq=math.sqrt(max(.12,1-k*k));u=((x-cx)*math.cos(a)+(y-cy)*math.sin(a))/sq;w=-(x-cx)*math.sin(a)+(y-cy)*math.cos(a);d=np.hypot(u,w)/r;m=d<2.6;lt=(-(x-cx)*.5-(y-cy)*.85)/r;v=v+np.where(m,.085*np.exp(-((d-1)/.30)**2)*(1+.8*np.clip(-lt,-1,1))-.085*sm(1.,.5,d)*(1+.9*np.clip(lt,-1,1)),0)
    for cx,cy,r,n,L in ((-.12,.68,.060,17,1.1),(-.33,-.02,.042,13,.42),(-.58,-.08,.030,9,.28),(.26,.40,.026,8,.24)):
        t=np.arctan2(y-cy,x-cx);d=np.hypot(x-cx,y-cy);v=v+.10*np.exp(-d/L*2.2)*(d>r)*(np.abs(((t*n/6.283+fbm(d,t,.2,.5,seed+30,2)*.7)%1)-.5)<.13+.10*np.exp(-d/L*3))+.10*np.exp(-((d/r-1)/.35)**2)
    return v*(1-.05*d0**3)
def sky5(h=700,oy=-30):
    """달이 아주 큰 밤하늘. 그림의 0줄 = 화면 -30줄"""
    w=360;Y,X=np.mgrid[0:h,0:w].astype(np.float32);Y+=oy;b=bayer(h,w);mx,my,mr=M5;d=np.hypot(X-mx,Y-my);t=np.clip(Y/HZ5,0,1);c=np.zeros((h,w,3),np.float32);st=[(0.,'050924'),(.4,'0c1640'),(.75,'1a2f6e'),(1.,'3a5cae')]
    for (a,ca),(b_,cb) in zip(st,st[1:]):m=(t>=a)&(t<=b_);c[m]=mixc(ca,cb,(t-a)/(b_-a))[m]
    g1=np.exp(-np.clip(d-mr,0,999)/26.);g2=np.exp(-np.clip(d-mr,0,999)/90.);c+=C('4f7ed8')*(np.floor(g1*7+b+.5)/7*.46+np.floor(g2*7+b+.5)/7*.22)[...,None];c=np.floor(np.clip(c,0,1)*26+b[...,None]*.9+.5)/26;q=np.random.default_rng(9)
    for i in range(170):
        x,y=int(q.integers(0,w)),int(q.integers(0,HZ5-60));k=q.random()
        if np.hypot(x-mx,y+oy-my)<mr*1.08:continue
        c[y,x]=np.maximum(c[y,x],C('dce8ff')*(.35+.65*q.random()))
        if k>.92:
            for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                if 0<=x+dx<w and 0<=y+dy<h:c[y+dy,x+dx]=np.maximum(c[y+dy,x+dx],C('8fb0f0')*.62)
    x,y=(X-mx)/mr,(Y-my)/mr;m=x*x+y*y<1;v=np.clip((moon_big(x,y)-.46)*1.50+.20,0,1);i=np.clip(np.floor(v*(len(MR)-1)+.5+b*.62),2,len(MR)-1).astype(int);c[m]=MR[i][m]
    wx=X+34*(fbm(X,Y,95,40,41,3)-.5)*2;wy=Y+13*(fbm(X,Y,75,30,42,3)-.5)*2;f=fbm(wx,wy,135,16,43,5,.55);H=f+.10*sm(150,330,Y)-.07*sm(120,20,np.abs(X-mx))*(Y<330);D=H-.60-.13*sm(1.02,.94,d/mr)*(1-.75*np.exp(-((Y-360)/34.)**2))-.10*sm(.80,.55,d/mr);gy,gx=np.gradient(cv2.GaussianBlur(H,(0,0),1.3));e=-(gx*(X-mx)+gy*(Y-my))/np.maximum(d,1)*26;ins=d<mr
    l=np.clip(.40+e*1.1+D*1.2+.22*ins,0,1);rp=np.stack([hx(p) for p in '14235a 243d7e 3d5ea4 6488c8 9dbce8 d4e6fb'.split()]);k=np.clip(np.floor(l*5.4+b*.8+.3),0,5).astype(int);on=(np.clip(D*13,0,1)*1.5+b*.9)>.5;c[on]=rp[k][on];return np.clip(c,0,1)
def far5():
    g=G(360,HZ5+4);sm_=village_line(g,HZ5,.52,7,(120,244));i2=shade(g,NI,fogmap=gaze(g.Y,HZ5-60,HZ5,C('142a68'),'2f549c'),jitter=.05,ka=.70);i2=(i2-g.E)*.80+g.E*1.1;c,a=shrink(i2[:HZ5*S],g.Z[:HZ5*S]>-9e5);c=ink(c,a,g.Z[:HZ5*S],step=6,a=.5,dk=.62);q=quant(np.clip(np.where(a[...,None],c,c[a].mean(0))+bayer(HZ5,360)[...,None]*.012,0,1),56);return np.dstack([(q*255+.5).astype(np.uint8),(a*255).astype(np.uint8)])
BK=Env((-.10,-.90,-.02),(.52,.66,1.0),(.085,.115,.25),(.05,.06,.13),'0a1230',steps=(.30,.50,.70,.90),tones=(0.,.18,.45,.85,1.1),rim='cfe2ff',rim_a=.75)
def pier(h=300):
    """달빛을 등진 부두와 물가 풀. 그림의 0줄 = 화면 400줄"""
    g=G(360,h);ex0,ex1,ey=128.,246.,70.;sx0,sx1,sy=58.,302.,312.;f=lambda t:(ex0+(sx0-ex0)*t,ex1+(sx1-ex1)*t,ey+(sy-ey)*t);ts=[0.];k=.026
    while ts[-1]<1:ts.append(ts[-1]+k);k*=1.085
    for i,(a,b) in enumerate(zip(ts,ts[1:])):
        x0,x1,y=f(a);X0,X1,Y=f(b);q=np.random.default_rng(i);j0,j1=q.uniform(-2.4,1.6),q.uniform(-1.6,2.4);r=g.poly([(x0+j0,y),(x1+j1,y),(X1+j1,Y-.9-a),(X0+j0,Y-.9-a)]);gr=grain(r.X,r.Y*2.2,i+3);A=C('9a7050')*q.uniform(.82,1.12)*(1-.30*sm(.58,.66,gr))[...,None];g.put(r,A,(0,-.95,.28),10+a*20,1-.35*np.clip((r.Y-Y+2.2)/2,0,1),line=.9)
    x0,x1,y=f(0);g.put(g.box(x0-1,y-.5,x1+1,y+.8),'c8a07a',(0,-1,.1),32,1,line=.6)
    P=[]
    for i,t in enumerate((0.,.20,.47,.86)):
        x0,x1,y=f(t);s=1+t*1.5
        for sd,x in ((-1,x0-3*s),(1,x1+3*s)):log(g,x,y-(17 if not(i==0 and sd<0) else 60)*(.9+.25*t),x,y+44*s,3.3*s,34+t*20,i*7+sd+9,'7a5640',line=1.);P.append((x,y,s))
    for a,b in ((0,2),(2,4),(4,6),(1,3),(3,5),(5,7)):x0,y0,s0=P[a];x1,y1,s1=P[b];rope(g,[(x0,y0-11*s0),(x1,y1-12*s1)],1.0*s0,40+a,'b89a78',sag=5.*s0)
    lx=ex0-3;log(g,lx-1,ey-50,lx+15,ey-50,1.4,40,77,'7a5640',line=.9,cap=False);lantern(g,lx+12,ey-46,13,46,on='ffc860');g.lit+= [(lx+12,ey-32,None,WARM*2.4,86),(lx+12,ey-32,60,C('ffd080')*1.2,34)]
    q=np.random.default_rng(3)
    for x0,x1,y,n_,h_ in ((-6,62,312,520,(24,86)),(300,366,312,420,(22,78)),(-6,34,304,160,(60,120)),(330,366,304,140,(56,112))):xs=q.uniform(x0,x1,n_);grass(g,xs,np.full(n_,float(y))-np.abs(xs-(x0 if x0<100 else x1))*0,60+q.uniform(0,6,n_),int(q.integers(999)),h_,('20444a','6a9a7a'),2.2,0.,.25,.8)
    reeds(g,2,48,310,62,9,16,(84,176),cols=('20444a','6a9a7a'));reeds(g,312,356,310,62,19,15,(74,164),cols=('20444a','6a9a7a'))
    im=shade(g,BK,jitter=.05,shadow_len=6,ka=.9);return out(im,g.Z>-9e5,96,Z=g.Z,step=4,a=.6,dk=.40),(lx+12,ey+368)
def leap():
    """튀어 오르는 물고기(오른쪽을 본다)"""
    g=G(40,24);F=Env((-.35,-.80,.48),(.86,.95,1.12),(.26,.34,.62),(.12,.16,.32),'000000',steps=(.10,.34,.58,.84),tones=(0.,.34,.66,.94,1.15),rim='ffffff',rim_a=.7)
    for p,c in (([(9,12),(1,4.5),(4.5,12),(1,19.5)],'5a78a8'),([(16,7),(21,2.2),(27,6.4)],'5a78a8'),([(18,17),(21,21.4),(25,17)],'5a78a8')):r=g.poly(p);g.put(r,C(c)*(.8+.4*(((r.X*.6+r.Y)%2.2)<1.1))[...,None],(0,-.2,1),0,1,line=1.)
    body(g,chain([(8,12,2.4),(15,11.6,5.2),(23,11.4,6.2),(31,11.8,4.8),(36.4,12.4,2.4)],9),2,lambda X,Y,h:np.where((Y>13.4)[...,None],C('d4e2f4'),np.where((((X*1.0+Y*.7)%3.)<.9)[...,None],C('5c7cae'),C('7c9ccc'))),1.,flat=.8,line=1.)
    r=g.box(29,8,34,13);d=np.hypot(r.X-32,r.Y-10.6);g.put(r.sub(d<1.7),'f4f8ff',(0,0,1),20,1);g.put(r.sub(d<.9),'0c1428',(0,0,1),21,1);im=shade(g,F,jitter=.03,shadow_len=6);return out(im,g.Z>-9e5,16,Z=g.Z,step=3,a=.6)
if __name__=='__main__':
    import time;t0=time.time();s=sky5();f=far5();p,L=pier();sk=(quant(s,72)*255+.5).astype(np.uint8);write(sk,'cut5/img/sky.png');write(f[380:],'cut5/img/far.png');b=Image.fromarray(np.dstack([sk[30:30+HZ5],np.full((HZ5,360),255,np.uint8)]));b.alpha_composite(Image.fromarray(f));b.convert('RGB').save(OUT/'cut5/img/back.png');write(p,'cut5/img/pier.png');write(leap(),'cut5/img/leap.png');print(L,'%.1f'%(time.time()-t0))
    c=Image.new('RGBA',(360,640),(16,40,100,255));c.alpha_composite(Image.fromarray(np.dstack([sk[30:670],np.full((640,360),255,np.uint8)])));c.alpha_composite(b,(0,0));c.paste((20,44,110,255),(0,452,360,640));c.alpha_composite(Image.fromarray(p),(0,400),(0,0,360,240));show([c],'/tmp/z/fin.png',2)
