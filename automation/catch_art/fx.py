"""물과 빛의 그림띠. 물은 색 대신 번호(0 테두리, 1 그늘, 2 가운데, 3 밝은 곳, 4 가장 밝은 곳)로 저장하고, 게임에서 등급 색으로 물들인다(catch_water.gdshader)."""
from kit import *
import json
import make as W8      # fight_fx/make.py
CODE=[np.array([25+50*i]*3+[255],float) for i in range(5)];CODE[0][3]=215
def field(w,h):X,Y=W8.grid(w,h);return np.zeros(X.shape),X,Y
def drop(a,x,y,r):
    """떨어지는 물방울: 둥글고 왼쪽 위가 밝다"""
    if r<.7:W8.px(a,x,y,CODE[3]);return
    h,w=a.shape[:2]
    if not(-r<x<w+r and -r<y<h+r):return
    yy,xx=np.mgrid[max(0,int(y-r-1)):min(h,int(y+r+2)),max(0,int(x-r-1)):min(w,int(x+r+2))]
    if not yy.size:return
    u,v=(xx+.5-x)/r,(yy+.5-y)/r;d=u*u+v*v;k=np.where(u+v<-.5,4,np.where(u+v<.35,3,np.where(u+v<1,2,1)));m=d<1;a[yy[m],xx[m]]=np.array(CODE)[k[m]]
def ball(F,M,X,Y,x,y,r,sx=1.,sy=1.):
    """물 덩이 하나: 몸(F)과 함께 둥근 높이(M)를 적어, 덩이마다 볕과 그늘이 생기게 한다"""
    W8.blob(F,X,Y,x,y,r,sx,sy);R=r*max(sx,sy)*1.25;K=W8.S;h,w=F.shape;x0,x1,y0,y1=max(0,int((x-R)*K)),min(w,int((x+R)*K)+2),max(0,int((y-R)*K)),min(h,int((y+R)*K)+2)
    if x0>=x1 or y0>=y1:return
    d=((X[y0:y1,x0:x1]-x)/(r*sx*1.2))**2+((Y[y0:y1,x0:x1]-y)/(r*sy*1.2))**2;M[y0:y1,x0:x1]=np.maximum(M[y0:y1,x0:x1],np.sqrt(np.clip(1-d,0,1))*r*1.1)
def body(F,M,cut=.55,lx=-.5,ly=-.72,steps=(-.02,.42,.80)):
    K=W8.S;M=cv2.GaussianBlur(M.astype(np.float32),(0,0),1.1*K*.5);gy,gx=np.gradient(M*K);l=np.sqrt(gx*gx+gy*gy+K*K*.55);q=(-(gx*lx+gy*ly)*-1*-1+K*.42)/l;q=(-gx*lx-gy*ly+K*.42)/l;h,w=F.shape[0]//K,F.shape[1]//K;c=slice(K//2,None,K);m=(F[c,c]>cut)[:h,:w];q=q[c,c][:h,:w];k=np.where(q>steps[2],4,np.where(q>steps[1],3,np.where(q>steps[0],2,1)));a=np.zeros((h,w,4));a[m]=np.array(CODE)[k[m]]
    p=np.pad(m,1);near=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~m;a[near]=CODE[0];return a
def land(n=13,w=264,h=132):
    """철퍽: 부챗살이 아니라 굵은 물줄기 여럿이 포물선으로 솟았다 떨어진다. 물줄기 끝에는 방울이 맺혀 떨어져 나간다"""
    R=np.random.default_rng(6);J=[]
    for k,a in enumerate(np.linspace(-1,1,17)):J.append((a*R.uniform(105,135)+R.uniform(-8,8),R.uniform(118,205)*(1-.38*abs(a)),R.uniform(.80,1.25),R.uniform(0,.05)))
    D=[(R.uniform(-170,170),R.uniform(90,235),R.uniform(1.1,3.4),R.uniform(0,.12)) for _ in range(46)];gr=430.;out=[]
    for f in range(n):
        t=(f+.6)/n*.92;F,X,Y=field(w,h);M=np.zeros_like(F);cx,by=w/2,h-12;live=min(t,.30)
        for vx,vy,th,d in J:
            for q in np.linspace(0,1,15):      # q=0 막 솟은 물, q=1 맨 앞
                e=t-d-(1-q)*live
                if e<=0:continue
                x=cx+vx*(.10+e*.92)+vx*.10;y=by-(vy*e-gr*e*e/2)
                if y>by+3:continue
                r=(6.4*(1-q)**.55+2.9)*th*(1-t*.95)**.55*(1.25 if q>.95 else 1)
                if t>.38 and (int(q*14)+int(vx))%3==0:r*=.45
                ball(F,M,X,Y,x,y,r,1,1.12)
        rad=30+96*(1-(1-t)**2)
        for i in range(30):
            u=i/29*2-1;ball(F,M,X,Y,cx+u*rad,by+3+math.sin(i*2.1)*1.3,5.4*(1-t*.80),1.9,.50)
        a=body(F,M)
        for vx,vy,r,d in D:
            e=t-d
            if e<=0.03:continue
            x,y=cx+vx*(.08+e),by-(vy*e-gr*e*e/2)-4
            if y<by+2:drop(a,x,y,r*(1-.35*t))
        out.append(W8.tidy(a))
    return sheet(out)
