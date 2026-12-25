# 절벽, 돌기둥 산, 하늘 섬, 늘어진 이끼, 소나무, 돌계단
from props import *
def wobble(r,seed,a=3.,s=9.):
    """잘라낸 자국이 없게 마스크 가장자리를 흔든다"""
    h,w=r.m.shape;j,i=np.mgrid[0:h,0:w].astype(np.float32);dx,dy=(fbm(r.X,r.Y,s,s,seed,3)-.5)*2*a*S,(fbm(r.X,r.Y,s,s,seed+1,3)-.5)*2*a*S;r.m=cv2.remap(r.m.astype(np.uint8)*255,i+dx,j+dy,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)>127;return r
def stone_tex(X,Y,seed,big,tilt=.75,warm=None,alb='8a94b4',dark='3c4668',moss=0.,mossc=('3a6e2a','8cb03a'),stain=.35,sub=.40,ck=1.):
    """바윗결: 큰 덩이 → 잔면 → 금. 돌려주는 값: 색, 면 방향, 틈, 높이, 이끼"""
    a,b=big;wx,wy=(fbm(X,Y,a*.55,b*.5,seed+1,2)-.5)*a*.55,(fbm(X,Y,a*.5,b*.55,seed+2,2)-.5)*b*.45;f1,ed,c,cx,cy,ex,ey=wor(X+wx,Y+wy,a,b,seed);ed=ed*min(a,b);u,v=(X+wx-cx)/a,(Y+wy-cy)/b
    g1,e2,c2,_,_,ex2,ey2=wor(X+wy*.5,Y+wx*.5,max(3.,a*sub),max(3.2,b*sub),seed+3);e2=e2*max(3.,a*sub);bv=1-sm(0,1.8,ed);b2=(1-sm(0,.9,e2))*(h01(c2,3)>.45)
    n=(u*1.25+(h01(c,1)-.5)*tilt+(h01(c2,1)-.5)*tilt*.75+ex*bv*.6+ex2*b2*.35,v*1.05-.10+(h01(c,2)-.5)*tilt+(h01(c2,2)-.5)*tilt*.75+ey*bv*.6+ey2*b2*.35,.82)
    w=.10+1.25*fbm(X,Y,9,12,seed+4,2);k=(1-sm(w*.5,w*1.2+.1,ed))*ck;k=np.maximum(k,(1-sm(.12,.55,e2))*(h01(c2,5)>.62)*.55)
    q=np.clip(.40+(h01(c,4)-.5)*.55+(h01(c2,4)-.5)*.40+(fbm(X,Y,8,9,seed+5,3)-.5)*1.1,0,1);A=mixc(alb,dark,q);A=A*(1-(fbm(X,Y,1.5,1.4,seed+6,1)>.80)*.14)[...,None]
    if warm:t=sm(.54,.74,fbm(X,Y,13,9,seed+7,3))*.45;A=A*(1-t[...,None])+C(warm)*t[...,None]
    if stain:t=sm(.56,.72,fbm(X,Y,2.6,30,seed+8,3))*stain;A=A*(1-t[...,None])+C(dark)*.55*t[...,None]
    th=0.
    if moss:m=(-v*.85+(fbm(X,Y,4.5,3.6,seed+9,3)-.5)*1.7+(fbm(X,Y,30,24,seed+10,2)-.5)*1.1)>(.92-moss);A=np.where(m[...,None],mixc(mossc[0],mossc[1],np.clip(.55-v*.6+(fbm(X,Y,2.1,1.8,seed+11,2)-.5)*1.,0,1)),A);k=k*np.where(m,.35,1);th=m*.35
    return A,n,k,(1-np.clip(f1,0,1))*min(a,b)*.22,th
