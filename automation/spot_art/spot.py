# 낚시터 배경 도트 엔진. 원래 그림의 평면 구도와 외곽선을 1칸 = 게임 논리 픽셀 1개로 다시 찍고,
# 층(하늘·땅·수면·물속·바닥)마다 새벽/낮/저녁/밤 색을 입혀 겹친다. 입체 계산은 쓰지 않는다.
import numpy as np
from PIL import Image,ImageFilter
ART='/home/claude/proj5/art/'
DAWN,DAY,DUSK,NIGHT=range(4)
LW=np.array([.3,.59,.11]);CW=np.array([.55,.77,.42])
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16+1/32
def hx(s):return np.array([int(s[i:i+2],16) for i in (0,2,4)],float)
def bayer(h,w):return np.tile(B4,(h//4+1,w//4+1))[:h,:w]
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def palette(px,n):
    q=(px>>3).astype(int);u,inv,cnt=np.unique(q[:,0]*1024+q[:,1]*32+q[:,2],return_inverse=True,return_counts=True)
    m=np.stack([np.bincount(inv,px[:,k])/cnt for k in range(3)],1);keep=cnt>=min(6,max(1,cnt.max()//50));m=m[keep]
    w=cnt[keep]**.42*(1+1.2*(m.max(1)-m.min(1))/255);L=m*CW;n=min(n,len(L));c=[L[w.argmax()]];d=((L-c[0])**2).sum(1)
    for _ in range(n-1):i=(d*w).argmax();c.append(L[i]);d=np.minimum(d,((L-L[i])**2).sum(1))
    c=np.array(c)
    for _ in range(14):
        a=((L[:,None]-c[None])**2).sum(2).argmin(1)
        for k in range(n):
            o=a==k
            if o.any():c[k]=(L[o]*w[o,None]).sum(0)/w[o].sum()
    return c/CW
def redot(im,W,H,n,mask=None,dark=1.4,sharp=60):
    """im(원본) → HxW 색 번호와 팔레트. 칸 안에서 가장 많은 색을 고르고 어두운 외곽선에 무게를 준다."""
    a=np.asarray(im.convert('RGB').filter(ImageFilter.UnsharpMask(1.0,sharp,0))).astype(int);h,w=a.shape[:2]
    p=palette((a if mask is None else a[mask]).reshape(-1,3),n);n=len(p);pp=p*CW;idx=np.zeros((h,w),int)
    for r in range(0,h,64):idx[r:r+64]=((a[r:r+64].astype(float)*CW)[:,:,None]-pp[None,None]).__pow__(2).sum(3).argmin(2)
    wt=np.where((p@LW)<48,1.,1.)+(p.max(1)-p.min(1))/255*.25;dk=(p@LW)<48
    ys=np.minimum((np.arange(h)+.5)*H/h,H-1).astype(int);xs=np.minimum((np.arange(w)+.5)*W/w,W-1).astype(int);cell=ys[:,None]*W+xs[None]
    D=dark if np.ndim(dark) else np.full(H,float(dark));wm=wt[idx]*np.where(dk[idx],D[ys][:,None],1.)
    if mask is not None:wm=wm*(mask+.0001)
    v=np.bincount((cell*n+idx).ravel(),wm.ravel(),minlength=W*H*n).reshape(H,W,n);o=v.argmax(2)
    q=o.copy()   # 혼자 튀는 점을 지운다
    for y in range(1,H-1):
        same=sum((o[y+dy,1+dx:W-1+dx]==o[y,1:-1]).astype(int) for dy in(-1,0,1) for dx in(-1,0,1))==1
        for x in np.nonzero(same)[0]+1:
            nb=[o[y-1,x],o[y+1,x],o[y,x-1],o[y,x+1]];u,c=np.unique(nb,return_counts=True)
            if c.max()>=3:q[y,x]=u[c.argmax()]
    return q,p
def cover(mask,W,H,thr=.5):
    h,w=mask.shape;ys=np.minimum((np.arange(h)+.5)*H/h,H-1).astype(int);xs=np.minimum((np.arange(w)+.5)*W/w,W-1).astype(int);c=(ys[:,None]*W+xs[None]).ravel()
    return (np.bincount(c,mask.ravel().astype(float),minlength=W*H)/np.maximum(1,np.bincount(c,minlength=W*H))).reshape(H,W)>thr
def ramp(stops,t):
    s=np.array([p for p,_ in stops]);c=np.array([hx(k) for _,k in stops]);return np.stack([np.interp(t,s,c[:,k]) for k in range(3)],-1)
def bands(stops,t,n,soft=.35):
    """t(0~1 배열)를 n단으로 끊는다. 단이 바뀌는 자리만 soft 너비로 도트를 섞는다."""
    h,w=t.shape;f=np.clip(t,0,.9999)*n;k=np.floor(f);r=f-k;k=k+((r>1-soft)&((r-(1-soft))/soft>bayer(h,w)));return ramp(stops,np.clip(k+.5,0,n-.5)/n)
def tone(c,shadow,light,exposure=1.,sat=1.,lo=30,hi=190):
    """어두운 색은 shadow, 밝은 색은 light 쪽으로 물들인다."""
    c=np.asarray(c,float);l=c@LW;t=smooth(lo,hi,l)[...,None];o=(l[...,None]+(c-l[...,None])*sat)*(hx(shadow)*(1-t)+hx(light)*t)/255*exposure;return np.clip(o,0,255)
def mix(a,b,t):return a+(b-a)*t
def outline_components(m):return m
def flood_sky(im,seeds,tol):
    import cv2
    a=cv2.GaussianBlur(np.asarray(im.convert('RGB')),(3,3),0);h,w=a.shape[:2];mk=np.zeros((h+2,w+2),np.uint8)
    for s in seeds:cv2.floodFill(a.copy(),mk,s,0,(tol,)*3,(tol,)*3,4|cv2.FLOODFILL_MASK_ONLY|(1<<8))
    return mk[1:-1,1:-1]>0
def stars(rgb,mask,n,seed,cols=('6f8bd0','b9cdfb','ffffff','ffe9c4'),fade=1.):
    r=np.random.default_rng(seed);H,W=mask.shape
    for _ in range(n):
        x,y=int(r.integers(1,W-1)),int(H*r.random()**1.25)
        if y<1 or y>=H-1 or not mask[y,x]:continue
        k=r.choice(len(cols),p=np.array([.5,.3,.13,.07])[:len(cols)]);c=hx(cols[k]);rgb[y,x]=mix(rgb[y,x],c,fade)
        if k==2 and r.random()<.4:
            for dy,dx in((1,0),(-1,0),(0,1),(0,-1)):rgb[y+dy,x+dx]=mix(rgb[y+dy,x+dx],c,.32*fade)
def cloud(rgb,mask,cx,cy,w,h,cols,seed,alpha=1.):
    """평평한 바닥의 도트 구름. cols=[윗면,몸통,아랫면]"""
    r=np.random.default_rng(seed);H,W=mask.shape;Y,X=np.mgrid[0:H,0:W];f=np.full((H,W),-9.)
    for i in range(7):
        u=(i+.5)/7;R=h*(.45+.55*np.sin(np.pi*u))*(.75+.5*r.random());px=cx-w/2+w*u;f=np.maximum(f,1-np.hypot((X-px)/(w/7*1.15),(Y-cy)/R))
    b=(f>0)&(Y<=cy)&mask;up=np.zeros_like(b);up[:-1]=b[1:];top=b&~np.roll(b,2,0);low=b&(Y>cy-max(1,h*.28))
    for m,c in((b,cols[1]),(low,cols[2]),(top,cols[0])):rgb[m]=mix(rgb[m],hx(c),alpha)
def glow(rgb,mask,cx,cy,rx,ry,cols,steps=5):
    """단계로 끊긴 빛무리(해·달 둘레)."""
    H,W=mask.shape;Y,X=np.mgrid[0:H,0:W];d=np.hypot((X-cx)/rx,(Y-cy)/ry);f=(1-d)*steps;k=np.floor(f+bayer(H,W)*.55)
    for i in range(1,steps+1):m=(k>=i)&mask;rgb[m]=mix(rgb[m],hx(cols),.16)
def save(rgb,alpha,path,colors=128):
    a=np.clip(rgb,0,255).astype('uint8');im=Image.fromarray(np.dstack([a,np.where(alpha,255,0).astype('uint8')]),'RGBA')
    im.save(path)
def shift(a,n,fill=0):
    o=np.full_like(a,fill);o[n:]=a[:len(a)-n] if n else a;return o
def fogged(rgb,col,k,steps=6):
    """안개도 단으로 끊는다."""
    h,w=k.shape;return mix(rgb,hx(col),np.clip(np.floor(k*steps+bayer(h,w)*.7)/steps,0,1)[...,None])
def compose(S,out):
    """S(낚시터 한 곳의 설정) → {번호}_sky_t.png, {번호}_land_t.png"""
    W,H,WL=S['W'],S['H'],S['WL'];HZ=S.get('HZ',WL);R=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None];bay=bayer(H,W);sky=S['sky'];outs=[]
    ctx=dict(R=R,C=C,W=W,H=H,WL=WL,HZ=HZ,bay=bay,sky=sky)
    for t in range(4):
        rgb=np.zeros((H,W,3));top=S.get('sky_h',HZ);rgb[:]=bands(S['SKY'][t],R/top,S.get('sky_n',(20,16,20,16))[t],.4)
        if 'on_sky' in S:S['on_sky'](t,rgb,ctx)
        skyimg=rgb.copy()
        for L in S['land']:   # 뒤에서 앞으로
            s,l,e,sa=L['tone'][t];f=tone(L['rgb'],s,l,e,sa) if 'rgb' in L else tone(L['p'],s,l,e,sa)[L['q']]
            if 'light' in L:f=L['light'](t,f,L,ctx)
            if 'fog' in L:f=fogged(f,L['fogcol'][t],L['fog']*L['fogk'][t])
            rgb[L['m']]=f[L['m']]
        if 'sea' in S:
            m=S['sea'];u=(R-HZ)/max(1,WL-HZ);g=bands(S['SEA'][t],u,S.get('sea_n',13),.5)
            if 'rel' in S:g=np.clip(g*(1+np.round(S['rel']*8)/8)[...,None],0,255)
            rgb[m]=g[m]
            if 'on_sea' in S:S['on_sea'](t,rgb,ctx)
        under=(R>=WL)&~S.get('keep',np.zeros((H,W),bool));dv=(R-WL)/(H-WL-6)+.035*((C-W/2)/(W/2))**2;w=bands(S['DEEP'][t],dv,17,.45);rgb[under]=w[under]
        if 'ghost' in S:   # 물에 잠겨 흐릿한 바위: 물색의 밝기만 단으로 바꾼다
            g=np.clip(w*(1+S['ghost'][...,None]),0,255);g=mix(g,hx(S['ghostcol'][t]),np.clip(S['ghost'],0,1)[...,None]*.55);rgb[under]=g[under]
        if 'floor' in S:
            F=S['floor'];s,l,e,sa=F['tone'][t];fl=tone(F['rgb'],s,l,e,sa) if 'rgb' in F else tone(F['p'],s,l,e,sa)[F['q']];d=F['drop'];m=shift(F['m'],d,False)&(R>=WL+3);fs=shift(fl,d)
            k=np.clip((F["clear"]-R)/F["span"],0,1)*F.get("k",.62)+F.get("k0",.10);k=np.where(S.get("clear_under",False),.22+.5*np.clip((R-WL)/90,0,1),k);fs=mix(fs,w,np.clip(np.floor(k*6+bay*.6)/6,0,1)[...,None]*.95);rgb[m]=fs[m]
        if 'LINE' in S:
            ln=(R==WL)&under;rgb[ln]=hx(S['LINE'][t]);l2=(R==WL+1)&under;rgb[l2]=mix(rgb[l2],hx(S['LINE'][t]),.35)
        if 'post' in S:S['post'](t,rgb,ctx)
        if sky.any():save(skyimg,np.ones((H,W),bool),f"{out}/{S['i']}_sky_{t}.png")
        save(rgb,~sky,f"{out}/{S['i']}_land_{t}.png");outs.append(np.where(sky[...,None],skyimg,rgb))
    return outs
def sheet(outs,path,s=2):
    h,w=outs[0].shape[:2];o=Image.new('RGB',(4*(w*s+6),h*s))
    for i,a in enumerate(outs):o.paste(Image.fromarray(np.clip(a,0,255).astype('uint8')).resize((w*s,h*s),0),(i*(w*s+6),0))
    o.save(path)
def polymask(size,pts):
    from PIL import ImageDraw
    m=Image.new('L',size,0);ImageDraw.Draw(m).polygon(pts,fill=255);return np.asarray(m)>0
def blur(a,s):
    import cv2
    return cv2.GaussianBlur(a.astype(np.float32),(0,0),s)
def glitter(rgb,m,cx,y0,y1,col,seed,n=2,spread=(5,20),k=.62):
    g=np.random.default_rng(seed);W=m.shape[1]
    for y in range(y0+1,y1-2):
        u=(y-y0)/(y1-y0)
        for _ in range(n):
            wd=int(3+g.random()*(6+16*u));x=int(cx+g.normal(0,spread[0]+spread[1]*u)-wd/2);s=slice(max(0,x),max(0,min(W,x+wd)))
            if g.random()<k-.3*u and s.stop>s.start:ok=m[y,s];rgb[y,s][ok]=mix(rgb[y,s][ok],hx(col),k-.3*u)
