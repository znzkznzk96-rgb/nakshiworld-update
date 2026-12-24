# 평면 도트 붓: 원근 없이 옆에서 본 모습만 그린다. 재질마다 색 단계(어두움→밝음)와 검은 외곽선을 쓴다.
from spot import *
from PIL import ImageDraw
INK=hx('0c0a14')
RAMP={ # 어두움 → 밝음
 'wood':['3a1c14','6b3418','a0561f','cf7f2c','f0ad4c','ffd58a'],'oldwood':['2c2024','54403a','7d6450','a68a68','cdb288','ecd9b0'],'plank':['4a2616','7c4420','b06a2c','d99442','f6c06a','ffe2a0'],
 'rock':['161c2a','2b3546','46546a','687990','93a5b6','c6d4dc'],'warmrock':['2a2024','4a3a3c','6e5a54','967e6c','c0a688','e4cfac'],'moss':['14321c','26561c','41801e','6cae22','a4d632','dcf66a'],
 'leaf':['0e2a20','174a2a','25702f','3f9a36','74c244','b8e664'],'pine':['0c2430','123c40','1c5a4c','2f7c56','56a066','90c880'],'autumn':['4a1a10','86300f','c25414','ee8a22','ffc04a','ffe79a'],
 'grass':['1c4a20','35741f','5fa222','98cc2e','d2ec54','f6ffa0'],'gold':['7a4a10','b07a14','e0a81c','ffd23a','ffe978','fffac0'],
 'white':['6a7890','98a6b8','c4d0da','e4ecf0','f8fcfc','ffffff'],'roof':['6a1c14','a0301a','d4502a','f27a3c','ffa860','ffd49a'],'blue_roof':['14305a','1e4c84','2f72b4','4c9ad8','84c4f0','c4e8ff'],
 'stone':['28303c','465060','6a7484','929cA8'.lower(),'b8c0c8','dfe4e6'],'sand':['8a5a24','bc8230','e2a83e','f8c95c','ffe08a','fff2bc'],'metal':['1a2030','343e54','58667e','8896aa','b8c4d0','eaf2f6'],
 'teal':['0a2c44','0e4c64','127684','20a4a4','5cd0c0','b4f4e0'],'tile':['0c2a5a','124a84','1a74ac','2ea4c8','76d4e0','ccf8f4'],'crystal':['1c0e4c','3a1c84','6430c0','9a5cec','ccA0ff'.lower(),'f4dcff'],'purple':['160c34','2a1858','46287e','6a40a4','966cc8','c8a4ec'],
}
def R(n):return np.array([hx(k) for k in RAMP[n]]) if isinstance(n,str) else np.array([hx(k) for k in n])
class Layer:
    def __init__(s,W,H,seed=1):s.W,s.H=W,H;s.rgb=np.zeros((H,W,3));s.on=np.zeros((H,W),bool);s.r=np.random.default_rng(seed);s.Y,s.X=np.mgrid[0:H,0:W];s.bay=bayer(H,W)
    # ── 모양 → 마스크
    def poly(s,p,ss=4):
        im=Image.new('L',(s.W*ss,s.H*ss),0);ImageDraw.Draw(im).polygon([(x*ss,y*ss) for x,y in p],fill=1);return np.asarray(im).reshape(s.H,ss,s.W,ss).sum((1,3))>ss*ss/2
    def rect(s,x0,y0,x1,y1):return (s.X>=x0)&(s.X<x1)&(s.Y>=y0)&(s.Y<y1)
    def disc(s,cx,cy,rx,ry=None):return np.hypot((s.X-cx)/rx,(s.Y-cy)/(ry or rx))<1
    def tube(s,P,Rw):
        P=np.array(P,float);n=max(2,int(np.abs(np.diff(P,axis=0)).sum()));t=np.linspace(0,1,len(P));u=np.linspace(0,1,n);x=np.interp(u,t,P[:,0]);y=np.interp(u,t,P[:,1]);w=np.interp(u,np.linspace(0,1,len(Rw)),Rw);m=np.zeros((s.H,s.W),bool)
        for a,b,c in zip(x,y,w):
            y0,y1,x0,x1=int(max(0,b-c-1)),int(min(s.H,b+c+2)),int(max(0,a-c-1)),int(min(s.W,a+c+2))
            if y1>y0 and x1>x0:m[y0:y1,x0:x1]|=np.hypot(s.X[y0:y1,x0:x1]-a,s.Y[y0:y1,x0:x1]-b)<=c
        return m
    # ── 칠하기
    def put(s,m,col):
        c=np.asarray(col,float);s.rgb[m]=c[m] if c.ndim==3 else c;s.on|=m
    def outline(s,m,col=INK,inner=True,sides='all'):
        e=np.zeros_like(m)
        for d,ax in((1,0),(-1,0),(1,1),(-1,1)):
            sh=np.roll(m,d,ax)
            if ax==0:sh[0 if d==1 else -1]=True   # 화면 끝은 외곽선이 아니다
            else:sh[:,0 if d==1 else -1]=True
            e|=m&~sh
        if inner:s.rgb[e]=col;s.on|=e
        return e
    def runs(s,m,dx,dy,mx=30):
        n=np.full(m.shape,mx);
        for k in range(mx,0,-1):
            y=np.round(s.Y+dy*k).astype(int);x=np.round(s.X+dx*k).astype(int);ok=(y>=0)&(y<s.H)&(x>=0)&(x<s.W);o=np.ones(m.shape,bool);o[ok]=m[y[ok],x[ok]];n[~o]=k
        return n
    def blob(s,m,ramp,light=(-.5,-1),line=INK,mx=26,lo=0,hi=5):
        """둥근 덩어리: 빛 받는 쪽부터 단으로 어두워진다"""
        c=R(ramp);L=np.hypot(*light);up=s.runs(m,light[0]/L,light[1]/L,mx);dn=s.runs(m,-light[0]/L,-light[1]/L,mx);u=up/np.maximum(1,up+dn)+(s.bay-.5)*.13;k=np.select([(up<=1),u<.20,u<.42,u<.70,u<.90],[hi,hi-1,hi-2,max(lo,hi-3),max(lo,hi-4)],lo);k=np.where((up+dn<5)&(k<2),2,k);col=c[np.clip(k,0,len(c)-1)];s.put(m,col)
        if line is not None:s.outline(m,line)
    def stones(s,m,ramp,cell=(17,13),seed=3,line=INK,light=(-.55,-.85),gap=1.1,crack=.4):
        """돌무더기·절벽: 불규칙한 돌을 맞물리고 돌마다 왼쪽 위를 밝힌다"""
        r=np.random.default_rng(seed);c=R(ramp);cw,ch=cell;P=[]
        for j in range(-1,int(s.H/ch)+2):
            for i in range(-1,int(s.W/cw)+2):P.append(((i+.5*(j%2)+r.uniform(-.32,.32))*cw,(j+r.uniform(-.30,.30))*ch,r.uniform(.85,1.2),r.uniform(-.6,.6)))
        P=np.array(P);y0,y1=np.nonzero(m.any(1))[0][[0,-1]];x0,x1=np.nonzero(m.any(0))[0][[0,-1]];Y,X=s.Y[y0:y1+1,x0:x1+1],s.X[y0:y1+1,x0:x1+1];K=P[(P[:,1]>y0-2*ch)&(P[:,1]<y1+2*ch)&(P[:,0]>x0-2*cw)&(P[:,0]<x1+2*cw)]
        D=np.stack([np.hypot((X-a)/cw,(Y-b)/ch)/w+.10*np.sin(X*.7+a)*np.sin(Y*.6+b) for a,b,w,_ in K]);o=np.argsort(D,0);d1=np.take_along_axis(D,o[:1],0)[0];d2=np.take_along_axis(D,o[1:2],0)[0];own=o[0];e=(d2-d1)
        q=K[own];nx=(X-q[...,0])/cw;ny=(Y-q[...,1])/ch;l=-(nx*light[0]+ny*light[1])*-1.;l=(nx*light[0]+ny*light[1])*1.5+q[...,3]*.35+(s.bay[y0:y1+1,x0:x1+1]-.5)*.22;k=np.select([l>.62,l>.26,l>-.10,l>-.46],[5,4,3,2],1);k=np.where((e<.17)&(l>.1)&(k<4),np.minimum(4,k+1),k)
        col=c[k];col[e<.075*gap]=c[0]*.75;cr=np.zeros((s.H,s.W,3));cr[y0:y1+1,x0:x1+1]=col;s.put(m,cr)
        if line is not None:s.outline(m,line)
    def bricks(s,m,ramp,bw=9,bh=6,seed=4,line=INK,jitter=1):
        r=np.random.default_rng(seed);c=R(ramp);row=s.Y//bh;off=(row%2)*(bw//2);col=(s.X+off)//bw;v=((np.sin(row*12.9898+col*78.233+seed)*43758.5453)%1);yy=s.Y%bh;xx=(s.X+off)%bw;k=np.where(v<.22,2,np.where(v>.80,4,3))*jitter+(1-jitter)*3;k=np.where(yy==1,np.minimum(5,k+1),k);k=np.where((xx==1)&(yy>0),np.minimum(5,k+1),k);k=np.where(yy==bh-1,k-1,k);k=np.where((yy==0)|(xx==0),0,k);s.put(m,c[np.clip(k,0,5)])
        if line is not None:s.outline(m,line)
    def planks(s,x0,y0,x1,y1,ramp='plank',h=6,seed=5,vertical=False,line=INK,nails=True,mask=None):
        r=np.random.default_rng(seed);c=R(ramp);m=s.rect(x0,y0,x1,y1)
        if mask is not None:m&=mask
        A,B=(s.X-x0,s.Y-y0) if vertical else (s.Y-y0,s.X-x0);L=(y1-y0) if vertical else (x1-x0);n=A//h;t=A%h;v=((np.sin(n*37.7+seed*3.1)*4375.85)%1);k=np.where(v<.3,2,np.where(v>.72,4,3)).astype(int)
        g=((np.sin(np.floor(B/5.)*17.3+A*91.7+seed)*3758.5)%1);g2=((np.sin(np.floor((B+3)/9.)*7.7+A*31.9+seed)*975.3)%1);k=np.where(g<.13,k-1,k);k=np.where(g2>.90,k+1,k);k=np.where(t==1,k+1,k);k=np.where(t==h-1,k-1,k);k=np.where(t==0,0,k);col=c[np.clip(k,0,5)];s.put(m,col)
        if nails:
            for q in range(int(((x1-x0) if vertical else (y1-y0))/h)+1):
                for e in(2,L-3):
                    x,y=(x0+q*h+h//2,y0+e) if vertical else (x0+e,y0+q*h+h//2)
                    if 0<=x<s.W and 0<=y<s.H and m[y,x]:s.rgb[y,x]=c[0]
        if line is not None:s.outline(m,line)
    def post(s,x,y0,y1,w=8,ramp='wood',seed=6,cap=True,rope=None,line=INK):
        c=R(ramp);m=s.rect(x,y0,x+w,y1);u=(s.X-x)/max(1,w-1);k=np.select([u<.16,u<.42,u<.66,u<.86],[3,4,3,2],1);g=((np.sin(np.floor(s.Y/6.)*13.7+s.X*71.3+seed)*3758.5)%1);k=np.where(g<.16,k-1,k);k=np.where(g>.93,k+1,k);s.put(m,c[np.clip(k,0,5)])
        if cap:
            t=s.rect(x,y0,x+w,y0+2);s.put(t,c[5]);s.put(s.rect(x+1,y0+2,x+w-1,y0+3),c[2])
        s.outline(m,line)
        if rope:
            for i in range(3):yy=rope+i*2;s.put(s.rect(x-1,yy,x+w+1,yy+2),hx('e8d6a0'));s.put(s.rect(x-1,yy+1,x+w+1,yy+2),hx('a48444'))
            s.outline(s.rect(x-1,rope,x+w+1,rope+6),line)
    def tuft(s,cx,cy,rad,ramp,seed,line=True,lo=0):
        """이파리 한 뭉치"""
        r=np.random.default_rng(seed);c=R(ramp);a=np.arctan2(s.Y-cy,s.X-cx);e=1+.13*np.sin(a*7+seed)+.09*np.sin(a*13+seed*2);d=np.hypot(s.X-cx,(s.Y-cy)*1.18)/(rad*e);m=d<1
        l=(-(s.X-cx)*.5-(s.Y-cy))/rad+(s.bay-.5)*.35+.28*np.sin(s.X*1.9+seed)*np.sin(s.Y*1.7+seed*3);k=np.select([l>.62,l>.22,l>-.22,l>-.62],[4,3,2,1],0);k=np.where((l>.74)&((s.X*3+s.Y*5+seed)%7==0),5,k);s.put(m,c[np.maximum(lo,k)])
        if line:s.outline(m,c[0]*.62)
        return m
    def foliage(s,cx,cy,rx,ry,ramp='leaf',seed=7,n=26,rad=(6,11)):
        r=np.random.default_rng(seed);L=[]
        for i in range(n):
            a=r.random()*2*np.pi;q=np.sqrt(r.random());L.append((cx+np.cos(a)*q*rx,cy+np.sin(a)*q*ry,r.uniform(*rad)))
        L.sort(key=lambda p:-p[1]);
        for i,(x,y,q) in enumerate(L):s.tuft(x,y,q,ramp,seed*31+i)
    def moss(s,m,ramp='moss',drip=(2,9),p=.9,seed=8,rows=None):
        """윗면에 앉아 아래로 늘어진 이끼. m=이끼가 앉을 덩어리"""
        r=np.random.default_rng(seed);top=m&~np.roll(m,1,0);c=R(ramp);n=np.interp(np.arange(s.W),np.arange(0,s.W+5,5),r.random(len(np.arange(0,s.W+5,5))));f=r.random(s.W)
        for y,x in zip(*np.nonzero(top)):
            if y<1 or (rows and not rows[0]<=y<rows[1]) or n[x]>p:continue
            L=int(drip[0]+(drip[1]-drip[0])*(n[(x*3)%s.W]*.6+f[x]*.6))
            for d in range(-1,L):
                if 0<=y+d<s.H and (d<0 or m[y+d,x]):k=5 if d<0 and f[x]>.5 else 4 if d<1 else 3 if d<L*.45 else 2 if d<L-1 else 0;s.rgb[y+d,x]=c[k];s.on[y+d,x]=True
    def grass(s,x0,x1,y,ramp='grass',h=(2,6),seed=9,dens=.8):
        r=np.random.default_rng(seed);c=R(ramp)
        for x in range(int(x0),int(x1)):
            if r.random()>dens or not 0<=x<s.W:continue
            t=int(r.integers(h[0],h[1]+1));b=r.integers(-1,2)
            for d in range(t):
                xx=x+(b if d>t*.6 else 0)
                if 0<=xx<s.W and 0<=y-d<s.H:s.rgb[y-d,xx]=c[min(5,1+int(d/t*4.9))];s.on[y-d,xx]=True
    def line_(s,x0,y0,x1,y1,col,w=1,sag=0):
        n=int(max(abs(x1-x0),abs(y1-y0)))+1
        for t in np.linspace(0,1,n+1):
            x=int(round(x0+(x1-x0)*t));y=int(round(y0+(y1-y0)*t+sag*4*t*(1-t)))
            for d in range(w):
                if 0<=x<s.W and 0<=y+d<s.H:s.rgb[y+d,x]=col if not isinstance(col,str) else hx(col);s.on[y+d,x]=True
    def dots(s,pts,col,w=1,h=1):
        for x,y in pts:s.put(s.rect(int(x),int(y),int(x)+w,int(y)+h),hx(col) if isinstance(col,str) else col)
    # ── 자주 쓰는 물건
    def ridge(s,peaks,base,ramp,seed=10,rough=1.,facet=1.,line=None):
        """산줄기: peaks=[(x,y,왼쪽 기울기,오른쪽 기울기)]. 봉우리마다 뾰족하고, 능선 한쪽은 볕, 한쪽은 그늘. 앞 봉우리(목록 뒤쪽)가 뒤를 가린다"""
        r=np.random.default_rng(seed);c=R(ramp) if isinstance(ramp,str) else np.array([hx(k) for k in ramp]);al=np.zeros((s.H,s.W),bool)
        def nz(n,step,amp):return np.interp(np.arange(n),np.arange(0,n+step,step),r.normal(0,amp,len(np.arange(0,n+step,step))))
        for i,(px,py,sl,sr) in enumerate(peaks):
            d=s.X-px;ad=np.abs(d);w1=nz(s.W+4,5,1.3*rough);w2=nz(s.W+4,2,.55*rough);bump=nz(s.W+4,23,2.2*rough);top=py+np.where(d<0,-d*sl,d*sr)+(w1+w2)[s.X]*np.clip(ad/6,0,1)+bump[s.X]*np.clip(ad/22,0,1);m=(s.Y>=np.round(top))&(s.Y<base)
            h=s.Y-py;rw=np.cumsum(r.normal(0,.55,s.H+60));jg=nz(s.H+60,3,1.5);hh=np.clip(h,0,s.H+59).astype(int);rx=d-rw[hh]*1.2-jg[hh]*np.clip(h/8,0,1);lit=rx>0
            n1=nz(900,4,1.8);n2=nz(900,7,2.6);A=(h-1.25*rx);B=(h+1.25*rx);P=(19,23,17)[i%3];ea=((A+n1[np.clip(h+s.X,0,899).astype(int)]+n2[np.clip(s.X*2+30,0,899).astype(int)])%P)/P;eb=((B+n2[np.clip(h+s.X+90,0,899).astype(int)]+n1[np.clip(s.X*2+80,0,899).astype(int)])%(P+4))/(P+4)
            k=np.where(lit,np.where(ea<.40,3,np.where(ea<.58,2,np.where(ea<.80,3,4))),np.where(eb<.30,2,np.where(eb<.70,1,0)));k=np.where(np.abs(rx)<1,4,k);k=np.where(lit&(h<6),4,k);s.put(m,c[np.clip(k,0,len(c)-1)]);al|=m
            if line is not None:e=m&~np.roll(m,1,0);s.rgb[e]=hx(line)
        return al
    def house(s,x,y,w,h,roof='roof',wall='white',seed=1,win=None,chim=True,door=False):
        """x,y = 왼쪽 아래. 작은 집"""
        c=R(wall);rf=R(roof);b=s.rect(x,y-h,x+w,y);s.put(b,c[4]);s.put(s.rect(x+int(w*.68),y-h,x+w,y),c[2]);s.put(s.rect(x,y-1,x+w,y),c[1]);s.outline(b)
        rh=max(4,int(h*.75));p=s.poly([(x-2,y-h+1),(x+w*.22,y-h-rh),(x+w*.80,y-h-rh),(x+w+2,y-h+1)]);s.put(p,rf[3]);
        for i in range(0,rh,2):s.put(p&(s.Y==y-h-rh+i+1),rf[2])
        s.put(p&(s.Y<=y-h-rh+1),rf[5]);s.put(p&(s.X<x+w*.25),rf[4]);s.outline(p)
        if chim:q=s.rect(x+int(w*.66),y-h-rh-4,x+int(w*.66)+3,y-h-rh+2);s.put(q,rf[1]);s.outline(q);
        W_=win or [(int(w*.22),int(h*.30)),(int(w*.52),int(h*.30))]
        for a,b_ in W_:q=s.rect(x+a,y-h+b_+1,x+a+3,y-h+b_+4);s.put(q,hx('3a5a80'));s.put(s.rect(x+a,y-h+b_+1,x+a+1,y-h+b_+2),hx('b8e0f8'))
        if door:q=s.rect(x+int(w*.40),y-5,x+int(w*.40)+3,y);s.put(q,hx('7a4420'))
        return [(x+a,y-h+b_+1) for a,b_ in W_]
    def lantern(s,x,y,hang=6,lit='ffd86a'):
        """x,y = 등 윗부분 가운데"""
        s.line_(x,y-hang,x,y,INK);g=s.rect(x-4,y+3,x+5,y+13);s.put(g,hx(lit));s.put(s.rect(x-1,y+4,x+2,y+12),hx('fff6cc'));s.put(s.rect(x-4,y+3,x-3,y+13),hx('8a5a20'));s.put(s.rect(x+4,y+3,x+5,y+13),hx('8a5a20'))
        cap=s.poly([(x-6,y+4),(x-3,y),(x+4,y),(x+7,y+4)]);s.put(cap,hx('38424e'));s.outline(cap);s.outline(g);b=s.rect(x-5,y+12,x+6,y+15);s.put(b,hx('38424e'));s.outline(b)
    def boulder(s,cx,cy,rx,ry,ramp='rock',seed=1):
        r=np.random.default_rng(seed);a=np.arctan2((s.Y-cy)/ry,(s.X-cx)/rx);e=1+.10*np.sin(a*3+seed)+.06*np.sin(a*5+seed*2.3);m=(np.hypot((s.X-cx)/rx,(s.Y-cy)/ry)<e)&(s.Y<cy+ry*.72);c=R(ramp);l=(-(s.X-cx)/rx*.55-(s.Y-cy)/ry*.95)+(s.bay-.5)*.22+.12*np.sin(s.X*.5+seed)*np.sin(s.Y*.6);k=np.select([l>.78,l>.42,l>.02,l>-.38],[5,4,3,2],1);s.put(m,c[k])
        for i in range(2+int(rx/9)):   # 금
            x=cx+r.uniform(-.5,.5)*rx;y=cy-r.uniform(.0,.6)*ry
            for j in range(int(ry*.55)):
                xi,yi=int(x),int(y+j)
                if 0<=xi<s.W and 0<=yi<s.H and m[yi,xi]:s.rgb[yi,xi]=c[0]
                x+=r.choice([-1,0,0,1])
        s.outline(m);return m
def _add(cls):
    def karst(s,x,top,base,w,ramp,seed,moss=True,mr='moss'):
        """돌기둥 봉우리: 위가 평평하고 세로 결이 진 카르스트 기둥"""
        r=np.random.default_rng(seed);n=(base-top)//7+3;ys=np.linspace(top,base,n);lw=w/2*(.72+.42*np.linspace(0,1,n)**.7)+r.normal(0,w*.045,n);rw=w/2*(.70+.46*np.linspace(0,1,n)**.8)+r.normal(0,w*.045,n);lw[0]*=.72;rw[0]*=.72
        m=s.poly([(x-a,y) for a,y in zip(lw,ys)]+[(x+a,y) for a,y in zip(rw[::-1],ys[::-1])]);c=R(ramp);u=(s.X-x)/(w*.62);nz=np.interp(np.arange(s.H),np.arange(0,s.H+9,9),r.normal(0,1.6,len(np.arange(0,s.H+9,9))));col=(s.X+nz[s.Y]+.0)/ (w/9.);f=col%1;v=(np.sin(np.floor(col)*12.9+seed)*4375.5)%1
        k=np.select([u<-.45,u<-.05,u<.35,u<.7],[3,3,2,2],1)+np.where(v>.66,1,np.where(v<.25,-1,0));k=np.where(f<.20,k-1,k);k=np.where((f>.24)&(f<.42)&(u<.4),k+1,k);g=(np.sin(np.floor(s.Y/11.+v*3)*7.7+np.floor(col)*3.1+seed)*913.7)%1;k=np.where((s.Y+(v*11).astype(int))%11==0,np.where(g>.4,k-1,k),k);s.put(m,c[np.clip(k,0,5)]);s.outline(m,c[0]*.8)
        if moss:
            s.moss(m,mr,(int(3+w*.10),int(8+w*.36)),1.,seed+1,rows=(0,int(top+10)));
            for i in range(int(3+w/12)):
                y=r.uniform(top+16,base-24);h=r.uniform(.3,.9);xx=x+(r.uniform(-.38,.38))*w
                q=s.disc(xx,y,w*.16*h+3,2.4)&m;s.put(q,R(mr)[3]);
                for a,b in zip(*np.nonzero(q&~np.roll(q,-1,0))):
                    for d in range(int(r.integers(1,7))):
                        if a+d<s.H and m[a+d,b]:s.rgb[a+d,b]=R(mr)[2 if d<3 else 1]
                s.put(q&~np.roll(q,1,0),R(mr)[4])
        return m
    def island(s,cx,y,w,h,ramp='rock',seed=3):
        """떠 있는 섬: 윗면은 풀밭, 아래는 거꾸로 선 바위"""
        r=np.random.default_rng(seed);p=[(cx-w/2,y)]
        for i in range(1,9):u=i/9;p.append((cx-w/2+w*u,y+h*np.sin(np.pi*u)**.75*(.72+.5*r.random())))
        p.append((cx+w/2,y));p+=[(cx+w*.34,y-3),(cx,y-5),(cx-w*.36,y-3)];m=s.poly(p);s.stones(m,ramp,(11,9),seed);s.moss(m,'moss',(3,8),1.,seed+1);return m
    def vines(s,x0,x1,y,L=(12,40),ramp='moss',seed=5,gap=6):
        r=np.random.default_rng(seed);c=R(ramp);x=x0
        while x<x1:
            n=int(r.uniform(*L));xx=x
            for d in range(n):
                xx=x+1.4*np.sin(d*.23+x)
                for q,k in((0,2),(1,3 if d%3 else 4)):
                    a,b=int(y+d),int(xx)+q
                    if 0<=a<s.H and 0<=b<s.W:s.rgb[a,b]=c[k];s.on[a,b]=True
                if d%4==1:
                    b=int(xx)+(-2 if (d//4)%2 else 2)
                    for q in(0,1):
                        if 0<=b+q<s.W and 0<=int(y+d)<s.H:s.rgb[int(y+d),b+q]=c[4];s.on[int(y+d),b+q]=True
            x+=r.uniform(.6,1.5)*gap
    def pine_tree(s,P,Rw,pads,ramp='pine',bark='oldwood',seed=3):
        """굽은 소나무: 줄기 중심선과 솔잎 받침들"""
        m=s.tube(P,Rw);s.blob(m,bark,light=(-1,-.4),mx=12)
        for i,(x,y,rx,ry) in enumerate(pads):s.foliage(x,y,rx,ry,ramp,seed+i*5,int(5+rx*.45),(3.5,6))
    for f in(karst,island,vines,pine_tree):setattr(cls,f.__name__,f)
_add(Layer)
def _add2(cls):
    def tiles(s,m,ramp='tile',n=5,seed=3,line=INK,pattern=None,gold='ffd35a',base=3):
        """네모 타일: 칸마다 밝기가 조금씩 다르고 줄눈이 있다. pattern='check'|'star'"""
        c=R(ramp);a,b=s.X//n,s.Y//n;v=((np.sin(a*12.9+b*78.2+seed)*43758.5)%1);k=np.where(v<.2,base-1,np.where(v>.84,base+1,base))
        if pattern=='check':k=np.where((a+b)%2==0,k+1,k-1)
        k=np.where((s.X%n==1)|(s.Y%n==1),k+1,k);k=np.where((s.X%n==0)|(s.Y%n==0),1,k);col=c[np.clip(k,0,5)]
        if pattern=='star':q=((a%4==1)&(b%4==1));q2=(np.abs((s.X%(4*n))-1.5*n)+np.abs((s.Y%(4*n))-1.5*n))<n*.9;col=np.where(q2[...,None],hx(gold),col)
        s.put(m,col)
        if line is not None:s.outline(m,line)
    def band(s,m,y,h,seed=1,cols=('1a74ac','ffd35a','f8fcfc'),line=True):
        """무늬 띠: 마름모와 점"""
        q=m&(s.Y>=y)&(s.Y<y+h);s.put(q,hx(cols[2]));z=np.abs((s.X+seed)%h-h//2)+np.abs(s.Y-y-h//2);s.put(q&(z<h*.42),hx(cols[0]));s.put(q&(z<h*.16),hx(cols[1]));s.put(q&((s.Y==y)|(s.Y==y+h-1)),hx('e0a81c'));
        if line:s.put(q&(s.Y==y+h-1),hx('8a5a14'))
    def dome(s,cx,base,rx,ry,ramp='tile',seed=2,ribs=5,gold=True):
        """양파 돔"""
        t=(base-s.Y)/ry;hw=np.where((t>=0)&(t<=1),rx*np.sqrt(np.clip(1-np.clip(t*1.02-.02,0,1)**2.1,0,1))*(1+.10*np.sin(np.clip(t,0,1)*np.pi)),-1);m=np.abs(s.X-cx)<=hw;u=(s.X-cx)/np.maximum(1,hw);c=R(ramp);k=np.select([u<-.62,u<-.18,u<.26,u<.66],[3,4,3,2],1)+np.where((s.bay>.62)&(np.abs(u+.4)<.15),1,0)
        rb=np.abs(((np.arcsin(np.clip(u,-1,1))/np.pi+.5)*ribs)%1-.5)>.44;k=np.where(rb,np.maximum(0,k-2),k);s.put(m,c[np.clip(k,0,5)])
        if ry>=14:
            q=m&((s.Y-base+int(ry*.42))%int(max(6,ry*.36))==0);s.put(q,c[1]);
        if gold:s.put(m&(s.Y>=base-2),hx('ffd35a'));s.put(m&(s.Y==base-1),hx('b07a14'))
        s.outline(m)
        for d,w in((0,1),(2,2),(5,1),(7,1)):y=int(base-ry-d-1);s.put(s.rect(cx-w+(w>1),y-1,cx+w,y+1),hx('ffd35a' if d!=0 else 'e0a81c'))
        return m
    def keyhole(s,cx,base,w,h,dark='0c2a4a',rim='f8fcfc',gold=True):
        """열쇠구멍 모양 아치"""
        r=w/2;top=base-h+r;m=((np.hypot(s.X-cx,s.Y-top)<r)|((np.abs(s.X-cx)<r*.86)&(s.Y>=top)&(s.Y<base)));o=((np.hypot(s.X-cx,s.Y-top)<r+2.2)|((np.abs(s.X-cx)<r*.86+2.2)&(s.Y>=top)&(s.Y<base)));s.put(o,hx(rim))
        if gold:s.put(o&~m&((s.X+s.Y)%4==0),hx('ffd35a'))
        s.outline(o);s.put(m,hx(dark));return m
    def column(s,x,y0,y1,w=9,cols=('f8fcfc','2ea4c8'),spiral=True,seed=1):
        m=s.rect(x,y0+5,x+w,y1-5);u=(s.X-x)/max(1,w-1);z=((s.Y+(s.X-x)*(1 if spiral else 0))//4)%2==0;c0,c1=hx(cols[0]),hx(cols[1]);sh=np.select([u<.2,u<.55,u<.8],[1.,1.02,.86],.66)[...,None];s.put(m,np.where(z[...,None],c0,c1)*sh);s.outline(m)
        for a,b,e in((y0,y0+3,3),(y0+3,y0+6,1),(y1-6,y1-3,1),(y1-3,y1,3)):q=s.rect(x-e,a,x+w+e,b);s.put(q,hx('ffd35a'));s.put(s.rect(x-e,b-1,x+w+e,b),hx('b07a14'));s.outline(q)
    for f in(tiles,band,dome,keyhole,column):setattr(cls,f.__name__,f)
_add2(Layer)
