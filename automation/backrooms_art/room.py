# 백룸 배경(물에 잠긴 지하 주차장)의 공간 계산. 도트로 그리는 일은 dot.py가 한다
import numpy as np
from PIL import Image
W,H=401,560            # 물 위 장면(원본 802x1118의 절반)
S=1
rng=np.random.default_rng(7)
cx,cy,f=262.,322.,250.
CE,FL=-1.75,0.62       # 천장, 물 높이(눈높이 0)
XL,XR,ZB=-2.7,2.9,12.2
LEDGE=(-9.,-.40,.42,.62,.80,1.18)   # x0,x1,윗면,물,앞,뒤
PIL=[(x,z) for z in (4.2,7.0,9.8) for x in (-1.45,1.75)]
PW=.27
LIGHTS=[(.15,z) for z in (2.3,5.6,8.4,11.0)]+[(-2.1,3.9),(2.35,4.0),(2.35,8.9)]
OFF={4}
DX0,DX1,DY0=-.55,.55,-1.12
def noise(u,v,s,seed):
    u=u*s;v=v*s;i=np.floor(u).astype(int);j=np.floor(v).astype(int);a=u-i;b=v-j;a=a*a*(3-2*a);b=b*b*(3-2*b)
    h=lambda x,y:(np.sin((x*127.1+y*311.7+seed*74.7))*43758.5453)%1
    return (h(i,j)*(1-a)+h(i+1,j)*a)*(1-b)+(h(i,j+1)*(1-a)+h(i+1,j+1)*a)*b
def trace(ox,oy,oz,dx,dy,dz):
    big=1e9;t=np.full(dx.shape,big);mat=np.zeros(dx.shape,int);nx=np.zeros(dx.shape);ny=np.zeros(dx.shape);nz=np.zeros(dx.shape)
    def put(tt,ok,m,n):
        o=ok&(tt>1e-4)&(tt<t);t[o]=tt[o];mat[o]=m;nx[o],ny[o],nz[o]=n
    with np.errstate(all='ignore'):
        put((CE-oy)/dy,dy<0,1,(0,1,0));put((XL-ox)/dx,dx<0,2,(1,0,0));put((XR-ox)/dx,dx>0,2,(-1,0,0));put((ZB-oz)/dz,dz>0,3,(0,0,-1))
        for (px,pz) in PIL:
            for sgn in (-1,1):
                tt=(px+sgn*PW-ox)/dx;z=oz+tt*dz;y=oy+tt*dy;put(tt,(np.abs(z-pz)<PW)&(y>CE)&(dx*sgn<0),4,(sgn,0,0))
            tt=(pz-PW-oz)/dz;x=ox+tt*dx;put(tt,np.abs(x-px)<PW,4,(0,0,-1))
        for zb in (3.3,6.1,8.9):   # 천장 보
            yb=CE+.3
            tt=(yb-oy)/dy;z=oz+tt*dz;put(tt,(np.abs(z-zb)<.22)&(dy<0),5,(0,1,0))
            tt=(zb-.22-oz)/dz;y=oy+tt*dy;put(tt,(y<yb)&(y>CE),5,(0,0,-1))
        for (px,py,r) in ((-1.0,CE+.42,.07),(-.8,CE+.36,.05),(2.3,CE+.4,.08)): # 배관
            tt=(py+r-oy)/dy;x=ox+tt*dx;put(tt,(np.abs(x-px)<r)&(dy<0),6,(0,1,0))
            tt=(px+r-ox)/dx;y=oy+tt*dy;put(tt,(np.abs(y-py)<r)&(dx<0),6,(1,0,0));tt=(px-r-ox)/dx;y=oy+tt*dy;put(tt,(np.abs(y-py)<r)&(dx>0),6,(-1,0,0))
        x0,x1,y0,y1,za,zb=LEDGE
        tt=(y0-oy)/dy;x=ox+tt*dx;z=oz+tt*dz;put(tt,(x<x1)&(z>za)&(z<zb)&(dy>0),7,(0,-1,0))
        tt=(za-oz)/dz;x=ox+tt*dx;y=oy+tt*dy;put(tt,(x<x1)&(y>y0)&(y<y1+.02),8,(0,0,-1))
        tt=(x1-ox)/dx;y=oy+tt*dy;z=oz+tt*dz;put(tt,(y>y0)&(y<y1+.02)&(z>za)&(z<zb)&(dx<0),8,(1,0,0))
    return t,mat,nx,ny,nz
