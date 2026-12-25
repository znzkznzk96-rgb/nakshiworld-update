# 타일 방: 광선을 쏘아 실제 거리로 그린다(복도와 같은 눈높이·단위). python3 tileroom.py
from inner import *
import corridor as K
W,H=384,688;CE=K.CE;FL=K.FL;ZB=FL*192/93;HW=2.86;PX,PZ0,PZ1,PD=1.42,1.43,3.04,1.30       # 뒷벽, 반폭, 수영장(반폭, 앞, 뒤, 깊이)
DW,DT=32*ZB/192,-24*ZB/192;TS=.30
TILE=ramp('081112 102022 1d3638 305354 4a7675 6b9b95 90bfb5 b8dccf dcf3e7 f8fff8');BLUE=ramp('07111a 0c2234 13384f 1c5672 2c7b96 4aa2b2 7bcac9 b9ebe2 e6fff6');CEIL=ramp('0f1312 1c2321 2d3733 43504a 5e6d64 7d8d82 9eada0 c0cbbd e1e8da');GREY=ramp('0b0d0e 15191a 23292a 343c3c 4a5452 66716c 8b958d b3bbb0 dcdfd3')
LX=(-1.92,0.,1.92);LZ=(3.35,2.35,1.35);LAMP=np.array([(x,CE+.02,z,.46,.12,.62,i) for i,z in enumerate(LZ) for x in LX]+[(x,CE+.02,.35,.46,.12,.62,2) for x in LX],float)
@njit(parallel=True,fastmath=True,cache=True)
def trace(DX,DY,ZB,HW,FL,CE,PX,PZ0,PZ1,PD,DW,DT):
    """재질: 1천장 2바닥 3옆벽 4뒷벽 5수영장 바닥 6수영장 옆벽 7수영장 뒷벽 8문틀 9문틀 안쪽 20복도 벽 21복도 바닥 22복도 천장 23열린 문짝"""
    h,w=DX.shape;T=np.empty((h,w),np.float32);M=np.zeros((h,w),np.int16);N=np.zeros((h,w,3),np.float32);FW=.17
    for j in prange(h):
        for i in range(w):
            dx=DX[j,i];dy=DY[j,i];t=ZB;m=4;n0=0.;n1=0.;n2=-1.
            if dy<0 and CE/dy<t:t=CE/dy;m=1;n1=1.;n2=0.
            if dx!=0:
                s=1. if dx>0 else -1.;a=s*HW/dx
                if a<t:t=a;m=3;n0=-s;n1=0.;n2=0.
            if dy>0:
                a=FL/dy
                if a<t:
                    x=dx*a
                    if abs(x)<PX and PZ0<a<PZ1:
                        t=(FL+PD)/dy;m=5;n0=0.;n1=-1.;n2=0.
                        if PZ1<t:t=PZ1;m=7;n1=0.;n2=-1.
                        if dx!=0:
                            s=1. if dx>0 else -1.;b=s*PX/dx
                            if b<t:t=b;m=6;n0=-s;n1=0.;n2=0.
                    else:t=a;m=2;n0=0.;n1=-1.;n2=0.
            f=ZB-.06;x=dx*f;y=dy*f
            if f<t and abs(x)<DW+FW and y>DT-FW and not (abs(x)<DW and y>DT):t=f;m=8;n0=0.;n1=0.;n2=-1.
            elif (m==4 or (m==2 and t>ZB-.2)) and abs(dx*ZB)<DW and dy*ZB>DT:   # 문 안쪽: 노란 복도
                t=ZB+2.0;m=20;n0=0.;n1=0.;n2=-1.
                if dy>0 and FL/dy<t:t=FL/dy;m=21;n1=-1.;n2=0.
                if dy<0 and CE/dy<t:t=CE/dy;m=22;n1=1.;n2=0.
                if dx<0:
                    b=-(DW-.045)/dx
                    if ZB<b<ZB+1.05 and b<t and dy*b>DT+.03:t=b;m=23;n0=1.;n1=0.;n2=0.
                b=(DW if dx>0 else -DW)/dx if dx!=0 else 99.
                if b<ZB+.10 and b<t:t=b;m=9;n0=-1. if dx>0 else 1.;n1=0.;n2=0.
                if dy<0 and DT/dy<ZB+.10 and DT/dy<t:t=DT/dy;m=9;n0=0.;n1=1.;n2=0.
            T[j,i]=t;M[j,i]=m;N[j,i,0]=n0;N[j,i,1]=n1;N[j,i,2]=n2
    return T,M,N