def pop(n=10,s=52):
    """물방울이 부풀다 톡 터진다"""
    out=[];R=np.random.default_rng(5);D=[(a,R.uniform(.7,1.),R.uniform(1,2.4)) for a in np.linspace(0,2*math.pi,14,endpoint=False)]
    for f in range(n):
        a=np.zeros((s,s,4));c=s/2
        if f<5:
            r=[5,10,14.5,17,16][f];sx=[1,.94,1.05,.97,1.05][f];yy,xx=np.mgrid[0:s,0:s];u,v=(xx+.5-c)/(r*sx),(yy+.5-c)/(r/sx);d=np.hypot(u,v);e=1.9/r;m=(d<1)&(d>1-e);a[m]=CODE[2];a[(d<1)&(d>1-e*1.8)&(u+v<-.7)]=CODE[4];a[(d<1)&(d>1-e*1.8)&(u+v>.9)]=CODE[3];i=(d<=1-e);a[i&(v>.45)]=CODE[1]*[1,1,1,.42];a[i&(v<=.45)]=CODE[2]*[1,1,1,.22];a[(np.hypot(u+.42,v+.42)<.17)]=CODE[4]
        else:
            q=(f-4)/(n-5)
            for b,k,r in D:x,y=c+math.cos(b)*(16+16*q*k),c+math.sin(b)*(16+16*q*k)+9*q*q;drop(a,x,y,r*(1-q*.75))
            if f==5:
                for b in np.linspace(0,2*math.pi,22,endpoint=False):
                    if int(b*7)%3:W8.px(a,c+math.cos(b)*18,c+math.sin(b)*18,CODE[4]);W8.px(a,c+math.cos(b)*19,c+math.sin(b)*19,CODE[3])
        out.append(a)
    return sheet(out)
def ripple(n=8,w=72,h=22):
    out=[]
    for f in range(n):
        a=np.zeros((h,w,4));q=(f+1)/n;yy,xx=np.mgrid[0:h,0:w];u,v=(xx+.5-w/2)/(w/2-1),(yy+.5-h/2)/(h/2-1);d=np.hypot(u,v);an=np.arctan2(v,u)
        for r,k in ((q,3),(q*.62,4 if q<.6 else 2)):
            m=np.abs(d-r)<(.09*(1-q)+.035);m&=(np.sin(an*5+r*9)>-1.2+q*1.5);a[m]=CODE[k];a[m&(v>0)&(k==3)]=CODE[2]
        out.append(a)
    return sheet(out)
def hexes(L):return [np.array(rgba(c),float) for c in L]
def twinkle(n=6,s=27,cs=('fffbe0','ffe48a','f0a830')):
    out=[];c=s//2;P=hexes(cs)
    for f in range(n):
        a=np.zeros((s,s,4));l=[2,6,11,13,8,3][f];th=[1,2,3,2,1,1][f]
        for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
            for i in range(l+1):
                wd=max(0,int(round((1-i/(l+.01))**1.6*th)));k=0 if i<l*.42 else 1 if i<l*.78 else 2
                for j in range(-wd,wd+1):
                    x,y=c+dx*i+(j if dy else 0),c+dy*i+(j if dx else 0);b=P[min(2,k+(1 if abs(j)==wd and wd>0 else 0))]
                    if a[y,x,3]==0 or b[1]>a[y,x,1]:a[y,x]=b
        if f in (3,4):
            for dx,dy in ((-6,-7),(7,6),(7,-6),(-7,7)):a[c+dy,c+dx]=P[1]
        out.append(a)
    return sheet(out)
def dust(n=9,w=150,h=54):
    """쿵: 옆으로 밀려나는 먼지"""
    pal=hexes(['3a2a1c','8a7050','b89c74','dcc8a0','f6ead0']);pal[0][3]=190;R=np.random.default_rng(8);out=[];L=[(s,R.uniform(.2,1.),R.uniform(4,8.5),R.uniform(0,1),R.uniform(-.25,.25)) for s in (-1,1) for _ in range(15)]
    for f in range(n):
        q=(f+1)/n;a=np.zeros((h,w,4));B=[]
        for s,d,r,y,b in L:rr=r*math.sin(min(1,q*1.6)*math.pi/2)*(1-max(0,q-.45)/.55*1.05);B.append((w/2+s*(12+d*58*(1-(1-q)**2.4)),h-9-y*16*q-rr*.4,rr,b))
        out.append(W8.tidy(W8.puffs(a,sorted(B,key=lambda e:e[1]),pal)))
    return sheet(out)
def meteor(n=4,w=112,h=76):
    """오른쪽 아래로 떨어지는 별똥별. 머리는 (98,64)"""
    P=hexes(['ffffff','fff2b0','ffc848','f08a2a','a8481a']);out=[]
    for f in range(n):
        a=np.zeros((h,w,4));R=np.random.default_rng(f);L=104
        for i in range(L):
            q=i/L;x,y=98-i*.86,64-i*.55;wd=4.6*(1-q)**1.25+.4
            for j in np.arange(-wd,wd+.5,.5):
                if q>.30 and R.random()<q*.9:continue
                k=min(4,int(abs(j)/wd*2.2+q*3.2));xx,yy=int(x-j*.54),int(y+j*.84)
                if 0<=xx<w and 0<=yy<h and (a[yy,xx,3]==0 or P[k][1]>a[yy,xx,1]):a[yy,xx]=P[k]
        for _ in range(16):
            i=R.uniform(16,L);x,y=98-i*.86+R.uniform(-7,7),64-i*.55+R.uniform(-7,7)
            if 0<=int(x)<w and 0<=int(y)<h:a[int(y),int(x)]=P[R.integers(1,4)]
        out.append(a)
    return sheet(out)