def glow_crack(g,r,k,seed,on,col='58e4ff',size=(30.,22.),cut=.47):
    """바위 틈 가운데 몇 줄기만 속에서 빛난다. k=stone_tex가 준 틈. 바위 밖으로 나가지 않는다"""
    b=(slice(r.y0,r.y1),slice(r.x0,r.x1));q=np.clip((k-.45)/.35,0,1)*sm(cut,cut+.05,fbm(r.X,r.Y,*size,seed+70,2))*(r.m&(g.O[b]<.9)&(g.O[b]>0));m=q>.02;q=q[...,None];g.A[b]=g.A[b]*(1-q)+C(col)*.6*q;g.E[b]+=C(col)*q*on;g.O[b][m]=np.maximum(g.O[b][m],q[...,0][m]);return q[...,0]
def cliff(g,p,z,seed,big=(30.,38.),fog=0.,line=1.,rough=3.,shade_=None,glow=None,**kw):
    r=g.poly(p)
    if r is None:return
    wobble(r,seed+90,rough);A,n,k,h,th=stone_tex(r.X,r.Y,seed,big,**kw);oc=1-.80*k
    if shade_ is not None:oc=oc*shade_(r.X,r.Y)
    g.put(r,A,n,z+h,oc,fog,line=line,thin=th);glow is None or glow_crack(g,r,k,seed,glow)
def drape(g,pts,z,seed,R=(3.5,7.),drip=.55,cols=('1f5a34','4c8a2c','a4c040'),leaf=(2.2,1.45),fog=0.,line=.45,long=1.,step=.75):
    """바위 턱에 얹혀 아래로 늘어진 이끼와 풀"""
    r=np.random.default_rng(seed);p=np.array(pts,float);l=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))];cl=[];s=0.
    while s<l[-1]:
        x,y=np.interp(s,l,p[:,0]),np.interp(s,l,p[:,1]);rr=r.uniform(*R);cl.append((x+r.normal(0,1.),y+r.normal(0,1.),rr,r.uniform(0,2),r.uniform(-.2,.4),-.55))
        if r.random()<drip:
            n=int(r.uniform(2,7)*long);q=rr*.75
            for i in range(n):cl.append((x+math.sin(i*.9+s)*1.2,y+rr*.5+i*q*.95,max(1.2,q*(1-i/(n+1))),2.2+i*.12,r.uniform(-.2,.4),.10))
        s+=rr*step*r.uniform(.8,1.3)
    crown(g,cl,seed+1,z,cols,leaf,1.,fog,line,.4,.9,.86)
def vine(g,x,y,n,z,seed,cols=('1f5a34','4c8a2c','a4c040'),fog=0.,s=1.):
    """가는 덩굴 한 가닥"""
    r=np.random.default_rng(seed);xs=x+np.cumsum(r.normal(0,.5,n));ys=y+np.arange(n)*2.6*s;t=tube(g,[(a,b,.35) for a,b in zip(xs,ys)],2) if n>2 else None
    if t:g.put(t[0],'3a5a2c',round_n(t[2],t[3],t[4]),z,1,fog)
    k=r.random(n)[:,None];col=np.where(k<.5,C(cols[1]),np.where(k<.8,C(cols[0]),C(cols[2])));sd=np.where(np.arange(n)%2,1,-1);dabs(g,np.c_[xs+sd*1.3*s,ys,np.full(n,1.7*s),np.full(n,1.05*s),np.where(sd>0,.6,math.pi-.6),sd*.4,np.full(n,-.4),np.full(n,.8),col,np.full(n,z+.5),np.ones(n),np.full(n,fog),np.full(n,.3),np.full(n,.4),np.full(n,.4)])
def daisy(g,x,y,z,s=1.,seed=0,fog=0.):
    r=np.random.default_rng(seed);a=np.arange(8)*math.pi/4+r.uniform(0,1);n=8;dabs(g,np.c_[x+np.cos(a)*1.7*s,y+np.sin(a)*1.45*s,np.full(n,1.5*s),np.full(n,.85*s),a,np.cos(a)*.4,np.sin(a)*.4-.3,np.ones(n),np.tile(C('ffffff'),(n,1)),np.full(n,z),np.ones(n),np.full(n,fog),np.full(n,.5),np.full(n,.3),np.full(n,.2)]);q=g.box(x-3*s,y-3*s,x+3*s,y+3*s);q is None or g.put(q.sub(np.hypot(q.X-x,q.Y-y)<1.15*s),'ffc83a',((q.X-x)/2,(q.Y-y)/2-.3,.8),z+.5,1,fog)
