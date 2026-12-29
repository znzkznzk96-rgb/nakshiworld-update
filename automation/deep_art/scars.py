"""거대 물고기의 상처. 선을 얹지 않고 살의 높낮이로 만든다.
 돌려주는 것: groove 패인 골(0~1), lip 부풀어 아문 둔덕(0~1), skin 비늘이 사라지고 옅어진 살(0~1), torn 뜯겨 나간 자리(True면 투명).
 자리는 몸 길이 방향 u(0 코 ~ 1 꼬리)와 등배 방향 v(-1 등 ~ 1 배)로 적는다. 크기는 그 자리 몸 두께의 배수다."""
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree
# 종마다 [종류, u, v, 기울기, 크기]. claw 발톱, slash 깊은 칼자국, bite 물어뜯긴 반달, ring 대왕오징어 빨판, eye 눈을 가로지른 자국
PLAN=[
 [('claw',.52,.15,.55,1.0),('bite',.72,-.9,0,.8)],                 # 랜턴피시
 [('ring',.38,.1,.25,1.0),('slash',.66,-.1,-.5,1.0)],              # 명태
 [('eye',0,0,1.25,1.0),('claw',.60,.1,.5,1.0)],              # 플래시라이트피시
 [('bite',.55,-.9,0,1.0),('claw',.34,.2,-.7,.9)],                  # 바이퍼피시
 [('claw',.40,-.05,.6,1.0),('ring',.70,.15,-.1,.9)],               # 눈볼대
 [('eye',0,0,1.3,1.45),('claw',.66,-.12,.6,.85)],               # 금눈돔
 [('ring',.36,-.25,.10,1.0),('claw',.66,.05,-.55,.95)],               # 그린피쉬
 [('claw',.60,.05,.6,.8),('bite',.74,-.92,0,.85)],                 # 곰팡이카펫 쥐치
 [('slash',.44,-.05,-.65,1.0),('ring',.70,.1,.1,.8)],              # 배럴아이
 [('claw',.60,-.35,.5,.75),('slash',.30,.45,-.5,.5)],               # 풍선피시
 [('bite',.45,-.95,0,.9),('claw',.66,.2,.6,.9)],                   # 누런벽지 숭어
 [('slash',.33,.0,-.6,1.1),('ring',.55,.15,.1,.9)],                # 민태
 [('claw',.36,-.05,.6,1.1),('bite',.62,.9,0,.9)],                  # 유령고기
 [('ring',.70,-.05,.1,1.0),('slash',.52,.05,-.8,.8)],                # 황금오징어
 [('claw',.46,-.05,.6,1.0),('eye',0,0,1.25,1.1)],             # 쿠키커터상어
 [('slash',.55,-.35,1.0,.6),('claw',.30,.72,.5,.55)],               # 초롱아귀
 [('bite',.40,.92,0,.8),('claw',.30,-.2,.7,.8)],                   # 유령 가오리
 [('ring',.66,.0,.0,1.0),('claw',.30,.05,.6,1.1)],               # 산갈치
 [('ring',.21,-.30,-.32,.9),('claw',.48,.05,.65,.9),('slash',.33,.35,-.5,.45)],      # 메가마우스상어
 [('claw',.38,.0,.6,1.1),('bite',.64,-.9,0,1.0)],                  # 심해 용고기
]
KEEP={1:(0,.45),12:(.74,1),13:(0,.3),16:(0,.38),17:(.55,1),20:(0,.25)}      # 등불 줄기·긴 꼬리·수염은 찢지 않는다
def scars(al,seed,eye):
    h,w=al.shape;g=np.random.default_rng(seed*31+5);fd=nd.distance_transform_edt(al);xs=np.where(al.any(0))[0];x0,x1=xs[0],xs[-1];core=nd.gaussian_filter(fd,2);cy=nd.gaussian_filter1d(core.argmax(0).astype(float),9);cr=nd.gaussian_filter1d(core.max(0),9)
    groove,lip,skin=np.zeros((h,w)),np.zeros((h,w)),np.zeros((h,w));torn=np.zeros((h,w),bool);yy,xx=np.mgrid[0:h,0:w].astype(float)
    # 가장자리가 칼로 자른 듯 매끈하지 않게 자리를 조금씩 흔든다
    rough=lambda s,a:(nd.zoom(g.random((h//s+2,w//s+2)),(h/(h//s+2),w/(w//s+2)),order=3)[:h,:w]-.5)*a
    fine=rough(5,1.6)+rough(3,.9)
    def stroke(P,W,depth=1.,swell=1.,halo=3.2):
        lo=np.maximum(P.min(0)-16,0).astype(int);hi=np.minimum(P.max(0)+17,[w,h]).astype(int);sl=(slice(lo[1],hi[1]),slice(lo[0],hi[0]))
        if hi[0]<=lo[0] or hi[1]<=lo[1]:return
        d,i=cKDTree(P).query(np.stack([xx[sl],yy[sl]],-1));k=W[i];d=d+fine[sl]*np.clip(k/2.4,.25,1);a=np.clip(k/1.4,0,1)
        groove[sl]=np.maximum(groove[sl],np.clip(1.25-d/np.maximum(k,.4),0,1)*depth*a)
        lip[sl]=np.maximum(lip[sl],np.exp(-((d-k-1.7)/1.5)**2)*swell*a);skin[sl]=np.maximum(skin[sl],np.clip(1-(d-k-halo*.5)/halo,0,1)*a)
    def gash(x,y,an,ln,wd,bow=0,peak=.4,jag=1.,gap=None):
        n=max(24,int(ln*2));u=np.linspace(0,1,n);d=np.array([np.cos(an),np.sin(an)]);q=np.array([-d[1],d[0]]);side=nd.gaussian_filter1d(g.normal(0,1,n),6)*jag*3.2
        P=np.array([x,y])+d*((u-.5)*ln)[:,None]+q*(bow*(1-(2*u-1)**2)+side)[:,None];W=wd*np.where(u<peak,(u/peak)**.7,((1-u)/(1-peak))**.9)*(1+nd.gaussian_filter1d(g.normal(0,1,n),4)*.5);
        if gap:W=W*np.clip(np.abs(u-gap)*16-.35,0,1)
        stroke(P,np.maximum(W,0));return P,W
    def at(u,v):x=x0+u*(x1-x0);i=int(np.clip(x,0,w-1));return x,cy[i]+v*cr[i],cr[i]
    for kind,u,v,an,size in PLAN[seed-1]:
        x,y,r=at(u,v);r=float(np.clip(r,17,58))
        if kind=='eye':x,y=eye[:2];kind='slash';size*=eye[2]*2.9/r      # 눈을 가로지른 자국
        if kind=='claw':      # 세 발톱이 깊이를 달리하며 긁고 갔다
            q=np.array([-np.sin(an),np.cos(an)]);bow=g.uniform(-.10,.10)*r+r*.08
            for j,(ln,wd,o,sh_) in enumerate(((1.35,3.0,-1.0,.14),(2.1,4.6,0.,0),(1.6,3.8,1.0,-.10))):
                s_=o*max(13.,r*.44)*size;gash(x+q[0]*s_+np.cos(an)*sh_*r,y+q[1]*s_+np.sin(an)*sh_*r,an+(j-1)*.07,ln*r*size,wd*(.72+r/80)*size**.5,bow,.36,.8,gap=.72 if j==2 else None)
        elif kind=='slash':      # 깊게 갈라졌다가 붙은 자국. 곁가지가 하나 튼다
            P,W=gash(x,y,an,r*2.1*size,6.0*(.7+r/90)*size**.4,r*.10,.45,1.5);i=int(len(P)*.62);gash(*(P[i]+np.array([np.cos(an+.55),np.sin(an+.55)])*r*.26*size),an+.55,r*.55*size,2.2,0,.15,1.)
        elif kind=='bite':      # 등이나 배를 물어뜯겼다: 살점이 빠진 자리, 붉은 단면, 둘레의 이빨 골
            up=v<0;ey=y;way=1. if up else -1.;R=max(26.,r*.95)*size;th=np.arctan2((yy-ey)*way,xx-x);rad=np.hypot(xx-x,(yy-ey)*1.15);wob=1+.10*np.cos(th*9+seed)+.05*np.sin(th*17+seed*2);edge_=R*.50*wob+fine*.6
            cut=(rad<edge_)|((np.abs(xx-x)<R*.50+fine*2)&((yy-ey)*way<0));torn|=cut;rim=np.where((yy-ey)*way>=-1,rad-edge_,99.);groove[:]=np.maximum(groove,np.clip(1.5-np.abs(rim-3)/3.2,0,1));lip[:]=np.maximum(lip,np.exp(-((rim-8.5)/1.8)**2)*.9);skin[:]=np.maximum(skin,np.clip(1-(rim-9)/4,0,1)*(rim<20))
            for j in range(5):a_=np.pi*(j+.9)/5.8;c_=np.array([np.cos(a_),np.sin(a_)*way]);gash(x+c_[0]*(R*.50+16),ey+c_[1]*(R*.45+15),np.arctan2(c_[1],c_[0]),g.uniform(17,24),4.2,0,.22,.4)
        elif kind=='ring':      # 빨판: 이 돋은 고리가 살을 파고든 자국. 줄지어 남되 서너 개뿐이다
            q=np.array([-np.sin(an),np.cos(an)]);d=np.array([np.cos(an),np.sin(an)]);s_=-r*.95*size
            for j,z in enumerate((.40,.33,.26,.20)):
                z=float(np.clip(z*r,5.6,12.5))*size;s_+=z*1.25;p=np.array([x,y])+d*s_+q*(np.sin(j*1.35+seed)*r*.20);s_+=z*1.25
                if not(4<p[0]<w-4 and 4<p[1]<h-4) or fd[int(p[1]),int(p[0])]<z*.75 or np.hypot(*(p-np.array(eye[:2])))<eye[2]+z+7:continue
                dx,dy=(xx-p[0]),(yy-p[1])*1.10;rad=np.hypot(dx,dy)+fine*.5;th=np.arctan2(dy,dx);worn=np.clip(.70+.50*np.sin(th+j*2.1+seed),.18,1);tooth=.55+.45*np.cos(th*12)
                groove[:]=np.maximum(groove,np.clip(1.4-np.abs(rad-z+1.8)/1.3,0,1)*worn*tooth);lip[:]=np.maximum(lip,np.exp(-((rad-z-.8)/1.5)**2)*worn);skin[:]=np.maximum(skin,np.clip(1.7-np.abs(rad-z-.6)/2.0,0,1)*np.sqrt(worn));skin[:]=np.maximum(skin,(rad<z)*.22)
    # 찢어진 지느러미: 얇은 가장자리에서 안쪽으로 쐐기꼴로 뜯겼다
    fat=nd.maximum_filter(fd,size=45);rimpx=np.argwhere(al&~nd.binary_erosion(al)&(fat<16)&(fat>8)&(xx>x0+.22*(x1-x0))&~((xx>=x0+KEEP.get(seed,(2,2))[0]*(x1-x0))&(xx<=x0+KEEP.get(seed,(2,2))[1]*(x1-x0))));gx,gy=nd.sobel(nd.gaussian_filter(al.astype(float),4),1),nd.sobel(nd.gaussian_filter(al.astype(float),4),0);done=[]
    if len(rimpx):
        for y,x in rimpx[g.permutation(len(rimpx))]:
            if len(done)>=4:break
            if any(np.hypot(y-a,x-b)<46 for a,b in done):continue
            n=np.array([gx[y,x],gy[y,x]]);m_=np.hypot(*n)
            if m_<.3:continue
            n/=m_;n=np.array([n[0]*np.cos(.35)-n[1]*np.sin(.35),n[0]*np.sin(.35)+n[1]*np.cos(.35)]);ln=g.uniform(11,20);wd=g.uniform(4.5,7);t=(xx-x+n[0]*3)*n[0]+(yy-y+n[1]*3)*n[1];s_=(xx-x)*-n[1]+(yy-y)*n[0];torn|=(t>-4)&(t<ln)&(np.abs(s_+fine)<wd*(1-np.clip(t,0,ln)/ln)**.8);done.append((y,x))
    clear=np.hypot(xx-eye[0],yy-eye[1])>eye[2]+5      # 눈은 덮지 않는다
    return groove*clear,lip*clear,skin*clear,torn&(np.hypot(xx-eye[0],yy-eye[1])>eye[2]*2.2)