def drops():
    out=[]
    for r in (.6,1.3,2.1,3.0,4.2):a=np.zeros((10,10,4));drop(a,5,5,r);out.append(a)
    return sheet(out)
def grow(n=10):
    """유니크: 왼쪽 위 모서리에서 돋아나는 수정 무리. 칸은 144, 모서리는 (34,34)"""
    R=np.random.default_rng(11);L=[]
    for i,(a,l) in enumerate(((-.42,56),(.02,92),(.36,70),(.80,116),(1.22,76),(1.58,96),(2.02,58))):L.append((51+math.cos(a)*4+R.uniform(-4,8),51+math.sin(a)*4+R.uniform(-4,8),a,l,R.uniform(8,11.5),.05+i%3*.12,i))
    for i in range(16):a=R.uniform(-.9,2.5);L.append((51+R.uniform(-9,22),51+R.uniform(-9,22),a,R.uniform(18,44),R.uniform(4.4,7),R.uniform(.1,.5),7+i))
    C5=['b57cf5','9560e0','d2a4ff','8a54da','ecc8ff'];out=[]
    for f in range(n):
        q=(f+1)/n;g=G(216,216)
        for i,(x,y,a,l,w,d,c) in enumerate(L):
            k=np.clip((q-d)/(1-d),0,1);k=1-(1-k)**2.4
            if k>.04:crystal(g,x,y,l*k,w*(.45+.55*k),a,6+i*.7,C5[c%5],.20)
        out.append(lit(g,k=48,ks=.95,ka=.5))
    return sheet(out)
def crack(n=4,split=False):
    """판에 가는 금. split이면 두 동강이 나는 굵은 금"""
    R=np.random.default_rng(21 if split else 9);out=[];w,h=352,212;x0=176 if split else 214
    def walk(x,y,ang,l,wd,depth=0):
        S_=[];n_=int(l/7)
        for i in range(n_):
            nx,ny=x+math.cos(ang)*7+R.uniform(-3.4,3.4),y+math.sin(ang)*7+R.uniform(-1.6,1.6);S_.append((x,y,nx,ny,max(1,wd*(1-i/n_*.7))));x,y=nx,ny
            if depth<2 and R.random()<.24:S_+=walk(x,y,ang+R.choice([-1,1])*R.uniform(.6,1.1),l*(1-i/n_)*.45,wd*.6,depth+1)
        return S_
    A=walk(x0,10,math.pi/2+.10,188,5.5 if split else 2.6)
    if not split:A+=walk(92,14,math.pi/2-.12,120,1.8)
    for f in range(n):
        m=np.zeros((h,w),np.uint8);k=(f+1)/n
        for i,(a,b,c,d,t) in enumerate(A):
            if b/h<k*1.08:cv2.line(m,(int(a),int(b)),(int(c),int(d)),1,max(1,int(round(t))))
        o=np.zeros((h,w,4),np.uint8);e=np.pad(m,((0,0),(0,1)))[:,1:]|m;L=(np.pad(m,((0,0),(1,0)))[:,:-1]>0)&(m==0);o[L]=(255,240,206,130);o[m>0]=(22,10,6,235);out.append(o)
    return sheet(out)
def splinter():
    out=[];cs=[('c8925a','7a4a24'),('a87040','5a3418'),('dcaa70','8a5830')]
    for i in range(6):
        R=np.random.default_rng(i);a=np.zeros((16,24,4),np.uint8);t=R.uniform(-.5,.5);c,s=math.cos(t),math.sin(t);l,wd=R.uniform(6,10),R.uniform(1.4,3);p=np.array([[-l,-wd*.4],[-l*.3,-wd],[l,-.2],[l*.4,wd*.8],[-l*.8,wd*.7]]);q=np.stack([12+p[:,0]*c-p[:,1]*s,8+p[:,0]*s+p[:,1]*c],1);im=Image.new('RGBA',(24,16),(0,0,0,0));d=ImageDraw.Draw(im);d.polygon([tuple(v) for v in q],fill=rgba(cs[i%3][0]),outline=rgba('2a140a'));d.line([tuple(q[1]),tuple(q[2])],fill=rgba('f0d0a0'));out.append(np.asarray(im))
    return sheet(out)
def hook():
    g=G(24,36)
    r,L,Q,tx,ty,ra=props.tube(g,[(12,2,2.6),(12,3,2.6)],1);g.put(r,'d8dde4',props.round_n(Q,tx,ty),2,1,line=1.2);r,L,Q,tx,ty,ra=props.tube(g,[(12,4,1.7),(12,20,1.8),(9,29,1.8),(3.6,28,1.7),(2.6,22,1.1)],5);g.put(r,'aeb6c0',props.round_n(Q,tx,ty),2,1,line=1.2);return lit(g,k=10)