def karst(g,x,y1,w,h,z,fog,seed,alb='a8b0b8',dark='5a6a88',warm='e0c8a8',lean=0.,cols=('2a6a50','5c9a40','b0cc50'),veg=1.,top=True):
    """안개 속에 솟은 돌기둥 산"""
    R=np.random.default_rng(seed);y0=y1-h;r=g.box(x-w-8,y0-6,x+w+8,y1+1)
    if r is None:return
    t=np.clip((r.Y-y0)/h,0,1);n1=lambda k,s:fbm(r.Y,r.Y*0,s,1,seed+k,3)-.5
    st=np.floor(t*7+n1(9,60)*2)/7;c=x+lean*(1-t)*w+n1(1,48)*w*.42;hl=w*.5*(.66+.42*t+n1(2,22)*.55+n1(3,7)*.16+st*.10);hr=w*.5*(.66+.42*t+n1(4,20)*.55+n1(5,6)*.16+st*.10);dx=r.X-c;u=np.where(dx<0,dx/hl,dx/hr);tp=y0+w*.16*np.abs(u)**2.4+(fbm(r.X,r.X*0,7,1,seed+6,2)-.5)*w*.12;m=(np.abs(u)<1)&(r.Y>tp)
    wp=(fbm(r.X,r.Y,12,30,seed+7,2)-.5)*9;q=max(3.,w*.085);v=fbm(r.X+wp,r.Y,q,46,seed+8,3);gx=np.gradient(v,axis=1)*S*q*3.0;hz=fbm(r.X+wp*2,r.Y+u*3,w*.42,9,seed+10,3);gy=np.gradient(hz,axis=0)*S*9*1.1;ck=sm(.36,.28,v)*.8;lg=sm(.62,.66,hz)*(1-sm(.66,.70,hz))*(fbm(r.X,r.Y,9,20,seed+17,2)>.5);a=mixc(alb,dark,np.clip(.42+(.5-v)*1.6+(fbm(r.X,r.Y,16,22,seed+11,3)-.5)*.9,0,1));k=sm(.52,.70,fbm(r.X,r.Y,20,34,seed+12,3))*.5;a=a*(1-k[...,None])+C(warm)*k[...,None];a=a*(1-lg[...,None]*.25)
    mo=(fbm(r.X,r.Y,13,9,seed+13,3)+.10*(1-t)-np.abs(gy)*.05)>.64;a=np.where(mo[...,None],mixc(cols[0],cols[1],fbm(r.X,r.Y,2.4,2.2,seed+14,2)),a)
    g.put(r.sub(m),a,(u*1.05-gx*.55,-.10+gy*.5-lg*.5,np.sqrt(np.clip(1-u*u*.85,0,1))*.8+.2),z+np.sqrt(np.clip(1-u*u,0,1))*w*.14,1-.62*ck,fog,line=.3)
    def edge(yy,s):
        j=min(r.m.shape[0]-1,max(0,int((yy-r.Y[0,0])*S)));row=np.nonzero(m[j])[0];return None if len(row)==0 else float(r.X[j,row[-1 if s>0 else 0]])
    if top:
        L_,R_=edge(y0+w*.10+3,-1) or x-w*.3,edge(y0+w*.10+3,1) or x+w*.3;xs=np.arange(L_+2,R_-1,max(2.6,w*.07))
        cl=[(a+R.normal(0,1),y0+w*.05+R.uniform(-2,3)+abs(a-x)/w*w*.10,R.uniform(.07,.12)*w+1.4,R.uniform(1,4),R.uniform(-.3,.3),-.5) for a in xs];crown(g,cl,seed+15,z+w*.10,cols,(1.5,1.),1.,fog,.2)
        for a in xs[::2]:
            H=R.uniform(.16,.34)*w+4;(conifer if R.random()<.5 else tree)(g,a+R.normal(0,1.5),y0+w*.06+2,H,H*R.uniform(.45,.75),int(R.integers(1e6)),z+w*.10+R.uniform(0,3),cols,fog=fog)
        drape(g,[(L_-1,y0+w*.14+3),(x,y0+w*.08+3),(R_+1,y0+w*.14+3)],z+w*.13,seed+16,(w*.035+1.2,w*.06+1.8),.55,cols,(1.5,1.),fog,.2,1.3)
    for i in range(int(5*veg+h/46*veg)):   # 턱마다 붙은 나무
        yy=y0+h*R.uniform(.16,.93);s=R.choice([-1,1]);e=edge(yy,s)
        if e is None:continue
        a=e-s*R.uniform(0,w*.30);b=R.uniform(.05,.10)*w+1.8;drape(g,[(a-b*1.5,yy),(a+b*1.5,yy)],z+w*.15,int(R.integers(1e6)),(b*.7,b*1.15),.5,cols,(1.5,1.),fog,.2,.8)
        if R.random()<.4:H=b*R.uniform(2.4,4.);conifer(g,a,yy+1,H,H*.55,int(R.integers(1e6)),z+w*.16,cols,fog=fog)