def tiles(u,v,ts,seed,g=.036,Z=None):
    """타일: 밝기, 줄눈 마스크, 칸 번호, 모서리 빛"""
    a,b=u/ts,v/ts;i,j=np.floor(a),np.floor(b);fa,fb=a-i,b-j;e=np.minimum(np.minimum(fa,1-fa),np.minimum(fb,1-fb));k=i*17.3+j*5.71+seed;r=h01(k,1);L=.93+.10*r;L=np.where(h01(k,3)>.93,L*.90,L)
    hi=(np.minimum(fa,fb)<g*2.1)&(e>=g);lo=(np.minimum(1-fa,1-fb)<g*1.9)&(e>=g)&~hi;L=np.where(hi,L*1.10,np.where(lo,L*.88,L));return L,e<g,k,(fa,fb)
def pipe(img,pts,r,rp=None,lite=1.,dep=None,sh=0):
    """둥근 쇠막대(그림 좌표 도트)"""
    rp=K.MET if rp is None else rp;p=np.array(pts,float)*S;R_=r*S;x0,y0=np.maximum(np.floor(p.min(0)-R_-2),0).astype(int);x1,y1=np.ceil(p.max(0)+R_+3).astype(int);yy,xx=np.mgrid[y0:y1,x0:x1].astype(np.float32);D=np.full(yy.shape,1e9,np.float32);O=np.zeros(yy.shape,np.float32)
    for a,b in zip(p[:-1],p[1:]):
        d=b-a;l=np.hypot(*d)+1e-6;t=np.clip(((xx-a[0])*d[0]+(yy-a[1])*d[1])/l**2,0,1);ex,ey=xx-a[0]-t*d[0],yy-a[1]-t*d[1];q=np.hypot(ex,ey);m=q<D;D=np.where(m,q,D);O=np.where(m,(ex*.85+ey*.53)/R_,O)
    B=img[y0:y1,x0:x1];m=D[:B.shape[0],:B.shape[1]]<R_;o=O[:B.shape[0],:B.shape[1]];t=(.30+.62*np.exp(-((o+.38)/.30)**2)-.26*sm(.1,.9,o))*lite;B[m]=tone(rp,t)[m];return