def bucket():
    """물통: 뒤쪽(안)과 앞쪽을 나눠 그 사이로 물고기가 들어간다"""
    out=[]
    for part in (0,1):
        g=G(150,126);cx=75;top,bot=36,116;rt,rb=60,46;ry=13
        if part==0:
            b=g.box(0,0,150,126);d=np.hypot((b.X-cx)/rt,(b.Y-top)/ry);g.put(b.sub(d<1.06),'8a929c',((b.X-cx)/rt*.6,-.5,.7),2,1,line=1.3);g.put(b.sub(d<.93),mixc('3a2412','1f5f9a',sm(top-9,top-3,b.Y)),(0,-.6,.8),3,1,line=.6);w=b.sub((d<.88)&(b.Y>top-6));A=mixc('2f86c8','9fe0ff',(np.sin(w.X*.35+w.Y*1.9)>.72)*1.);g.put(w,A,(0,-.7,.7),4,1)
            r,L,Q,tx,ty,ra=props.tube(g,[(cx-rt+2,top,2.4),(cx-rt*.72,8,2.4),(cx,2,2.4),(cx+rt*.72,8,2.4),(cx+rt-2,top,2.4)],8);g.put(r,'9aa2ac',props.round_n(Q,tx,ty),1,1,line=1.2)
        else:
            b=g.box(0,0,150,126);v=np.clip((b.Y-top)/(bot-top),0,1);half=rt+(rb-rt)*v;u=(b.X-cx)/half;lip=top+ry*np.sqrt(np.clip(1-((b.X-cx)/rt)**2,0,1));bt=bot-ry*.75+ry*.75*np.sqrt(np.clip(1-u*u,0,1));m=(np.abs(u)<1)&(b.Y>lip)&(b.Y<bt);st=np.arcsin(np.clip(u,-1,1))*4.4;fr=np.abs(st%1-.5);A=C('a06a34')*(.74+.40*props.grain(b.Y*1.0,st*9,5))[...,None]*(1-.42*(fr>.44))[...,None];g.put(b.sub(m),A,(u*.95,.05,np.sqrt(np.clip(1-u*u,0,1))+.12),8,1,line=1.4)
            for y0 in (top+18,bot-26):yy=y0+ry*.8*np.sqrt(np.clip(1-u*u,0,1));k=m&(np.abs(b.Y-yy)<4.6);g.put(b.sub(k),C('8a929c')*(.8+.4*fbm(b.X,b.Y,9,9,4,2))[...,None],(u*.95,-(yy-b.Y)*.12,np.sqrt(np.clip(1-u*u,0,1))+.1),10,1,line=1.1)
            d=np.hypot((b.X-cx)/rt,(b.Y-top)/ry);k=(d<1.06)&(d>.93)&(b.Y>top);g.put(b.sub(k),'a8b0ba',((b.X-cx)/rt*.6,.4,.7),11,1,line=1.3)
            for x in (cx-rt+3,cx+rt-3):rivet(g,x,top+4,13,'d8dde4',3)
        out.append(lit(g,k=44))
    return sheet(out)
def pnoise(w,h,fx,fy,seed):
    """가로로 이어지는(주기 w) 부드러운 얼룩. 값 0~1"""
    R=np.random.default_rng(seed);nx,ny=max(1,int(round(w/fx))),int(h/fy)+3;g=R.random((ny,nx));g=np.concatenate([g,g[:,:2]],1);X=np.arange(w)/w*nx;Y=np.arange(h)/fy;xi,yi=X.astype(int),Y.astype(int);u,v=X-xi,Y-yi;u,v=u*u*(3-2*u),v*v*(3-2*v);a=g[yi][:,xi];b=g[yi][:,xi+1];c=g[yi+1][:,xi];d=g[yi+1][:,xi+1];return (a*(1-u)+b*u)*(1-v[:,None])+(c*(1-u)+d*u)*v[:,None]
def codes(k,m=None):
    """번호판 → 그림. m이 거짓인 곳은 비운다"""
    a=np.array(CODE)[np.clip(k,0,4).astype(int)];a[...,3]=255
    if m is not None:a[~m]=0
    return a
def edge(a,m):
    p=np.pad(m,1);near=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~m;a[near]=CODE[0];return a
WH=88
def wave(n=8,w=360,h=WH):
    """판을 덮는 물결의 마루. 가로로 이어 붙는다. 마루 아래는 wave_in으로 채운다"""
    out=[];yy,xx=np.mgrid[0:h,0:w];T=2*math.pi
    for f in range(n):
        p=T*f/n;top=30+7*np.sin(xx[0]/w*T*2+p)+4*np.sin(xx[0]/w*T*5-p*1.0+1)+2.6*np.sin(xx[0]/w*T*9+p*2+2);foam=9+5*np.sin(xx[0]/w*T*7+p+.7)+3*np.sin(xx[0]/w*T*13-p*2);d=yy-top;m=d>=0;k=np.full((h,w),2);k[d<foam]=4;k[(d>=foam)&(d<foam+3)]=1;hole=pnoise(w,h,9,6,3+f%2);k[(d>5)&(d<foam)&(hole>.72)]=3
        s=pnoise(w,h,46,5,9);wob=np.sin(xx/w*T*4+yy*.13+p);k[(d>foam+4)&(np.abs(s+wob*.05-.70)<.045)]=3;k[(d>foam+4)&(s+wob*.05<.26)]=1;a=edge(codes(k,m),m);R=np.random.default_rng(40)
        for i in range(34):
            x=R.uniform(0,w);q=(R.uniform(0,1)+f/n)%1;y=float(np.interp(x,np.arange(w),top))-R.uniform(8,26)*4*q*(1-q)-2;drop(a,x,y,R.uniform(1,3.1))
        out.append(a)
    return sheet(out)
def wave_in(n=8,w=360,h=96):
    """마루 아래의 물. 가로세로로 이어 붙는다. 위는 wave의 맨 아랫줄과 이어진다"""
    out=[];yy,xx=np.mgrid[0:h,0:w];T=2*math.pi;s=pnoise(w,h*2,46,5,9)[WH:WH+h];s0=pnoise(w,h,46,5,9);r=np.clip((yy-h*.55)/(h*.4),0,1);s=s*(1-r)+s0*r
    for f in range(n):
        p=T*f/n;wob=np.sin(xx/w*T*4+(yy+WH)*2*math.pi*2/h+p);k=np.full((h,w),2);k[np.abs(s+wob*.05-.70)<.045]=3;k[s+wob*.05<.26]=1;out.append(codes(k))
    return sheet(out)