def isle(g,x,y,w,d,z,fog,seed,cols=('1f5a3a','4c8a30','a8c444'),alb='9aa0b0',dark='424c70',warm='d8b898',vines=1.,glow=None):
    """하늘에 뜬 섬. y=윗면, d=밑으로 늘어진 깊이. 돌려주는 값: 밑면 깊이 함수"""
    R=np.random.default_rng(seed);r=g.box(x-w*.56,y-4,x+w*.56,y+d*1.5+4)
    if r is None:return
    pf=lambda X:y+d*np.clip(1-np.abs((X-x)/(w*.5))**1.7,0,1)**.8*(.72+.55*fbm(np.asarray(X,np.float32),np.asarray(X,np.float32)*0,w*.10,1,seed+1,2))+d*.42*np.clip(fbm(np.asarray(X,np.float32),np.asarray(X,np.float32)*0,max(3.,w*.035),1,seed+2,2)-.50,0,1)*2*np.clip(1-np.abs((X-x)/(w*.5))**2,0,1)
    b=pf(r.X);u=(r.X-x)/(w*.5);v=np.clip((r.Y-y)/np.maximum(4,b-y),0,1);m=(r.Y>y-1+(fbm(r.X,r.X*0,9,1,seed+3,2)-.5)*3)&(r.Y<b)&(np.abs(u)<1);bg=max(6.,w*.105);A,n,k,h,th=stone_tex(r.X,r.Y,seed+5,(bg,bg*1.5),.7,warm,alb,dark,.22,(cols[0],cols[1]),.25);g.put(r.sub(m),A,(n[0]*.8+u*.75,n[1]*.8+v*.75-.15,n[2]),z+h+np.sqrt(np.clip(1-u*u,0,1))*6,(1-.78*k)*(1-.38*v),fog,line=.8*(1-fog));glow is None or glow_crack(g,r.sub(m),k,seed,glow,size=(w*.22,w*.18),cut=.46)
    xs=np.linspace(x-w*.47,x+w*.47,int(w/5)+3);q=min(1.,.30+w/90.);drape(g,[(a,y+1+abs(a-x)/w*4) for a in xs],z+8,seed+7,(q*3.+.4,q*5.4+.4),.50*q,cols,(1.9*max(.62,q),1.25*max(.62,q)),fog,.4,1.1*q)
    n=int(w*2.2);a=R.uniform(x-w*.47,x+w*.47,n);grass(g,a,y+R.uniform(-1,2,n),z+9+R.uniform(0,3,n),seed+8,(1.+q,1.+4*q),(cols[0],cols[2]),1.1,fog)
    for i in range(int(w/11*vines)):a=x+R.uniform(-.44,.44)*w;vine(g,a,y+4,int(R.uniform(.25,.75)*d/2.6)+2,z+9,int(R.integers(1e6)),cols,fog)
    return pf
