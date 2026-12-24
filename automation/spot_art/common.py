# 여러 낚시터가 함께 쓰는 도트 구름과 저수지 달
import sys
from spot import *
def cloud_sprite(w,h,seed):
    """뭉게구름: 크고 작은 동그라미를 바닥선 위에 겹치고 덩어리마다 밝은 쪽과 그늘을 준다."""
    r=np.random.default_rng(seed);Y,X=np.mgrid[0:h,0:w];v=np.zeros((h,w));b=np.zeros((h,w),bool);by=h-4;L=[]
    for row,(n,lo,hi,up) in enumerate(((5,.26,.40,.24),(8,.18,.28,.12),(10,.12,.20,.0))):   # 뒤 → 앞
        for i in range(n):
            u=(i+.5+r.uniform(-.3,.3))/n;arch=np.sin(np.pi*np.clip(u*.84+.08,0,1))**1.5;R=h*r.uniform(lo,hi)*(.45+.75*arch);L.append((w*(.06+.88*u),max(by-R*.75-h*up*arch*1.1,R+1),R))
    for cx,cy,R in L:
        d=np.hypot((X-cx)/(R*1.18),(Y-cy)/R);m=(d<1)&(Y<=by);l=-(X-cx)/R*.35-(Y-cy)/R+bayer(h,w)*.16
        v[m]=np.select([l>.30,l>-.25],[1.,.78],.50)[m];b|=m
    b[by:by+2]|=(np.abs(X-w*.46)<w*.40)[by:by+2];v[by-1:by+1][b[by-1:by+1]]=.30;v[by+1:][b[by+1:]]=.08
    return v,b
def bank(w,h,seed):
    """균열 해협의 두꺼운 구름층: 작은 뭉치를 겹쳐 쌓고 밝기 다섯 단계만 쓴다"""
    r=np.random.default_rng(seed);Y,X=np.mgrid[0:h,0:w];v=np.zeros((h,w));b=np.zeros((h,w),bool);by=h-6;L=[]
    for n,lo,hi,up in((6,.24,.36,.40),(8,.20,.28,.20),(9,.14,.22,.04)):
        for i in range(n):
            u=(i+.5+r.uniform(-.4,.4))/n;arch=np.clip(np.sin(np.pi*u)**.8*(.72+.28*np.sin(u*9+seed)),.12,1);R=h*r.uniform(lo,hi)*(.6+.6*arch);L.append((w*(.05+.90*u),max(by-R*.6-h*up*arch*1.5,R+1),R,n))
    for cx,cy,R,n in L:
        a=np.arctan2(Y-cy,X-cx);d=np.hypot((X-cx)/1.12,Y-cy)/(R*(1+.06*np.sin(a*7+cx)+.04*np.sin(a*13+cy)));m=(d<1)&(Y<=by+2);dep=(cy/h);l=-(X-cx)/R*.35-(Y-cy)/R*.95+bayer(h,w)*.22-.11-dep*.55+.36
        v[m]=np.select([l>.72,l>.34,l>-.04,l>-.42],[1.,.78,.54,.32],.14)[m];e=m&(d>.93)&(l<-.30);v[e]=.20;b|=m
    v[by:][b[by:]]=np.minimum(v[by:][b[by:]],.20);return v,b
def big_moon(n=115):
    """저수지에 걸린 큰 달: 바다 무늬와 구덩이"""
    r=np.random.default_rng(12);Y,X=np.mgrid[0:n,0:n];c=(n-1)/2;R=n*.452;u,w=(X-c)/R,(Y-c)/R;d=np.hypot(u,w);on=d<1;f=np.zeros((n,n))
    for x,y,a,q in((-.34,-.40,.34,1.),(-.02,-.46,.24,.9),(.24,-.22,.26,1.),(.44,.02,.20,.8),(-.52,-.04,.24,1.),(-.38,.22,.26,.8),(-.12,.02,.20,.7),(.10,.16,.16,.5),(.56,-.34,.10,.9)):f=np.maximum(f,q*(1-np.hypot(u-x,(w-y)*1.1)/a+.18*np.sin(u*17+y*9)*np.sin(w*15+x*7)+.10*np.sin(u*37+w*29)))
    bay=bayer(n,n);l=.92-.20*np.clip(d,0,1)**3-.16*(u*.5+w*.5)-np.where(f>.12,.34,np.where(f>-.10,.17,0.))+(bay-.5)*.10
    for i in range(44):
        x,y=r.uniform(-.85,.85),r.uniform(-.85,.85);q=r.uniform(.025,.085)*(1.6 if i<5 else 1.);
        if np.hypot(x,y)>.9:continue
        e=np.hypot(u-x,w-y)/q;s=((u-x)+(w-y))/q;l=np.where((e<1),l-.14+.12*s,l);l=np.where((e>=1)&(e<1.35),l+.10-.10*s,l)
    e=np.hypot(u-.18,w-.62);a=np.arctan2(w-.62,u-.18);ray=(np.abs(np.sin(a*5.5+1))>.93)&(e<.75)&(e>.07);l=np.where(ray,l+.12,l);l=np.where(e<.06,.98,l);col=np.array([hx(k) for k in('3f8cf0','5fa6fa','8cc0fc','b4d6fd','d6e8fe','ecf4ff','fbfcf6')]);k=np.clip(np.floor(l*7),0,6).astype(int);return col[k],on
if __name__=='__main__':
    out=sys.argv[1]
    for i,(w,h,s) in enumerate(((74,20,3),(104,31,8),(86,22,21),(60,14,5))):v,b=cloud_sprite(w,h,s);save(np.repeat(v[...,None]*255,3,2),b,f'{out}/cloud_{i}.png')
    for i,(w,h,s) in enumerate(((182,66,2),(155,58,5),(150,54,9),(162,60,14))):v,b=bank(w,h,s);save(np.repeat(v[...,None]*255,3,2),b,f'{out}/3_bank_{i}.png')
    c,on=big_moon();save(c,on,f'{out}/moon.png')
