# 3컷: 타일 바닥을 깨진 조각으로 나누고(그림은 2컷 바닥을 그대로 쓴다), 첨벙 물보라 그림을 만든다
from base import *
from scipy.spatial import Voronoi
import json
def clip(P,W=360.,H=640.):
    for ax,lim,s in ((0,-6.,1),(0,W+6,-1),(1,-6.,1),(1,H+6,-1)):
        Q=[]
        for a,b in zip(P,P[1:]+P[:1]):
            ia,ib=(a[ax]-lim)*s>=0,(b[ax]-lim)*s>=0
            if ia:Q.append(a)
            if ia!=ib:t=(lim-a[ax])/(b[ax]-a[ax]);Q.append([a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t])
        P=Q
        if not P:return P
    return P
def shards(seed=5):
    q=np.random.default_rng(seed);pts=[];c=np.array([182.,410.])
    for _ in range(9000):
        p=np.array([q.uniform(-20,380),q.uniform(-20,660)]);d=np.hypot(*(p-c));m=13+d*.075
        if all(np.hypot(*(p-o))>m for o in pts):pts.append(p)
    v=Voronoi(np.array(pts+[[-900,-900],[1300,-900],[-900,1600],[1300,1600]]));out=[]
    for i in range(len(pts)):
        r=v.regions[v.point_region[i]]
        if -1 in r or not r:continue
        P=[]
        L=[list(v.vertices[k]) for k in r]
        for a,b in zip(L,L[1:]+L[:1]):       # 모서리마다 살짝 꺾어 깨진 느낌
            P.append(a);l=math.hypot(b[0]-a[0],b[1]-a[1])
            if l>16:s=(int(a[0]*7+b[0]*7+a[1]*3+b[1]*3)%7-3)*.045*l*.5;n=1 if (a[0],a[1])<(b[0],b[1]) else -1;P.append([(a[0]+b[0])/2-(b[1]-a[1])/l*s*n,(a[1]+b[1])/2+(b[0]-a[0])/l*s*n])
        P=clip(P)
        if len(P)<3:continue
        L=[P]
        if q.random()<.6:       # 한 번 더 쪼개 뾰족하게
            c_=np.mean(P,0);t=q.uniform(0,math.pi);nx,ny=math.cos(t),math.sin(t);sd=lambda a:(a[0]-c_[0])*nx+(a[1]-c_[1])*ny;L=[]
            for s_ in (1,-1):
                Q=[]
                for a,b in zip(P,P[1:]+P[:1]):
                    da,db=sd(a)*s_,sd(b)*s_
                    if da>=0:Q.append(a)
                    if (da>=0)!=(db>=0):k=da/(da-db);Q.append([a[0]+(b[0]-a[0])*k,a[1]+(b[1]-a[1])*k])
                if len(Q)>=3:L.append(Q)
        for Q in L:out.append([[round(x,1),round(y,1)] for x,y in Q])
    return out
def splash(k):
    """위에서 본 물보라 세 장"""
    n=160;Y,X=np.mgrid[0:n,0:n].astype(np.float32);x,y=X-79.5,Y-79.5;a=np.arctan2(y,x);d=np.hypot(x,y);R_=(27,48,62)[k];inn=(.10,.48,.74)[k];q=np.random.default_rng(k+3);e=np.zeros_like(d)
    for i in range(5):f=q.integers(4,15);e+=np.sin(a*f+q.uniform(0,6))*q.uniform(.03,.09)
    sp=np.abs(((a*(9,13,17)[k]/6.283+q.random())%1)-.5)*2;r=R_*(.86+e+.62*sp**(4,5,4)[k]*(.55+.45*np.sin(a*3+k*2)));m=(d<r)&(d>R_*(inn+e*.6));nz=fbm(X,Y,3.5,3.5,60+k,3);v=np.clip(.40+.60*np.exp(-((d/r-.86)/.17)**2)+.6*(nz-.5)-(.0,.06,.16)[k],0,1);rp=np.stack([hx(c) for c in '2a5cae 4f8cd4 8cc4f0 c4ecff f2ffff'.split()]);i=np.clip(np.floor(v*5+B4[Y.astype(int)%4,X.astype(int)%4]*.8),0,4).astype(int);im=np.zeros((n,n,4),np.uint8);im[m,:3]=(rp[i][m]*255).astype(np.uint8);im[m,3]=255
    if k==2:im[m&(nz>.56),3]=0
    hole=(d<R_*(inn+e*.6))&(k<2);im[hole]=(10,24,66,190)
    for _ in range((16,46,52)[k]):
        t=q.uniform(0,6.283);r_=R_*q.uniform(1.05,1.45);s=q.integers(1,5 if k==1 else 4);cx,cy=int(np.clip(80+math.cos(t)*r_,0,156)),int(np.clip(80+math.sin(t)*r_,0,156));im[cy:cy+s,cx:cx+s]=(*((np.array(hx('e8fcff'))*255).astype(int)),255)
    return im
if __name__=='__main__':
    S_=shards();print(len(S_));(OUT/'cut3/img').mkdir(parents=True,exist_ok=True);json.dump(S_,open(OUT/'cut3/img/shards.json','w'),separators=(',',':'))
    sp=[splash(k) for k in range(3)];[write(s,'cut3/img/sp%d.png'%i) for i,s in enumerate(sp)];show(sp+[Image.open(HERE.parents[1]/('intro-cutscene/cut3/proj/img/sp%d.png'%i)).convert('RGBA') for i in range(3)],'/tmp/z/sp.png',3,bg=(16,40,96))
    f=Image.open(OUT/'cut2/img/floor.png').convert('RGB');from PIL import ImageDraw;d=ImageDraw.Draw(f);[d.polygon([tuple(p) for p in q],outline=(20,60,140)) for q in S_];f.resize((720,1280),0).save('/tmp/z/sh.png')
