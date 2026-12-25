# 장면 합치기: 하늘, 멀고 가까운 땅, 물비침, 물속, 도트로 찍기
import copy
from props import *
def grad_y(h,stops):
    """[(y, 색)...] 세로 색 번짐"""
    ys=np.array([a for a,_ in stops],float);cs=np.array([C(c) for _,c in stops]);y=(np.arange(h)+.5)/S;return np.stack([np.interp(y,ys,cs[:,i]) for i in range(3)],-1).astype(np.float32)
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.-.47
def dither(img,step=1/28.):
    """부드러운 번짐을 도트 무늬로"""
    h,w=img.shape[:2];b=np.tile(B4,(h//4+1,w//4+1))[:h,:w,None];return np.clip(np.round(img/step+b)*step,0,1)
def cumulus(g,x,y,w,h,seed,z,n=34,alb='ffffff',fog=0.,flat=.30,thin=0.,soft=2.6,warp=(9.,7.),ragged=0.):
    """뭉게구름: 공 여러 개를 합친 높이로 음영"""
    r=np.random.default_rng(seed);q=g.box(x-w*.62,y-h*1.25,x+w*.62,y+h*.35)
    if q is None:return
    a_,b_=warp;wx,wy=q.X+(fbm(q.X,q.Y,a_,a_*.9,seed+1,2)-.5)*b_,q.Y+(fbm(q.X,q.Y,a_,a_*.9,seed+2,2)-.5)*b_*.86;Z=np.full(q.X.shape,-1.,np.float32)
    for i in range(n):
        t=r.uniform(-1,1);env=(1-abs(t)**1.7);a=x+t*w*.5;R=h*(.17+.27*env*r.uniform(.55,1.15));b=y-R*.35-env*h*r.uniform(0,.62);d=(wx-a)**2+((wy-b)*1.08)**2;Z=np.maximum(Z,np.sqrt(np.clip(R*R-d,0,None))+r.uniform(0,2)*(d<R*R)-1.*(d>=R*R))
    m=(Z>0)&(wy+(fbm(q.X,q.X*0,w*.13,1,seed+3,3)-.5)*h*ragged<y+h*.10);Zs=cv2.GaussianBlur(np.where(m,Z,0),(0,0),soft);gy,gx=np.gradient(Zs);q=q.sub(m);k=sm(y-h*.55,y+h*.12,wy);g.put(q,mixc(alb,'b8c4e8',k*.55),(-gx*1.2,-gy*1.2-.12,.75),z+Z*.4,1-.25*k,fog,line=0,thin=thin)
class Scene:
    W,H=540,1320
    def __init__(s,HZ,WL,W=540,H=1320):s.HZ,s.WL,s.W,s.H=HZ,WL,W,H;s.g=G(W,WL+4);s.u=G(W,H)
    def sky(s,stops,stars=0,seed=5,haze=None):
        h=(s.WL+4)*S;im=np.repeat(grad_y(h,stops)[:,None],s.W*S,1)
        if haze:c,a,y,b=haze;im=im*(1-(a*np.exp(-((s.g.Y-y)/b)**2))[...,None])+C(c)*(a*np.exp(-((s.g.Y-y)/b)**2))[...,None]
        return im
    def water(s,above,near,stops,refl=(.60,.12),ripple=1.,spark='ffffff',seed=60,spark_a=.12,dark_a=.06,sunx=None,sunc='fff0c0',edge='d8f8ff',shadow=(),smear=0.):
        """물낯: 위 풍경을 뒤집어 흔들리게 비춘다"""
        g=s.g;j0=s.HZ*S;h=g.h-j0;YY,XX=np.mgrid[0:h,0:g.w].astype(np.float32);x,d=XX/S,YY/S;t=d/(s.WL-s.HZ);src=cv2.GaussianBlur(above,(0,0),1.,sigmaY=2.2)
        # 잔물결: 앞으로 올수록 물결이 크고 성기다
        sy=1.+2.6*t;wd=1+1.6*t;n1=fbm((x-270)/wd,d/sy,15,1.05,seed,2)-.5;n2=fbm((x-270)/wd,d/sy,38,1.9,seed+3,2)-.5;ox=(n1*7+n2*9)*(.25+t*1.6)*ripple;oy=(n1*9+n2*5)*(.2+t*1.5)*ripple;sj=j0-1-(d*1.18+oy)*S;R=sum(cv2.remap(src,XX+ox*S*(1+.5*q),np.clip(sj+q*smear*d*S,0,j0-1).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE) for q in ((-1.5,-.9,-.3,.3,.9,1.5) if smear else (0,)))/(6 if smear else 1)   # smear=멀리 비칠수록 위아래로 번지는 정도
        base=np.repeat(grad_y(h,[(a*(s.WL-s.HZ),c) for a,c in stops])[:,None],g.w,1);f=np.clip(refl[0]+(refl[1]-refl[0])*sm(0,1,t)+n1*.42,0,1)[...,None];im=base*(1-f)+R*f
        st=fbm((x-270)/wd,d/sy,26,.8,seed+9,2);k1=sm(.665,.69,st)*(1-.55*t);k2=sm(.33,.30,st)*(1-.4*t);im=im*(1-(k2*dark_a*3)[...,None])+C(spark)*(k1*spark_a)[...,None]
        if sunx is not None:gl=np.exp(-((x-sunx+n2*26)/(13+36*t))**2)*sm(.50,.58,fbm((x-270)/wd,d/sy,13,.95,seed+12,2));gl=gl*(.78-.46*t);im=im*(1-gl[...,None])+C(sunc)*gl[...,None]
        for x0,x1,y0,y1,a in shadow:   # 데크 밑 그늘
            yy=d+s.HZ+n2*10;k=sm(x0-6,x0+4,x+n1*14)*sm(x1+6,x1-4,x+n1*22)*sm(y0-3,y0+5,yy)*sm(y1+3,y1-8,yy);im=im*(1-(k*a)[...,None])
        im[d<1.]=im[d<1.]*.25+C(edge)*.75;im[(d>=1.)&(d<2.)]=im[(d>=1.)&(d<2.)]*.72+C(edge)*.28;return im,n1,n2
    def under_bg(s,stops,seed=80,beams=0.):
        g=s.u;im=np.repeat(grad_y(g.h,stops)[:,None],g.w,1);n=fbm(g.X,g.Y,90,40,seed,3)-.5;return im*(1+n*.10)[...,None]
    def sink(s,paint,y0,y1):
        """물속으로 내려가며 희미해지다 사라지는 것(다리 기둥, 물가 벼랑). paint(판)으로 따로 그려 두고, y0부터 옅어져 y1에서 없어진다. 물속의 나머지를 다 그린 뒤에 부른다"""
        if not hasattr(s,'legs'):s.legs=copy.deepcopy(s.u);s.K=np.zeros(s.u.Z.shape,np.float32)
        g=s.legs;Z=g.Z.copy();paint(g);m=g.Z!=Z;s.K[m]=(sm(y1,y0,g.Y+(fbm(g.X,g.Y,34,60,83,3)-.5)*60)**1.2)[m]
    def under(s,ue,bg):
        """물속 그림: 깊어질수록 기둥과 벼랑이 물빛에 녹아든다"""
        p=lambda g:np.where((g.Z>-9e5)[...,None],shade(g,ue,fogmap=bg,ka=.75,shadow_len=7),bg);ui=p(s.u)
        return ui+(p(s.legs)-ui)*s.K[...,None] if hasattr(s,'legs') else ui
def shrink(rgb,a,cut=.5):
    A=down(a.astype(np.float32));c=down((rgb*a[...,None]).astype(np.float32))/np.maximum(A,1e-3)[...,None];m=A>cut;c=crisp(c,m);h,w=A.shape;return c+(np.tile(B4,(h//4+1,w//4+1))[:h,:w]*.020)[...,None],m
def finish(rgb,a,k=150,cut=.5):
    """작게 줄이고, 색 수를 줄이고, 가장자리를 딱 끊는다. → uint8 RGBA"""
    c,m=shrink(rgb,a,cut);q=quant(np.where(m[...,None],c,c[m].mean(0) if m.any() else 0),k);return np.dstack([(np.clip(q,0,1)*255+.5).astype(np.uint8),m.astype(np.uint8)*255])

def gaze(y,a,b,c0,c1):return C(c0)*(1-sm(a,b,y))[...,None]+C(c1)*sm(a,b,y)[...,None]
def stand(top,m,Z,items,WL,tone=.55):
    """물에 서 있거나 떠 있는 것의 제 그림자: (x0, x1, 밑선 y, 높이, 세기, 앞뒤 범위)"""
    for x0,x1,yb,h,a,(z0,z1) in items:
        i0,i1,j=max(0,int(x0*S)),min(top.shape[1],int(x1*S)),int(yb*S);n=min(int(h*S),top.shape[0]-j,j)
        if n<2:continue
        YY,XX=np.mgrid[0:n,0:i1-i0].astype(np.float32);d=YY/S;x=XX/S+x0;n1=fbm(x,d,12,1.3,771,2)-.5;ob=(m[j-n:j,i0:i1]&(Z[j-n:j,i0:i1]>=z0)&(Z[j-n:j,i0:i1]<=z1)).astype(np.float32);src=top[j-n:j,i0:i1].astype(np.float32);mx=XX+n1*(2.+d*.12)*S;my=n-1-YY-n1*1.5*S;R=cv2.remap(src*ob[...,None],mx,my,cv2.INTER_LINEAR);k=cv2.remap(ob,mx,my,cv2.INTER_LINEAR);R=R/np.maximum(k,1e-3)[...,None];free=~m[j:j+n,i0:i1];w=k*a*np.clip(1-d/h,0,1)**.8*free;top[j:j+n,i0:i1]=top[j:j+n,i0:i1]*(1-w[...,None])+R*tone*w[...,None]
    return top
def render(s,f,t):
    """한 시간대: s=전체 판, f=먼 풍경만 있는 판(물에 비칠 것), t=그때의 색. → 하늘, 땅(물·물속 포함) 그림"""
    e=t['env'];HZ,WL=s.HZ,s.WL;sky=s.sky(t['sky'],haze=t.get('haze'));fog=gaze(s.g.Y,HZ-150,HZ,e.fog,t['fog2']);sky=t['post_sky'](sky,s,t) if 'post_sky' in t else sky;ls=t.get('lights',());mk=t.get('mist',0.)
    F0=[g.F.copy() for g in (s.g,f.g)]
    if mk:
        for g in (s.g,f.g):g.F=np.where((g.Z<-5)&(g.Z>-9e5),1-(1-g.F)*(1-mk*np.exp(-np.clip(HZ-g.Y,0,None)/70.)*(.55+.9*fbm(g.X,g.Y,70,14,7,3))),g.F).astype(np.float32)
    img=shade(s.g,e,fogmap=fog,lights=ls);far=shade(f.g,e,fogmap=fog);fm=(f.g.Z>-9e5);ab=np.where(fm[...,None],far,sky);j=HZ*S
    wt,_,_=s.water(ab,None,**t['water']);m=s.g.Z>-9e5;top=np.where(m[...,None],img,sky);wm=(~m)&(s.g.Y>=HZ);top[j:][wm[j:]]=wt[wm[j:]]
    if 'stand' in t:top=stand(top,m,s.g.Z,t['stand'],WL)
    k=WL*S;full=s.under(t['uenv'],s.under_bg(t['deep']));full[:k]=top[:k];cov=np.ones(full.shape[:2],np.float32);cov[:j]=m[:j]
    w=np.abs(s.u.Y-WL-.5);full[w<1.]=full[w<1.]*.15+C(t['line'])*.85;w2=(s.u.Y>WL+1)&(s.u.Y<WL+3.2);full[w2]=full[w2]*.55+C(t['line'])*.45;s.g.F,f.g.F=F0;return sky,full,cov

def stars(h,w,seed,n=150,top=330):
    """별: 도트 한 칸짜리와 십자 모양 몇 개"""
    r=np.random.default_rng(seed);a=np.zeros((h,w,3),np.float32);top=top*S/DOT
    for i in range(n):
        x,y=int(r.uniform(2,w-2)),int(top*r.random()**1.25);k=r.choice([.35,.55,.8,1.],p=[.4,.3,.2,.1]);c=C(r.choice(['cfe4ff','ffffff','ffe8c0','b0ccff']));a[y,x]=c*k
        if k==1. and r.random()<.6:
            for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):a[min(h-1,y+dy),x+dx]=c*.42
    return a
def tidy(g,n=5):
    """아무 데도 붙지 않은 점(가는 풀 끝이 끊긴 부스러기)을 지운다"""
    A=(down((g.Z>-9e5).astype(np.float32))>.5).astype(np.uint8);k,l,st,_=cv2.connectedComponentsWithStats(A,connectivity=8);b=np.isin(l,[i for i in range(1,k) if st[i,4]<=n])
    if b.any():g.Z[cv2.resize(b.astype(np.uint8),(g.w,g.h),interpolation=cv2.INTER_NEAREST)>0]=-1e6
def merge(sky,land):a=land[...,3:]/255.;o=np.zeros(land.shape[:2]+(3,),np.float32);o[:sky.shape[0]]=sky;return o*(1-a)+land[...,:3]/255.*a
def water_mask(s,hide=()):
    """게임이 물결을 얹을 자리(흰색). 배·잔교·바위에는 번지지 않는다. hide=옅게 할 곳(x0, x1, y0, y1, 세기)"""
    u=s.u
    if s.HZ==s.WL:w=(u.Z<-9e5)&(u.Y>s.WL+3)
    else:w=np.zeros(u.Z.shape,bool);j=s.WL*S;w[:j]=((s.g.Z<-9e5)&(s.g.Y>s.HZ+1.5))[:j]
    a=(down(w.astype(np.float32))>.5).astype(np.float32)
    if s.HZ==s.WL and hasattr(s,'legs'):a*=1-down(s.K)
    yy,xx=np.mgrid[0:a.shape[0],0:a.shape[1]]*DOT/S
    n=(fbm(xx,yy,26,2.2,88,2)-.5)*44
    for x0,x1,y0,y1,k in hide:a*=1-k*sm(x1+26,x1-22,xx+n)*(xx>x0)*(yy>y0)*(yy<y1)
    return (a*255+.5).astype(np.uint8)
def export(mod,times=(0,1,2,3),k=190):
    """모듈(TIMES, make) 하나 → [(하늘 그림, 땅 RGBA)...]"""
    o=[];P=mod.make()
    for p in P:getattr(mod,'SPECKS',False) or tidy(p[0].g);tidy(p[0].u)
    mod.WATER=water_mask(P[0][0],getattr(mod,'HIDE',()))
    for i in times:
        p=P[1 if i>=2 else 0];t=mod.TIMES[i];sky,full,cov=mod.render(*p,t) if hasattr(mod,'render') else render(*p,t);sk=dither(down(sky.astype(np.float32)))
        k_=t.get('star',(.35,0.,0.,.9)[i])
        if k_:sk=np.clip(sk+stars(*sk.shape[:2],5,int(60+110*k_),t.get('star_top',330 if i==3 else 200))*k_,0,1)
        o.append((sk,finish(full,cov,k)))
    return o

def above(s,t):
    """물 위 풍경만: 하늘, 그림, 땅이 있는 자리"""
    e=t['env'];WL=s.WL;sky=s.sky(t['sky'],haze=t.get('haze'));fog=gaze(s.g.Y,*t.get('fogy',(WL-330,WL)),e.fog,t['fog2']);img=shade(s.g,e,fogmap=fog,lights=t.get('lights',()));m=s.g.Z>-9e5;top=np.where(m[...,None],img,sky)
    return sky,t['post'](s,top,m) if 'post' in t else top,m
def render_mirror(s,t):
    """물낯을 옆에서 보는 곳(계곡): 물 위 풍경이 물속으로 거꾸로 비치며 깊은 물빛에 잠긴다"""
    WL=s.WL;sky,top,m=above(s,t)
    j=WL*S;bg=s.under_bg(t['deep']);h=min(s.u.h-j,int(t.get('reach',330)*S));YY,XX=np.mgrid[0:h,0:s.u.w].astype(np.float32);d=YY/S;x=XX/S;a=.4+d*.030;n1=fbm(x,d/(1+d*.004),26,3.2,71,2)-.5;n2=fbm(x,d,60,9,72,2)-.5;src=cv2.GaussianBlur(top[:j],(0,0),1.1,sigmaY=1.8).astype(np.float32);R=cv2.remap(src,XX+(n1*5+n2*7)*a*S,np.clip(j-1-(d*1.02+(n1*4+n2*9)*a*.5)*S,0,j-1),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
    k=(t.get('refl',.62)*np.clip(1-d/t.get('reach',330),0,1)**1.35)*(1-.35*sm(.60,.66,fbm(x,d,30,2.4,73,2)));bg[j:j+h]=bg[j:j+h]*(1-k[...,None])+(R*.62+bg[j:j+h]*R*.75)*k[...,None]
    ui=s.under(t['uenv'],bg);ui[:j]=top[:j];cov=np.ones(ui.shape[:2],np.float32);cov[:j]=m[:j]
    if 'cover' in t:cov[:j]=np.maximum(cov[:j],t['cover'](s)[:j])
    w=np.abs(s.u.Y-WL-.5);ui[w<1.]=ui[w<1.]*.15+C(t['line'])*.85;w2=(s.u.Y>WL+1)&(s.u.Y<WL+3.2);ui[w2]=ui[w2]*.55+C(t['line'])*.45;return sky,ui,cov