def room():
    yy,xx=np.mgrid[0:H*S,0:W*S].astype(np.float32);DX=((xx+.5)/S-192)/192;DY=((yy+.5)/S-300)/192;T,M,N=trace(DX,DY,ZB,HW,FL,CE,PX,PZ0,PZ1,PD,DW,DT);X,Y,Z=DX*T,DY*T,T;A=np.ones_like(T);RP=np.full(T.shape,0,np.int8);is_=lambda *a:np.isin(M,a)
    U=np.where(is_(3,6,23),Z,X);V=np.where(is_(1,2,5,21,22),Z,Y);fine=fbm(U,V,.035,.035,3,3);big=fbm(U,V,.7,.7,5,4)
    # ── 타일: 바닥, 벽, 수영장
    til=is_(2,3,4,5,6,7);TV=np.where(is_(3,4),Y-FL,np.where(is_(6,7),Y-FL,Z));L,gr,k,(fa,fb)=tiles(np.where(is_(3,6),Z-PZ0,X+TS/2*(~is_(3,6))),TV,TS,np.select([M==2,M==3,M==4,M==5,M==6],[1,2,3,4,5],6)*31.7,Z=Z)
    far=sm(2.6,4.6,Z);A=np.where(til,L*(.95+.10*big),A);A=np.where(til&gr,.42+.18*far,A)
    row=np.floor(TV/TS);bl=(is_(3,4)&((row==-5)|(row==-7)&False))|(is_(6,7)&(row==0))|((M==2)&(np.abs(X)<PX+TS)&(Z>PZ0-TS)&(Z<PZ1+TS)&False);RP[bl&~gr]=1
    rim=(M==2)&(np.maximum(np.abs(X)-PX,np.maximum(PZ0-Z,Z-PZ1))<.085);A[rim]=1.06;RP[rim]=0;A[(M==2)&(np.abs(np.maximum(np.abs(X)-PX,np.maximum(PZ0-Z,Z-PZ1))-.085)<.010)]*=.55
    mis=til&(h01(k,7)>.991)&(Z<4.4)&~rim;RP[mis]=2;A[mis]=(.66+.35*fine+.12*((fa*6%1)<.2))[mis];A[mis&((fa<.10)|(fb<.10))]*=.45                                     # 떨어진 타일
    ck=til&~gr&~mis&(h01(k,9)>.90);c1=np.abs((fa-.5)*np.cos(k*3)+(fb-.5)*np.sin(k*3)+.16*(fbm(fa,fb,.22,.22,9,3)-.5)*2)<.018;A[ck&c1]*=.45
    # 때와 녹물, 구석 곰팡이
    drip=fbm(U,V*0,.07,1.,31,2);ln=.3+1.6*fbm(U,V*0,.3,1.,33,2);w=is_(3,4)*sm(.55,.74,drip)*sm(1,0,(Y-CE)/ln);tnt=np.zeros(T.shape+(4,),np.float32)
    st=np.clip(w*.55+sm(.60,.80,fbm(U,V,.42,.55,37,4))*til*.50+is_(3,4)*sm(.45,0,FL-Y)*sm(.45,.72,fbm(U,V,.2,.16,38,3))*.8+is_(5,6,7)*sm(.42,.70,fbm(U,V,.34,.30,39,4))*.55,0,1);A*=1-.34*st
    corner=np.minimum(np.where(is_(3,4),np.minimum(FL-Y,Y-CE),9),np.where(M==4,HW-np.abs(X),np.where(M==3,ZB-Z,np.where(M==2,np.minimum(HW-np.abs(X),ZB-Z),np.where(is_(7,6),np.where(M==7,PX-np.abs(X),PZ1-Z),np.where(M==5,np.minimum(PX-np.abs(X),PZ1-Z),9))))));A*=1-.34*np.exp(-np.clip(corner,0,9)/.12)
    # ── 천장
    c=M==1;tx=X/.5;ty=(Z-1.0167)*3;fx=np.abs((tx+.5)%1-.5)*.5;fy=np.abs((ty+.5)%1-.5)/3;g=c&((fx<.0135)|(fy<.0135));RP[c|(M==22)]=3;cell=np.floor(tx)*7.13+np.floor(ty)*3.77;pit=(fbm(X,Z,.0095,.0095,11,2)>.60)&(Z<3.2)
    A[c]=((.80+.16*h01(cell,1))*np.where(pit,.84,1))[c];A[c&~g&((fx<.026)|(fy<.026))]*=.7;A[g]=1.06
    for x0,z0,r in ((-1.2,1.7,.34),(1.05,2.6,.40),(2.2,3.2,.4),(-2.3,3.7,.42)):d=np.hypot(X-x0,Z-z0)/r+(fbm(X,Z,.11,.11,13,3)-.5)*.9;m=c&(d<1);A[m]*=np.where(d[m]>.86,.62,.82)
    hole=c&(np.floor(tx)==-2)&(np.floor(ty)==5)&~g;A[hole]=.10;A[hole&(np.abs(fbm(X,Z,.10,.10,17,3)-.5)<.03)]=.5                                               # 빠진 천장판
    add=np.zeros_like(T);pan=np.full(T.shape,-1,np.int8)
    for i,z in enumerate(LZ):
        for x in LX:
            o=c&(np.abs(X-x)<.5)&(np.abs(Z-z)<1/6);A[o]=.55;f=c&(np.abs(X-x)<.475)&(np.abs(Z-z)<.142);pan[f]=i;tb=np.minimum(np.abs(Z-z-.068),np.abs(Z-z+.068));v=np.where(tb<.030,1.,np.where(tb<.046,.90,.76));v=np.where(np.abs(X-x)>.455,.62,v);v=np.where(np.abs(Z-z)<.008,.55,v);add[f]=v[f]
    lampm=pan>=0
    # ── 문틀·문 안쪽
    RP[is_(8,9)]=4;A[M==8]=(.92+.14*fine)[M==8];q=np.maximum(np.abs(X)-DW,DT-Y);A[(M==8)&(q>.135)]*=1.35;A[(M==8)&(q<.03)]*=.6;A[M==9]=.7;RP[M==23]=5;A[M==23]=.8
    u=X;p=.125;q=(u/p)%1;wl=np.where(q<.46,1.,.86);wl=np.where(np.abs(q-.46)<.05,.70,wl);b=M==20;RP[b]=6;A[b]=(wl*(.95+.1*big))[b];bb=b&((Y>FL-.19)|(Y<CE+.075));RP[bb]=7;A[bb]=.9;RP[M==21]=8;A[M==21]=(.85+.25*fbm(X,Z,.2,.2,44,3))[M==21]
    # ── 빛
    nx,ny,nz=(N[...,i].copy() for i in range(3));f32=lambda v:v.astype(np.float32);no=np.zeros((1,3));E=lamps(f32(X),f32(Y),f32(Z),nx,ny,nz,LAMP,no,4,0.)
    dep_=np.where(is_(5,6,7),np.clip(1-.30*sm(0,PD,Y-FL),0,1),1);side=np.where(is_(5,6,7),.90,1);E*=(dep_*side)[None]
    for i in range(3):dd=(Z-LZ[i])**2+np.min([(X-x)**2 for x in LX],0)*.35;E[i]=np.where(c,.17*np.exp(-dd/.9)+.075/(1+dd*1.1),E[i])
    # 반들거리는 타일에 비친 등
    spec=np.zeros((3,)+T.shape,np.float32);jx=(h01(k,11)-.5)*.05;jz=(h01(k,12)-.5)*.05
    fl=is_(2,5);t2=np.where(fl,(CE-Y)/np.minimum(-DY,-1e-4),0);rx,rz=X+(DX+jx)*t2,Z+(1+jz)*t2
    bk=is_(4,7)&(DY<0)|((M==7));t3=np.where(M==4,(CE-Y)/np.minimum(DY+jz,-1e-4),0);bx_,bz=X+(DX+jx)*t3,ZB-t3
    sd=M==3;t4=np.where(sd,(CE-Y)/np.minimum(DY+jz,-1e-4),0);sx_,sz=X-(DX+jx)*t4,Z+t4
    for i,z in enumerate(LZ):
        for x in LX:
            for m,a,b_,amp in ((fl,rx,rz,.40),((M==4)&(DY<-.02),bx_,bz,.34),(sd&(DY<-.02),sx_,sz,.30)):spec[i]+=np.where(m&(np.abs(a-x)<.47)&(np.abs(b_-z)<.15),amp,0)
    spec*=np.where(til&~gr&~mis,1,0)*(1-.5*st)
    in_=is_(20,21,22,23,9);tot=E.sum(0);LL=1-np.exp(-tot*3.3);LL=LL**.80
    # 문으로 새어 드는 노란 빛
    gl=np.zeros(T.shape,np.float32);cnt=0
    for lx in np.linspace(-1.1,1.4,9):
        for lz in np.linspace(ZB+.55,ZB+1.5,5):
            ly=CE+.02;ex,ey,ez=lx-X,ly-Y,lz-Z;u_=(ZB-Z)/np.maximum(ez,1e-3);hx_,hy=X+ex*u_,Y+ey*u_;v=(np.abs(hx_)<DW)&(hy>DT);d2=ex*ex+ey*ey+ez*ez;cs=np.clip((ex*nx+ey*ny+ez*nz)/np.sqrt(d2),0,1);gl+=v*cs*np.clip(-ey/np.sqrt(d2),0,1)/d2*6;cnt+=1
    gl/=cnt;ex,ey,ez=-X,1.0-Y,ZB-.05-Z;d2=ex*ex+ey*ey+ez*ez+.12;cs=np.clip((ex*nx+ey*ny+ez*nz)/np.sqrt(d2),0,1)*.9+.1;gl=gl*2.4+.10*cs/d2*np.where(is_(4,8),.5,1);gl=np.where(in_,1,1-np.exp(-gl*1.7))
    bt=np.kron(B16[:H,:W],np.ones((S,S),np.float32))+.5
    def step(v,q=9.,j=.62):v=np.clip(v,0,1)*q;return (np.floor(v)+sm(.22,.78,np.clip((v%1)+(bt-.5)*j,0,1)))/q
    LL=np.where(in_,np.clip(.30+.62*np.exp(-((X-.25)/1.1)**2)*np.where(M==22,.8,1)-.22*(M==23)-.1*(M==9),0,1),LL);t=step(LL)*A*1.05+spec.sum(0)*LL
    img=np.zeros(T.shape+(3,),np.float32)
    for i,r in enumerate((TILE,BLUE,GREY,CEIL,GREY,K.DOOR,K.WALL,K.TRIM,K.CARP)):o=RP==i;img[o]=tone(r,t[o])
    rust=(w*.5+sm(.72,.86,fbm(U,V,.3,.45,71,4))*.6)*til*~gr;img=img*(1-.30*rust[...,None])+img*C('ffb070')*(.30*rust)[...,None]
    o=(M==22)&(np.abs(X-.12)<.42)&(np.abs(Z-ZB-1.15)<.14);img[o]=C('fbfbd8')
    glr=ramp('566a5e 8fb09c c9e6cf eefbea fbfffa ffffff');img[lampm]=tone(glr,add[lampm]);halo=np.zeros_like(T)
    for z in LZ:
        for x in LX:halo+=np.exp(-np.hypot(np.clip(np.abs(X-x)-.475,0,9),np.clip(np.abs(Z-z)-.142,0,9))/.085)
    img=np.where((c&~lampm)[...,None],img+halo[...,None]*C('5c7466')*.55,img)
    # ── 사다리와 배수구, 문 위 비상등
    P=lambda x,y,z:(192+192*x/z,300+192*y/z);lt=.95
    dr=(M==5)&(np.hypot(X-.0,(Z-2.66))<.135);d=np.hypot(X,Z-2.66);img[dr]=tone(K.MET,(.34+.25*(((d*30)%1)<.5)-.28*(np.hypot(((X*22)%1)-.5,((Z*22)%1)-.5)<.30))[dr]);img[(M==5)&(np.abs(d-.145)<.012)]*=.4
    for rx in (.62,1.12):   # 그림자
        for m0,oy in ((7,0),):
            sh=(M==7)&(np.abs(X-rx-.07)<.03);img[sh]*=.72
    for y in (.30,.62,.94):a=P(.62,FL+y,PZ1-.11);b=P(1.12,FL+y,PZ1-.11);pipe(img,[a,b],1.5,lite=.92)
    for rx in (.62,1.12):pipe(img,[P(rx,FL+1.24,PZ1-.11)]+[P(rx,FL-.44+.10*math.sin(a),PZ1+.075-.185*math.cos(a)) for a in np.linspace(0,-math.pi,9)]+[P(rx,FL-.02,PZ1+.26)],1.75)
    d_=down(img);s0=S//2;mat=M[s0::S,s0::S];dp=T[s0::S,s0::S];lm=lampm[s0::S,s0::S];s_=np.sign(X)[s0::S,s0::S]*np.isin(mat,(3,6))
    e=edges(np.where(np.isin(mat,(5,6,7)),50,0),np.where(np.isin(mat,(5,6,7)),dp+0.,dp),.055,.03)&~lm&~np.isin(mat,(20,21,22));k_=np.zeros((H,W),bool)
    for ax in (0,1):k_|=((mat!=np.roll(mat,1,ax))|(s_!=np.roll(s_,1,ax)))
    k_[0]=0;k_[:,0]=0;k_&=~lm&~np.roll(lm,1,0)&~np.roll(lm,1,1);d_[k_]*=.50
    fr=E/(tot+1e-5);fr=np.where(lampm,np.stack([(pan==i)*1. for i in range(3)]),fr);fr=np.where(in_,1/3,fr);lit=np.moveaxis(np.stack([down(np.clip(fr[i],0,1).astype(np.float32)) for i in range(3)]),0,-1);g_=down(gl.astype(np.float32));return np.clip(d_,0,1),lit,g_