def shade(ox,oy,oz,dx,dy,dz):
    t,mat,nx,ny,nz=trace(ox,oy,oz,dx,dy,dz);x=ox+t*dx;y=oy+t*dy;z=oz+t*dz
    u=np.where(np.abs(nx)>.5,z,x);v=np.where(np.abs(ny)>.5,z,y)
    n=noise(u,v,2.2,1)*.5+noise(u,v,6,2)*.3+noise(u,v,17,3)*.2
    L=np.zeros(x.shape+(3,));cool=np.array([.62,1.0,.93]);
    for k,(lx,lz) in enumerate(LIGHTS):
        if k in OFF: continue
        ex,ey,ez=lx-x,CE+.34-y,lz-z;d2=ex*ex+ey*ey+ez*ez+.18;d=np.sqrt(d2);c=np.clip((ex*nx+ey*ny+ez*nz)/d,0,1)*.85+.15
        L+=(1.25*c/d2)[...,None]*cool
    ex,ey,ez=-.05-x,-.2-y,ZB-.5-z;d2=ex*ex+ey*ey+ez*ez+.5;c=np.clip((ex*nx+ey*ny+ez*nz)/np.sqrt(d2),0,1)*.8+.2
    L+=(3.6*c/d2)[...,None]*np.array([1.,.74,.2])
    base=np.ones(x.shape+(3,))*np.array([.46,.52,.58])
    base[mat==1]=(.34,.39,.46);base[mat==5]=(.40,.45,.52);base[mat==6]=(.55,.30,.24)
    col=base*(.72+.5*n)[...,None]
    seam=((np.abs((u*.8)%1-.5)>.488)|(np.abs((v*1.1+.2)%1-.5)>.485))&np.isin(mat,(2,3,1));col[seam]*=.68
    # 기둥 색띠: 노란 띠와 사선 경고
    band=(mat==4)&(y>-.42)&(y<.05);col[band]=np.array([.95,.66,.12])*(.8+.3*n[band])[:,None]
    st=(mat==4)&(y>.05)&(y<.34);diag=((u*3.2+y*3.2)%1)<.5;col[st&diag]=(.93,.68,.14);col[st&~diag]=(.11,.12,.16)
    wl=(mat==2)&(y>-.12)&(y<.06);col[wl]=np.array([.86,.60,.16])*(.7+.4*n[wl])[:,None]
    lt=(mat==7);col[lt]=np.array([.60,.64,.68])*(.7+.5*n[lt])[:,None]
    ed=lt&((z<LEDGE[4]+.045)|(x>LEDGE[1]-.045));col[ed]=(.98,.70,.13)
    lf=(mat==8);d2=((u*5+y*5)%1)<.5;col[lf]=(.12,.13,.17);col[lf&d2]=(.90,.64,.12);col[lf&(y>.50)]=np.array([.30,.35,.40])
    # 물때
    wet=np.clip((y-(.12+.2*n))/.5,0,1)*(np.isin(mat,(2,3,4)));col*=(1-.55*wet)[...,None]
    col=col*(np.where(((mat==4)&(y>-.42)&(y<.34)|(mat==7)|(mat==8)|wl)[...,None],L.mean(-1,keepdims=True)*np.array([1.06,1.,.9]),L)+np.array([.04,.055,.085]))
    # 노란 문
    door=(mat==3)&(x>DX0)&(x<DX1)&(y>DY0);fr=(mat==3)&(x>DX0-.13)&(x<DX1+.13)&(y>DY0-.13)&~door
    g=np.clip(1-(np.abs(x+.05)/.7)**2*.5,0,1);col[door]=(np.array([1.35,1.02,.36])*g[...,None])[door];col[fr]=(.42,.26,.07)
    # 형광등
    for k,(lx,lz) in enumerate(LIGHTS):
        o=(mat==1)&(np.abs(x-lx)<.17)&(np.abs(z-lz)<.72);col[o]=(1.15,1.3,1.22) if k not in OFF else (.3,.34,.38)
        o2=(mat==1)&(np.abs(x-lx)<.23)&(np.abs(z-lz)<.78)&~o;col[o2]=(.16,.19,.24)
    fog=1-np.exp(-np.clip(t,0,40)*.045);col=col*(1-fog[...,None])+fog[...,None]*np.array([.085,.10,.13])
    return col
def under(h):
    global CE,ZB
    yy,xx=np.mgrid[0:h,0:W];dx=(xx+.5-cx)/f;dy=(yy+.5-h*.60)/f;dz=np.ones_like(dx);FY=1.05
    t=np.full(dx.shape,22.);m=np.zeros(dx.shape,int)
    with np.errstate(all='ignore'):
        a=np.where(dy>0,FY/dy,99);o=a<t;t[o]=a[o];m[o]=1
        a=np.where(dx<0,XL/dx,99);o=a<t;t[o]=a[o];m[o]=2
        a=np.where(dx>0,XR/dx,99);o=a<t;t[o]=a[o];m[o]=2
        for px,pz in PIL:
            pz=pz-1.5
            for sg in (-1,1):
                a=(px+sg*PW)/dx;o=(a>0)&(a<t)&(np.abs(a-pz)<PW)&(dx*sg<0);t[o]=a[o];m[o]=3
            a=pz-PW;o=(np.abs(a*dx-px)<PW)&(a<t);t[o]=a;m[o]=4
    x,y,z=t*dx,t*dy,t;u=np.where(m==1,x,z*(m==2)+x*(m>2));v=np.where(m==1,z,y);n=noise(u,v,2.5,4)*.6+noise(u,v,8,5)*.4
    c=np.ones(x.shape+(3,))*np.array([.30,.42,.46])*(.6+.7*n)[...,None];c[m==3]*=.7
    ln=(m==1)&(((np.abs((np.abs(x-.15)-1.05))<.05)&(z<9))|((np.abs(x-.15)>1.05)&(np.abs((z*.55)%1-.5)>.47)));c[ln]=np.array([.95,.80,.34])*(.7+.4*n[ln])[:,None]
    bd=np.isin(m,(3,4))&(y>.2)&(y<.42);c[bd]=np.array([.75,.52,.14])
    fog=1-np.exp(-t*.21);d=np.clip(yy/h,0,1)
    water=np.stack([.015+.03*(1-d)**2,.10+.25*(1-d)**1.6,.16+.25*(1-d)**1.6],-1)
    lit=.20+.55*(1-d)**1.2;c=c*np.array([.45,1.,1.05])*(lit*np.exp(-t*.05))[...,None]
    c=c*(1-fog[...,None])+water*fog[...,None]
    s1=np.sin((xx-yy*.32)*.045)+np.sin((xx-yy*.32)*.021+1.3)+np.sin((xx-yy*.32)*.10+.4)*.5;ray=np.clip(s1-1.0,0,1.2)*(1-d)**1.8*.10
    c+=ray[...,None]*np.array([.5,1.,.95]);return c,m,t