def islet(g,x,y,w,d,z,seed,flip=1,fog=0.,cols=('1f5a3a','4c8a30','a8c444'),glow=None,moss=(1.4,2.5),**stone):
    """밑이 뾰족한 작은 뜬 바위. 큰 면 몇 개로 깎고 윗면에만 이끼를 얹는다"""
    k=flip;cliff(g,[(x+k*a*w,y+b*d) for a,b in ((-.50,.02),(-.30,-.06),(0,-.02),(.28,-.07),(.50,.03),(.46,.26),(.32,.44),(.20,.60),(.10,.98),(-.02,.70),(-.14,.80),(-.26,.48),(-.42,.30))],z,seed*7,(w*.27,d*.52),fog,1.,1.4,glow=glow,tilt=1.0,sub=.62,**stone);drape(g,[(x-w*.47,y+.5),(x,y-1),(x+w*.47,y+.5)],z+7,seed+7,moss,.30,cols,(1.5,1.),fog,.4,.8)
def pads(g,ps,seed,z,cols=('123f3c','2a6a40','84aa4c'),leaf=(2.7,.8),fog=0.,line=.5):
    """소나무 잎: 납작한 구름 모양 솔잎 뭉치"""
    r=np.random.default_rng(seed);c0,c1,c2=map(C,cols)
    for x,y,a,b,dz in sorted(ps,key=lambda q:q[4]):
        cl=[]
        for i in range(int(4+a*b/42)):an=i*2.4;k=math.sqrt((i+.5)/int(4+a*b/42));u,v=math.cos(an)*k,math.sin(an)*k*(.55 if math.sin(an)>0 else 1);cl.append((x+u*a*.82,y+v*b*.75,b*r.uniform(.42,.62),dz+(1-k)*2.5+v,u*.6,v*.9-.30))
        crown(g,cl,int(r.integers(1e6)),z,cols,(2.2,1.2),.45,fog,line,.25,.75,.92)
        n=int(a*b*.62);an=r.uniform(0,6.28,n);k=np.sqrt(r.random(n))*1.04;u,v=np.cos(an)*k,np.sin(an)*k;v=np.where(v>0,v*.6,v);lit=np.clip(.42-v*.62+u*.16+r.normal(0,.18,n),0,1)[:,None];col=np.where(lit<.5,c0+(c1-c0)*lit*2,c1+(c2-c1)*(lit*2-1))*r.uniform(.9,1.1,n)[:,None];o=np.argsort(-v);dabs(g,np.c_[x+u*a,y+v*b,np.full(n,leaf[0])*r.uniform(.8,1.25,n),np.full(n,leaf[1]),np.arctan2(v*.5-.75,u*1.2)+r.normal(0,.30,n),u*.6,v*.8-.25,np.full(n,.8),col,np.full(n,z+dz+4.),.75+.25*np.clip(.5-v,0,1),np.full(n,fog),np.full(n,line),np.full(n,.3),np.full(n,.4)][o])
def slab_top(g,O,U,V,z,seed,alb='c8ccd4',dark='8a90a4',size=(17.,9.),moss=.35,fog=0.,line=.8):
    """판석이 깔린 윗면"""
    r=quad(g,O,U,V)
    if r is None:return
    x,y=r.X,r.Y;f1,ed,c,_,_,ex,ey=wor(x+(fbm(x,y,14,6,seed+1,2)-.5)*8,y,size[0],size[1],seed,.8);ed=ed*size[1];A=mixc(alb,dark,np.clip(h01(c,1)*.55+(fbm(x,y,7,3.4,seed+2,3)-.5)*1.1,0,1));k=1-sm(.25,1.0,ed);mk=(k>.3)&(fbm(x,y,9,5,seed+3,2)>.66-moss);A=np.where(mk[...,None],mixc('3f742a','86aa3c',fbm(x,y,2,1.6,seed+4,2)),A);g.put(r,A,((h01(c,2)-.5)*.25,-.92+(h01(c,3)-.5)*.2,.36),z,1-.62*k*(~mk),fog,line=line,thin=mk*.3)