def column(n=8,w=132,h=96):
    """솟구치는 물기둥의 몸. 세로로 이어 붙고 위로 흐른다"""
    out=[];yy,xx=np.mgrid[0:h,0:w];T=2*math.pi;R=np.random.default_rng(5);s=pnoise(h,w,16,5,6).T;v=pnoise(h,w,24,8,8).T
    for f in range(n):
        q=(yy+f*h//n)%h;half=52+3.4*np.sin(q/h*T)+2.0*np.sin(q/h*T*2+1)+(pnoise(h,8,12,8,3)[4][q]-.5)*5;u=(xx-w/2+.5)/half;m=np.abs(u)<1;S1=s[q,xx];V1=v[(yy+f*2*h//n)%h,xx];lit=1-np.abs(u+.22)*1.25+(S1-.5)*1.1+(V1-.5)*.7;k=np.where(lit>.78,4,np.where(lit>.36,3,np.where(lit>-.08,2,1)));out.append(edge(codes(k,m),m))
    return sheet(out)
def plume(n=8,w=260,h=150):
    """물기둥 꼭대기: 기둥과 같은 물결이 갓처럼 벌어져 양옆으로 쏟아진다. 바닥 34칸은 기둥과 겹친다"""
    out=[];yy,xx=np.mgrid[0:h,0:w];T=2*math.pi;by=h-34;ax=np.abs(xx+.5-w/2);sd=np.sign(xx+.5-w/2)
    A=[pnoise(n*8,w,8,7,30+i) for i in range(3)];B=pnoise(192,w,20,6,5);V=pnoise(192,w,30,9,8);D=pnoise(192,w,12,9,15)
    for f in range(n):
        N=[a[:w,f*8] for a in A];X=xx[0];a0=ax[0]
        top=by-84+52*(a0/62)**2.3-17*(N[0]-.5)-9*np.sin(a0/7.5+f/n*T)*np.clip(1-a0/80,0,1)          # 갓의 윗선
        lob=by-46+np.clip(a0-40,0,None)**1.75*.050-11*(N[1]-.5);top=np.where(a0<46,top,np.minimum(top,lob));low=np.where(a0<53,h+9,by-14+np.clip(a0-50,0,None)**1.5*.115-15*N[2]*np.clip((a0-50)/40,0,1))
        m=(yy>=top)&(yy<low)&(ax<121);far=np.clip((ax-44)/70,0,1);flow=(yy+far*26-(1-far*1.7)*0+f*192//n*np.where(ax<54,1,-1)).astype(int)%192;S1=B[(xx)%w,flow];V1=V[(xx)%w,flow];m&=~((D[xx%w,(flow*1)%192]<(far-.42)*.95))
        dep=yy-top;lit=np.where(ax<60,1-np.abs((xx+.5-w/2)/56+.22)*1.25+(S1-.5)*1.2+(V1-.5)*.7,.62-(xx+.5-w/2)/190+(S1-.5)*1.4+(V1-.5)*.7-far*.10);k=np.where(lit>.86,4,np.where(lit>.44,3,np.where(lit>.10,2,1)));foam=5+4*(N[1]);k=np.where(dep<foam,4,np.where(dep<foam+2,2,k));under=(low-yy<4)&(ax>=57);k=np.where(under,1,k);a=edge(codes(k,m),m)
        for i in range(44):
            s1=-1 if i%2 else 1;q=((i*.37)%1+f/n)%1;x=w/2+s1*(6+(i*37%112)*q);y=by-40-((104+i*13%66)*q-175*q*q);drop(a,x,y,1.1+(i*7%5)*.55)
        out.append(W8.tidy(a))
    return sheet(out)
def lap(n=6,w=64,h=36):
    """레어: 테두리를 달리는 작은 물결. 오른쪽으로 달린다. 바닥은 맨 아랫줄"""
    out=[]
    for f in range(n):
        F,X,Y=field(w,h);M=np.zeros_like(F);p=f/n*2*math.pi
        for i in range(22):
            q=i/21;x=4+q*46;y=h-3-(q**2.0)*17-(math.sin(p+q*5)*1.2 if q>.3 else 0);r=2.2+q**1.3*7.2;ball(F,M,X,Y,x,y+r*.35,r)
        for i in range(6):b=-1.9+i*.42;ball(F,M,X,Y,50+math.cos(b)*8.5,h-20+math.sin(b)*8.5+math.sin(p)*.8,3.4-i*.35)
        for i in range(16):ball(F,M,X,Y,3+i*3.7,h-2,3.0)
        a=body(F,M);R=np.random.default_rng(f)
        for i in range(8):q=((i*.31)%1+f/n)%1;drop(a,50-q*34+i*2,h-24-math.sin(q*math.pi)*(7+i%3*3),1+(i%3)*.5)
        out.append(W8.tidy(a))
    return sheet(out)
def blade():
    """줄자 날. 0부터 336칸. 여섯 칸마다 눈금"""
    g=np.zeros((14,336,4),np.uint8);C5=[rgba(c) for c in ('5a3408','c07c10','f0b42c','ffd85a','fff2b0')];g[0]=C5[0];g[1]=C5[4];g[2:4]=C5[3];g[4:9]=C5[2];g[9:12]=C5[1];g[12]=C5[0];g[13]=(0,0,0,90)
    for x in range(0,336,6):l=8 if x%30==0 else 4;g[2:2+l,x]=rgba('4a2404')
    return Image.fromarray(g)
def fall(n=8,w=120,h=96):
    """폭포 물막: 가로세로로 이어 붙고 아래로 쏟아진다"""
    out=[];yy,xx=np.mgrid[0:h,0:w];a=np.stack([pnoise(h,w+1,34,3.2,s0)[:w] for s0 in (4,)],0)[0].T;a=np.concatenate([a]*1,1);S0=pnoise(w,h+1,9,60,6)[:h];r=np.random.default_rng(3)
    g=r.random((14,40));B=np.zeros((h,w))
    for i in range(40):      # 세로 물줄기마다 밝기와 길이가 다르다
        x0=i*3;v=np.interp(np.arange(h),np.linspace(0,h,15),np.r_[g[:,i],g[0,i]]);B[:,x0:x0+3]=v[:,None]
    B=.55*B+.45*np.roll(B,2,1)
    for f in range(n):
        q=(yy-f*h//n)%h;v=B[q,xx]*.75+.25*np.sin(xx/w*2*math.pi*3+1)*.5+.12;k=np.where(v>.80,4,np.where(v>.58,3,np.where(v>.30,2,1)));out.append(codes(k))
    return sheet(out)
def mist(n=8,w=360,h=60):
    """폭포 밑에 피어오르는 물안개. 가로로 이어 붙는다"""
    out=[];R=np.random.default_rng(14);L=[(R.uniform(0,w),R.uniform(24,54),R.uniform(9,19),R.uniform(0,1)) for _ in range(46)]
    for f in range(n):
        F=np.zeros((h*W8.S,(w+80)*W8.S));Y,X=np.mgrid[0:F.shape[0],0:F.shape[1]].astype(float)/W8.S;M=np.zeros_like(F)
        for x,y,r,p in L:
            t=(p+f/n)%1;rr=r*math.sin(t*math.pi)**.6*.95;yy=y-t*16
            for dx in (-w,0,w):
                if -40<x+dx<w+40 and rr>1:ball(F,M,X,Y,x+dx+40,yy,rr)
        a=body(F,M);out.append(a[:,40:40+w])
    return sheet(out)
def aurora(n=8,w=360,h=150):
    """오로라 휘장. 색은 물 번호로 저장하고(신화 색으로 물들인다) 도트 무늬로 옅어진다"""
    out=[];yy,xx=np.mgrid[0:h,0:w];T=2*math.pi;BAY8=np.array([[0,32,8,40,2,34,10,42],[48,16,56,24,50,18,58,26],[12,44,4,36,14,46,6,38],[60,28,52,20,62,30,54,22],[3,35,11,43,1,33,9,41],[51,19,59,27,49,17,57,25],[15,47,7,39,13,45,5,37],[63,31,55,23,61,29,53,21]])/64.
    N=pnoise(w,4,14,2,3)[0];N2=pnoise(w,4,7,2,4)[0]
    for f in range(n):
        p=T*f/n;a=np.zeros((h,w,4))
        for j,(am,ph,y0,ln,pw) in enumerate(((13,0.,96,72,1.),(9,2.2,122,86,.8))):
            low=y0+am*np.sin(xx[0]/w*T*2+p+ph)+am*.5*np.sin(xx[0]/w*T*5-p+ph*2);up=np.clip((low-yy)/(ln*(.55+.75*N[(xx[0]+j*90)%w])),-1,1);ray=.55+.6*N2[(xx[0]*1+j*40)%w]*(.75+.25*np.sin(p+xx[0]/w*T*7));v=np.where((up>=0)&(up<1),(1-up)**1.35*np.clip(up*9,0,1)*ray*pw,0);b=BAY8[yy%8,xx%8];on=v>b*.95+.03;k=np.where(up<.10,4,np.where(up<.30,3,np.where(up<.62,2,1)));al=np.where(up<.10,235,np.where(up<.30,215,np.where(up<.62,180,130)))
            c=codes(k,on);c[...,3]=np.where(on,al,0);m=on&(c[...,3]>a[...,3]);a[m]=c[m]
        out.append(a)
    return sheet(out)
def hole(n=8,s=196):
    """검은 구멍: 비스듬한 빛 고리가 돈다"""
    out=[];yy,xx=np.mgrid[0:s,0:s];c=s/2;u,v=(xx+.5-c)/88.,(yy+.5-c)/88.
    ca,sa=math.cos(-.32),math.sin(-.32);x,y=u*ca-v*sa,u*sa+v*ca;Rn=pnoise(720,24,26,1.4,9)
    for f in range(n):
        a=np.zeros((s,s,4));e=np.hypot(x,y/.30);an=np.arctan2(y/.30,x);r0=np.hypot(x,y)
        def disk(m):
            q=np.clip((e-.40)/.60,0,1);t=(((an/(2*math.pi)+q*.55)*720-f*720/n)%720).astype(int)%720;w0=Rn[np.clip((q*22).astype(int),0,23),t];lit=1.15-q*1.15+(w0-.5)*1.2+np.cos(an-.6)*.18;on=m&(e>.40)&(e<1)&((lit>.18));k=np.where(lit>1.05,4,np.where(lit>.74,3,np.where(lit>.44,2,1)));z=codes(k,on);a[on]=z[on]
        disk(y<0);ring=(r0<.375)&(r0>.33);k=np.where(np.cos(np.arctan2(y,x)+f*2*math.pi/n)>.1,4,3);z=codes(k,ring);a[ring]=z[ring];core=r0<=.335;a[core]=(8,6,16,255);disk((y>=0)&((r0>.375)|(e>.44)))
        ink=np.array([rgba(q) for q in ('4a1a52','a8387c','ff7a3a','ffc86a','fff6dc')],float);m=(a[...,3]>0)&~(core&(a[...,0]<20));a[m]=ink[np.clip((a[m,0]/50).astype(int),0,4)];out.append(a)
    return sheet(out)
def bolt(n=4,w=96,h=230):
    """번개 네 가지. 물 번호로 저장한다"""
    out=[]
    for f in range(n):
        R=np.random.default_rng(70+f);k=np.full((h,w),-1);x,y=w/2+R.uniform(-14,14),0.;P=[(x,y)]
        while y<h-4:y+=R.uniform(12,26);x=np.clip(x+R.uniform(-19,19),10,w-10);P.append((x,min(y,h-2)))
        def path(P,w0,w1):
            for wd,c in ((3,2),(1.2,3),(0,4)):
                for i in range(len(P)-1):
                    t=i/(len(P)-1);W0=(w0*(1-t)+w1*t)+wd;cv2.line(M1:=np.zeros((h,w),np.uint8),(int(P[i][0]),int(P[i][1])),(int(P[i+1][0]),int(P[i+1][1])),1,max(1,int(round(W0))));k[M1>0]=c
        for j in range(3):
            i=R.integers(1,len(P)-2);bx,by=P[i];d=R.choice([-1,1]);B=[(bx,by)]
            for _ in range(3):bx+=d*R.uniform(7,15);by+=R.uniform(8,18);B.append((np.clip(bx,1,w-2),min(by,h-2)))
            path(B,1.2,.6)
        path(P,3.4,1.4);out.append(codes(k,k>=0))
    return sheet(out)
def cloud(n=3,w=190,h=84):
    """먹구름 셋"""
    pal=hexes(['0a1024','1a2442','2c3a62','46588a','7088b8']);out=[]
    for f in range(n):
        R=np.random.default_rng(90+f);a=np.zeros((h,w,4));B=[]
        for i in range(26):u=R.uniform(-1,1);B.append((w/2+u*(w/2-26),h*.58-(1-u*u)*20+R.uniform(-9,13),R.uniform(12,24)*(1-.35*abs(u)),R.uniform(-.2,.2)))
        a=W8.puffs(a,sorted(B,key=lambda e:-e[1]),pal);out.append(a)
    return sheet(out)
def halo(s=132,soft=1.25):
    """등불 둘레의 빛: 네 겹이 도트 무늬로 옅어진다"""
    yy,xx=np.mgrid[0:s,0:s];d=np.hypot(xx+.5-s/2,yy+.5-s/2)/(s/2);BAY4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.;v=np.clip(1-d,0,1)**soft;on=v>BAY4[yy%4,xx%4]*.55+.02;k=np.where(v>.70,4,np.where(v>.44,3,np.where(v>.2,2,1)));a=codes(k,on);a[...,3]=np.where(on,np.where(v>.7,230,np.where(v>.44,170,np.where(v>.2,120,80))),0);return a
def shard(n=8,s=26):
    """유리 조각"""
    out=[];P=hexes(['0a2450','1c5cb0','3f9ae8','8fdcff','f0fcff'])
    for f in range(n):
        R=np.random.default_rng(30+f);m=R.integers(3,6);A=np.sort(R.uniform(0,2*math.pi,m));rr=R.uniform(6,12,m);p=[(s/2+math.cos(q)*r,s/2+math.sin(q)*r) for q,r in zip(A,rr)];im=Image.new('RGBA',(s,s),(0,0,0,0));d=ImageDraw.Draw(im);d.polygon(p,fill=tuple(P[2].astype(int)[:3])+(225,),outline=tuple(P[0].astype(int)))
        c=(s/2,s/2);d.polygon([p[0],p[1],c],fill=tuple(P[3].astype(int)[:3])+(235,));d.line([p[0],p[1]],fill=tuple(P[4].astype(int)));d.line([p[0],c],fill=tuple(P[4].astype(int)));out.append(np.asarray(im))
    return sheet(out)
def chest():
    """보물상자: 닫힘, 들썩, 반쯤, 활짝"""
    out=[]
    def wood(r,seed):return C('9a5a2a')*(.72+.42*props.grain((r.X)*.9,r.Y*.55,seed))[...,None]*(1-.45*((r.Y%15)<1.5))[...,None]
    def band(g,x0,y0,x1,y1,z,n=(0,-.1,1)):
        r=g.box(x0,y0,x1,y1);t=(r.X-(x0+x1)/2)/((x1-x0)/2);g.put(r,C('d8a030')*(.80+.36*fbm(r.X,r.Y,7,7,3,2))[...,None],(t*.8,n[1],.7),z,1,line=1.1)
    for o in (0.,.16,.6,1.):
        g=G(210,190);x0,x1,y0,y1=22,188,112,176
        if o>0:      # 뚜껑 안쪽과 뚜껑
            lift=o*46;yt=y0-14-lift-20*(1-o);r=g.box(x0-4,yt,x1+4,y0+2);d=rrect(r,x0-4,yt,x1+4,y0+30,16);u=(r.Y-yt)/(y0-yt);g.put(r.sub(d>0),'c88a34',(0,-.8,.6),1,1,line=1.4);r2=g.box(x0+4,yt+8,x1-4,y0+2);d2=rrect(r2,x0+4,yt+8,x1-4,y0+30,11);A=C('6a1420')*(.55+.6*fbm(r2.X,r2.Y,13,10,8,3))[...,None];g.put(r2.sub(d2>0),A,(0,.55,.8),2,1,line=1.)
            for x in (x0+22,105,x1-22):band(g,x-5,yt+1,x+5,yt+11,3)
            r=g.box(x0+3,y0-12,x1-3,y0+8);g.put(r,'2a0f08',(0,.4,1),3,1)
            if o>.3:      # 쌓인 금화
                R=np.random.default_rng(4);L=[]
                for i in range(74):u=R.uniform(-1,1);L.append((105+u*70,y0+4-(1-u*u)*R.uniform(0,26)*min(1,o+.2)+R.uniform(-1,3)))
                for x,y in sorted(L,key=lambda e:e[1]):
                    q=g.box(x-9,y-6,x+9,y+6);d=np.hypot((q.X-x)/8.2,(q.Y-y)/4.8);g.put(q.sub(d<1),mixc('ffd84a','f0a020',sm(.55,.75,d)),((q.X-x)/16,(q.Y-y)/9-.25,.8),6+y*.02,1,line=.8,emis=C('ffb020')*.25)
                for x,y,c in ((78,y0-13,'58c8ff'),(121,y0-19,'ff5a7a'),(140,y0-8,'8ff0b0')):crystal(g,x,y+7,12,6,-math.pi/2,9,c,.35)
        else:
            yt=66;r=g.box(x0-4,yt,x1+4,y0+2);d=rrect(r,x0-4,yt,x1+4,y0+40,26);v=np.clip((r.Y-yt)/(y0-yt),0,1);g.put(r.sub(d>0),wood(r,3),(0,-np.cos(v*1.45)*1.0,.35+v*.7),4,1,line=1.5)
            for x in (x0+22,105,x1-22):band(g,x-7,yt+(3 if x!=105 else 1),x+7,y0+2,6,(0,-.55,1))
            band(g,x0-4,y0-9,x1+4,y0+2,7)
        yb=y0
        r=g.box(x0,yb,x1,y1);d=rrect(r,x0,yb-20,x1,y1,8);g.put(r.sub(d>0),wood(r,7),(0,-.05,1),10,1,line=1.5)
        for x in (x0+22,x1-22):
            band(g,x-7,yb,x+7,y1-1,12)
            for y in (yb+12,yb+32,yb+52):rivet(g,x,y,14,'fff0b0',2.4)
        band(g,x0,yb,x1,yb+9,13);band(g,x0+3,y1-9,x1-3,y1,13)
        r=g.box(88,yb-3,122,yb+34);d=rrect(r,88,yb-3,122,yb+34,8);g.put(r.sub(d>0),C('f0c040')*(.84+.3*fbm(r.X,r.Y,8,8,2,2))[...,None],(0,-.2,1),16,1,line=1.4);q=g.box(98,yb+6,112,yb+28);d=np.minimum(np.hypot(q.X-105,q.Y-(yb+12))/5.4,np.where((np.abs(q.X-105)<2.6)&(q.Y>yb+12)&(q.Y<yb+25),0,9));g.put(q.sub(d<1),'2a1206',(0,0,1),18,1)
        out.append(lit(g,k=56,ks=.9))
    return sheet(out)
STRIPS={'chest':(chest,140),'fall':(fall,120),'mist':(mist,360),'aurora':(aurora,360),'hole':(hole,196),'bolt':(bolt,96),'cloud':(cloud,190),'halo':(halo,132),'halo_big':(lambda:halo(260,1.5),260),'shard':(shard,26),'wave':(wave,360),'wave_in':(wave_in,360),'column':(column,132),'plume':(plume,260),'lap':(lap,64),'blade':(lambda:np.asarray(blade()),336),'land':(land,264),'pop':(pop,52),'ripple':(ripple,72),'twinkle':(twinkle,27),'dust':(dust,150),'meteor':(meteor,112),'drops':(drops,10),'grow':(grow,144),'crack':(crack,352),'split':(lambda:crack(4,True),352),'splinter':(splinter,24),'hook':(hook,16),'bucket':(bucket,100)}
PAL=[['0d3a86','1f6fdc','45b4fb','9fecff','ffffff'],['1a3f9a','2a80f0','5cc8ff','b4f2ff','ffffff'],['3a1470','8a3ee0','c07cff','ecc4ff','ffffff'],['7a3408','e07a14','ffb82e','ffe99a','ffffff'],['145a78','2fb8b0','8af0d8','d8fff4','ffffff']]
def dye(a,k):
    a=a.copy();c=np.array([rgba(x)[:3] for x in PAL[k]]);m=a[...,3]>0;a[m,:3]=c[np.clip(a[m,0]//50,0,4)];return a
def register():
    """그림띠의 칸 자리를 cells.json에 더한다(bits.py가 만든 조각과 한 표)"""
    f=OUT/'cells.json';M=json.loads(f.read_text()) if f.exists() else {}
    for n,(_,w) in STRIPS.items():
        if (OUT/(n+'.png')).exists():
            im=Image.open(OUT/(n+'.png'));M[n]=[[i*w,0,w,im.height] for i in range(im.width//w)]
    f.write_text(json.dumps(M,separators=(',',':')))
if __name__=='__main__':
    names=sys.argv[1:] or list(STRIPS)
    for n in names:a=np.clip(STRIPS[n][0](),0,255).astype(np.uint8);save(a,n);print(n,a.shape,a.shape[1]/STRIPS[n][1])
    register()
