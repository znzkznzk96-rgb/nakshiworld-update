# 실내(복도·타일 방) 공통: 빛 계산, 색 단계, 도트로 줄이기
from base import *
def ramp(s):return np.stack([hx(q) for q in s.split()])
def tone(r,t):
    """색 단계표에서 밝기 t(0~1)의 색"""
    t=np.clip(t,0,1)*(len(r)-1);i=np.minimum(t.astype(int),len(r)-2);f=(t-i)[...,None];return r[i]*(1-f)+r[i+1]*f
@njit(parallel=True,fastmath=True,cache=True)
def lamps(X,Y,Z,NX,NY,NZ,L,OP,sx,wall):
    """등(L: x y z 반폭x 반폭z 세기 묶음)마다 받는 빛. OP: 옆 통로(쪽, z0, z1)"""
    h,w=X.shape;n=int(L[:,6].max())+1;E=np.zeros((n,h,w),np.float32)
    for j in prange(h):
        for i in range(w):
            x=X[j,i];y=Y[j,i];z=Z[j,i]
            for q in range(L.shape[0]):
                e=0.;a=0.
                for k in range(sx):
                    lx=L[q,0]+L[q,3]*((k+.5)/sx*2-1);lz=L[q,2]+L[q,4]*(((k*2+1)%sx+.5)/sx*2-1);dx=lx-x;dy=L[q,1]-y;dz=lz-z;d2=dx*dx+dy*dy+dz*dz+.05;d=math.sqrt(d2);v=1.
                    if wall>0 and abs(x)>wall+1e-3:   # 옆 통로 안: 통로 입구로 빛이 새어 들 때만
                        s=1. if x>0 else -1.;u=(s*wall-x)/dx if dx*s<0 else -1.;v=0.
                        if u>0:
                            zc=z+dz*u
                            for o in range(OP.shape[0]):
                                if OP[o,0]==s and OP[o,1]<zc<OP[o,2]:v=1.
                    c=(NX[j,i]*dx+NY[j,i]*dy+NZ[j,i]*dz)/d;f=max(0.,-dy/d)
                    e+=v*(max(0.,c)*.86+.14)*f/d2;a+=v/(d2+.25)
                E[int(L[q,6]),j,i]+=L[q,5]*(e/sx+.10*a/sx)
    return E
def dots(img,m=None):return down(img.astype(np.float32)) if m is None else shrink(img.astype(np.float32),m)[0]
def edges(mat,dep,rel=.10,ab=.03):
    """도트 단위 경계: 앞뒤가 크게 벌어지는 곳에서 뒤쪽 도트"""
    h,w=mat.shape;e=np.zeros((h,w),bool);P=np.pad(dep,1,mode='edge')
    for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)):q=P[1+dy:h+1+dy,1+dx:w+1+dx];e|=(dep-q)>rel*q+ab
    return e
