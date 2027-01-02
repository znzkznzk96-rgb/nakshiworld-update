"""뼈와 기계 물고기를 그리는 붓. 한 칸이 화면 두 점인 도트로, 첫 장면의 자리에 그린 것을 장면마다의 움직임(inv)에 맞춰 다시 그린다."""
import numpy as np
from scipy import ndimage as nd
from scipy.interpolate import splprep,splev,PchipInterpolator
from PIL import Image,ImageDraw
hx=lambda s:np.array([[int(c[i:i+2],16) for i in(0,2,4)] for c in s.split()],float)
BONE=hx('3a2426 6b4638 9c7350 c9a470 e6cf9c f8ecc8 fffdf0')
L0=np.array([-.45,-.78,.55]);L0=L0/np.linalg.norm(L0)
def smooth(P,n=90,closed=False,s=0):
    P=np.array(P,float)
    if closed:P=np.vstack([P,P[:1]])
    k=min(3,len(P)-1);t,_=splprep(P.T,s=s,per=closed,k=k);return np.array(splev(np.linspace(0,1,n),t)).T
class Cv:
    S=3                      # 한 칸을 3×3으로 재서 덮인 만큼으로 칠할지 정한다
    def __init__(s,w,h,inv=None,f=0):
        s.w,s.h,s.f=w,h,f;y,x=np.mgrid[0:h*s.S,0:w*s.S];s.X=(x+.5)/s.S;s.Y=(y+.5)/s.S;s.cy,s.cx=np.mgrid[0:h,0:w].astype(float);s.inv=inv
        if inv is not None:
            c=[(y+.5)/s.S-.5,(x+.5)/s.S-.5];s.X=s.X+nd.map_coordinates(inv[...,0],c,order=1,mode='nearest');s.Y=s.Y+nd.map_coordinates(inv[...,1],c,order=1,mode='nearest');s.cx=s.cx+inv[...,0];s.cy=s.cy+inv[...,1]
        s.rgb=np.zeros((h,w,3));s.a=np.zeros((h,w),bool);s.em=np.zeros((h,w,3))
    def fwd(s,x,y):
        """첫 장면의 자리가 지금 장면에서는 어느 칸인지"""
        if s.inv is None:return int(round(x)),int(round(y))
        u,v=float(x),float(y)
        for _ in range(6):
            i,j=min(s.h-1,max(0,int(round(v)))),min(s.w-1,max(0,int(round(u))));u=x-s.inv[i,j,0];v=y-s.inv[i,j,1]
        return int(round(u)),int(round(v))
    def down(s,m):return m.reshape(s.h,s.S,s.w,s.S).mean((1,3))
    def put(s,mask,shade,ramp,edge=True,thr=.45,bias=0.,em=None,tex=None,only=None):
        c=s.down(mask.astype(float));m=c>=thr
        if only is not None:m&=only
        q=s.down(np.where(mask,shade,0))/np.maximum(c,.01)
        if tex is not None:q=q+tex
        i=np.clip(((q+bias)*(len(ramp)-1)).round(),0,len(ramp)-1).astype(int)
        if edge:                          # 겹치는 것 사이에 어두운 금을 한 칸 둔다
            r=nd.binary_dilation(m)&~m&s.a;s.rgb[r]=s.rgb[r]*.35;s.em[r]=0
        s.rgb[m]=ramp[i[m]];s.a|=m;s.em[m]=0
        if em is not None:s.em[m]=em
        return m
    def stroke(s,P,r0,r1=None,ramp=BONE,bulge=0.,bias=0.,edge=True,thr=.42,em=None,mid=None,only=None):
        P=np.array(P,float);r1=r0 if r1 is None else r1;n=len(P);t=np.linspace(0,1,n);R=r0+(r1-r0)*t
        if mid is not None:R=R+mid*np.sin(np.pi*t)
        if bulge:R=R+bulge*(np.exp(-(t/.09)**2)+np.exp(-((1-t)/.09)**2))
        q=R.max()+.6;x0,y0=P.min(0)-q;x1,y1=P.max(0)+q;K=np.nonzero((s.X>x0)&(s.X<x1)&(s.Y>y0)&(s.Y<y1));m=np.zeros(s.X.shape,bool);sh=np.zeros(s.X.shape)
        if len(K[0]):
            X,Y=s.X[K],s.Y[K];best=np.full(X.shape,9.);NX=np.zeros(X.shape);NY=np.zeros(X.shape)
            for a,b,ra,rb in zip(P[:-1],P[1:],R[:-1],R[1:]):
                d=b-a;l=max(d@d,1e-9);u=np.clip(((X-a[0])*d[0]+(Y-a[1])*d[1])/l,0,1);ex=X-a[0]-u*d[0];ey=Y-a[1]-u*d[1];rr=np.maximum(ra+(rb-ra)*u,.05);g=np.hypot(ex,ey)/rr;k=g<best;best[k]=g[k];NX[k]=(ex/rr)[k];NY[k]=(ey/rr)[k]
            nz=np.sqrt(np.maximum(0,1-NX**2-NY**2));m[K]=best<1;sh[K]=np.clip((NX*L0[0]+NY*L0[1]+nz*L0[2])*.5+.5,0,1)
        return s.put(m,(sh-.28)/.66,ramp,edge,thr,bias,em,only=only)
    def poly(s,P):
        Z=4;P=np.array(P,float);o=P.min(0)-2;e=P.max(0)+2;W,H=((e-o)*Z).astype(int)+1;im=Image.new('L',(int(W),int(H)));ImageDraw.Draw(im).polygon([tuple((p-o)*Z) for p in P],fill=1);a=np.array(im)>0
        i=((s.Y-o[1])*Z).astype(int);j=((s.X-o[0])*Z).astype(int);k=(i>=0)&(i<H)&(j>=0)&(j<W);m=np.zeros(s.X.shape,bool);m[k]=a[i[k],j[k]];return m
    def dome(s,m,R):
        """덩어리의 가장자리에서 R칸까지 둥글게 부풀린 면의 밝기"""
        d=nd.distance_transform_edt(np.pad(m,1))[1:-1,1:-1]/s.S;t=np.clip(d/R,0,1);h=np.sqrt(1-(1-t)**2)*R;h=nd.gaussian_filter(h,s.S*.7);gy,gx=np.gradient(h,1/s.S);n=np.sqrt(gx**2+gy**2+1);return np.clip(((-gx*L0[0]-gy*L0[1]+L0[2])/n)*.5+.5,0,1)
    def blob(s,P,R=5,ramp=BONE,bias=0.,sm=True,edge=True,tex=None,em=None,only=None):
        m=P if isinstance(P,np.ndarray) and P.dtype==bool else s.poly(smooth(P,120,True) if sm else P);return s.put(m,(s.dome(m,R)-.28)/.66,ramp,edge,.5,bias,em,tex,only)
    def dot(s,x,y,c,em=None,only=None):
        x,y=s.fwd(x,y);s.px(x,y,c,em,only)
    def px(s,x,y,c,em=None,only=None):
        if 0<=x<s.w and 0<=y<s.h and s.a[y,x] and (only is None or only[y,x]):
            s.rgb[y,x]=c;s.em[y,x]=0 if em is None else em
    def line(s,P,c,em=None,only=None):
        P=np.array(P,float);Q=[]
        for a,b in zip(P[:-1],P[1:]):
            n=int(max(abs(b-a))*1.5)+1
            for t in np.linspace(0,1,n+1):Q.append(s.fwd(*(a+(b-a)*t)))
        for a,b in zip(Q[:-1],Q[1:]):       # 늘어난 자리도 끊기지 않게 잇는다
            n=max(abs(b[0]-a[0]),abs(b[1]-a[1]),1)
            for t in range(n+1):s.px(round(a[0]+(b[0]-a[0])*t/n),round(a[1]+(b[1]-a[1])*t/n),c,em,only)
    def near(s,x,y):return np.hypot(s.cx-x,s.cy-y)
    def out(s,ink=(16,10,18),z=2):
        l,n=nd.label(s.a,np.ones((3,3)))
        if n>1:
            q=nd.sum(s.a,l,range(1,n+1))
            for i in range(n):
                if q[i]<5:s.a[l==i+1]=False
        o=np.zeros((s.h,s.w,4),np.uint8);e=nd.binary_dilation(s.a,nd.generate_binary_structure(2,1))&~s.a;o[e]=[*ink,255];o[s.a,:3]=np.clip(s.rgb[s.a],0,255);o[s.a,3]=255;return np.repeat(np.repeat(o,z,0),z,1)