def stairs(g,x,y,n,dx,dy,w,z,seed,alb='c4c8d2',fog=0.):
    """아래에서 위로 올라가는 돌계단. (x,y)=맨 아래 단의 왼쪽 앞"""
    for i in range(n):
        a,b=x+dx*i,y+dy*i;zz=z-i*3;slab_top(g,(a+3,b-abs(dy)*.45),(w-2,0),(-3,abs(dy)*.45),zz+.5,seed+i,alb,'9aa0b2',(15.,8.),.22,fog);r=quad(g,(a,b),(w+.5,0),(0,abs(dy)*.62))
        if r is None:continue
        A=mixc('8e95aa','5a627e',np.clip(fbm(r.X,r.Y,9,3.4,seed+i+40,3)*1.3-.15,0,1));f1,ed,c,_,_,_,_=wor(r.X,r.Y*0+i*9.7,17,5,seed+i*3);k=1-sm(.3,1.,ed*5);mo=fbm(r.X,r.Y,7,2.6,seed+i+60,3)>.66;A=np.where(mo[...,None],mixc('3f7428','8cb038',fbm(r.X,r.Y,2,1.6,seed+i+70,2)),A);g.put(r,A,(.05,.08,1),zz,(1-.55*k)*np.where(r.Y>b+abs(dy)*.42,.72,1),fog,line=.7)
def stone_lantern(g,x,y,s,z,seed,on=None,fog=0.,alb='a8acb8'):
    """석등"""
    P=lambda q:[(x+a*s,y+b*s) for a,b in q];f=lambda q,n,zz,oc=1.,c=1.:(lambda r:g.put(r,mixc(alb,'6a7088',np.clip(fbm(r.X,r.Y,4*s+1,4*s+1,seed,3)*1.4-.2,0,1))*c,n,zz,oc,fog,line=.9))(g.poly(P(q)))
    f([(-5,0),(5,0),(4.4,-2.4),(-4.4,-2.4)],(.1,-.1,1),z);f([(-1.7,-2.2),(1.7,-2.2),(1.4,-10),(-1.4,-10)],(.3,0,.9),z-.5);f([(-4.2,-10),(4.2,-10),(3.4,-12.2),(-3.4,-12.2)],(.1,.2,1),z+1);f([(-3.1,-12),(3.1,-12),(3.1,-18.4),(-3.1,-18.4)],(.25,0,1),z);r=g.poly(P([(-1.7,-13),(1.7,-13),(1.7,-17.4),(-1.7,-17.4)]));g.put(r,'2a2430',(0,0,1),z+.4,.7,fog,emis=None if on is None else C(on),zt=z+2);f([(-6.4,-18.2),(6.4,-18.2),(4.,-21.6),(1.6,-23.4),(-1.6,-23.4),(-4.,-21.6)],(.15,-.55,.8),z+3,1.,1.05);f([(-1.3,-23.2),(1.3,-23.2),(.8,-26.4),(0,-27.6),(-.8,-26.4)],(.2,-.2,.9),z+3)
    if on is not None:g.lit.append((x,y-15*s,z+8,C(on)*[1.4,1.,.55],34*s))
def rope_bridge(g,a,b,sag,z,fog=0.,n=None,line=.4):
    a,b=np.array(a,float),np.array(b,float);L=np.hypot(*(b-a));n=n or int(L/4);T=np.linspace(0,1,n+1);p=np.array([a+(b-a)*t+[0,sag*4*t*(1-t)] for t in T])
    for i in range(n):q=p[i];d=p[i+1]-p[i];g.put(g.poly([q+d*.12,q+d*.88,q+d*.88+[0,1.7],q+d*.12+[0,1.7]]),'9a6a40',(0,-.4,.9),z+.5,1,fog,line=line)
    for o in (0,-7.):t=tube(g,[(x,y+o,.45) for x,y in p],2);g.put(t[0],'c8a878',round_n(t[2],t[3],t[4]),z+1,1,fog,line=.2)
    for i in range(0,n+1,2):g.put(g.box(p[i][0]-.3,p[i][1]-7,p[i][0]+.3,p[i][1]),'c8a878',(0,0,1),z+.8,1,fog)