def door_leaf():
    """쾅 닫히는 문짝 64x117"""
    w,h=64,117;yy,xx=np.mgrid[0:h*S,0:w*S].astype(np.float32);u=(xx+.5)/S/w;v=(yy+.5)/S/h;wood=fbm(u,v,.03,.5,51,3);A=.60+.14*wood
    for a in ((.15,.07,.85,.44),(.15,.53,.85,.92)):m,eu,ev=K.bx(u*w/h*1.,v,a[0]*w/h,a[1],a[2]*w/h,a[3],.022);A[m]*=.90;e=m&((eu!=0)|(ev!=0));A[e]*=np.where((ev<0)|(eu<0),.62,1.30)[e]
    A*=1-.25*sm(.75,1,v);img=tone(K.DOOR,A*.92);kd=np.hypot((u-.88)*w/h,v-.505);img[kd<.030]=tone(K.MET,.55+.35*(v[kd<.030]<.50));m=(np.abs(u-.82)<.085)&(np.abs(v-.505)<.0085);img[m]=C('d8d2bb');d=down(img);d[0]*=.4;d[:,0]*=.4;d[:,-1]*=.4;return d
if __name__=='__main__':
    d_,lit,g_=room();q=quant(np.clip(d_+B16[:H,:W,None]*.018,0,1),110);im=(q*255+.5).astype(np.uint8);write(im,'cut2/img/room.png');write(np.dstack([(np.round(lit*63)/63*255).astype(np.uint8),(np.round(g_*63)/63*255).astype(np.uint8)]),'cut2/img/room_lit.png')
    l=door_leaf();write((quant(l,24)*255+.5).astype(np.uint8),'cut2/img/leaf.png');show([np.dstack([im,np.full(im.shape[:2],255,np.uint8)]),Image.open(HERE.parents[1]/'intro-cutscene/cut2/proj/img/room.png')],'/tmp/z/room.png',2)
