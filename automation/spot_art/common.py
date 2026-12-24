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
if __name__=='__main__':
    out=sys.argv[1]
    for i,(w,h,s) in enumerate(((74,20,3),(104,31,8),(86,22,21),(60,14,5))):
        v,b=cloud_sprite(w,h,s);save(np.repeat(v[...,None]*255,3,2),b,f'{out}/cloud_{i}.png')
    m=Image.open(ART+'bg/reservoir_layers/moon.png').convert('RGBA');n=115;a=np.asarray(m)[...,3]>128
    bg=Image.new('RGBA',m.size,(150,180,235,255));bg.alpha_composite(m);q,p=redot(bg,n,n,14,mask=a,dark=1.,sharp=30)
    Y,X=np.mgrid[0:n,0:n];save(p[q],np.hypot(X-(n-1)/2,Y-(n-1)/2)<n*.452,f'{out}/moon.png')
