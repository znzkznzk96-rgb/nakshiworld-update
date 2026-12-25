# 백룸 복도: 광선을 쏘아 실제 거리로 그린다. 반폭 1, 눈높이 0. python3 corridor.py
from inner import *
W,H=384,688;CE=-300/192;FL=388/192;FAR=30.
OP=np.array([(1,2.12,3.14),(-1,2.80,3.78),(-1,5.55,6.45),(1,4.85,5.75),(1,7.6,8.4),(-1,9.0,9.8),(1,11.2,12.1),(-1,13.2,14.2),(1,16.,17.)],float)           # 옆 통로
DOORS=[(-1,1.44,2.44,-.93),(1,3.72,4.42,-.93),(-1,4.35,5.05,-.93),(1,6.35,7.05,-.93),(-1,7.1,7.8,-.93)];SW=1.26
LZ=[1.35+i for i in range(9)];LAMP=np.array([(0,CE+.02,z,.46,.12,1.,i) for i,z in enumerate(LZ)]+[(0,CE+.02,.35,.46,.12,1.,0)]+[(0,CE+.02,z+.35,.46,.12,1.,8) for z in range(10,24)],float)
WALL=ramp('14100c 261d12 3f3219 5f4d22 83702d a5913b c3ae4c dcc964 efe189');CARP=ramp('130f0c 231a12 392b19 554224 735c31 917843 ae9558 c8b173 e0cd94');CEIL=ramp('12110d 23211a 383527 524e38 6f6a4b 8d8762 aaa47b c6c197 e2deb9')
TRIM=ramp('0d0907 17100b 241810 342418 473322 5e4630 7a5e40 9a7b55');DOOR=ramp('110e08 1e180d 302817 463b22 5f5130 7a6a42 978657 b4a474 d2c496');MET=ramp('15161a 2a2c30 484a4c 6d6d68 97958a c2bfae ece8d4')
@njit(parallel=True,fastmath=True,cache=True)
def trace(DX,DY,OP,DR,opn,ang):
    """눈(0,0,0)에서 쏜 광선이 처음 닿는 곳. 재질: 1천장 2바닥 3벽 4통로벽 5문짝 6문틀 7문홈 8끝 9열린 문짝 10문 안쪽"""
    h,w=DX.shape;T=np.empty((h,w),np.float32);M=np.zeros((h,w),np.int16);N=np.zeros((h,w,3),np.float32);U=np.zeros((h,w),np.float32);V=np.zeros((h,w),np.float32);FW=.066
    for j in prange(h):
        for i in range(w):
            dx=DX[j,i];dy=DY[j,i];t=30.;m=8;n0=0.;n1=0.;n2=-1.;u=dx*t;v=dy*t
            if dy<0:
                a=(-300/192)/dy
                if a<t:t=a;m=1;n1=1.;n2=0.
            elif dy>0:
                a=(388/192)/dy
                if a<t:t=a;m=2;n1=-1.;n2=0.
            if dx!=0:
                s=1. if dx>0 else -1.;a=s/dx;f=.955*s/dx
                for q in range(DR.shape[0]):     # 문틀(벽에서 튀어나옴)
                    if DR[q,0]!=s:continue
                    z0=DR[q,1];z1=DR[q,2];top=DR[q,3]
                    y=dy*f
                    if f<t and z0-FW<f<z1+FW and y>top-FW and not (z0<f<z1 and y>top):t=f;m=6;n0=-s;n1=0.;n2=0.
                    b=z0-FW;x=dx*b*s;y=dy*b
                    if b<t and .955<x<1. and y>top-FW:t=b;m=6;n0=0.;n1=0.;n2=-1.
                    if dy<0:
                        b=top/dy;x=dx*b*s
                        if b<t and .955<x<1.045 and z0<b<z1:t=b;m=7;n0=0.;n1=1.;n2=0.
                    b=z1;x=dx*b*s;y=dy*b
                    if b<t and .955<x<1.05 and y>top:t=b;m=6;n0=0.;n1=0.;n2=-1.
                if a<t:
                    y=dy*a;hole=0
                    for o in range(OP.shape[0]):
                        if OP[o,0]==s and OP[o,1]<a<OP[o,2]:hole=1;b=OP[o,2]
                    if hole:
                        if b<t:t=b;m=4;n0=0.;n1=0.;n2=-1.
                    else:
                        dr=-1
                        for q in range(DR.shape[0]):
                            if DR[q,0]==s and DR[q,1]<a<DR[q,2] and y>DR[q,3]:dr=q
                        if dr<0:t=a;m=3;n0=-s;n1=0.;n2=0.
                        elif opn and dr==0:         # 열린 문: 안쪽은 어둡고, 바로 뒤 벽 두께만 보인다
                            c=DR[dr,2];x=dx*c*s
                            if x<1.10 and c<t:t=c;m=7;n0=0.;n1=0.;n2=-1.
                            else:
                                c=DR[dr,3]/dy if dy<0 else 99.
                                if c<t and c<a*1.10:t=c;m=7;n0=0.;n1=1.;n2=0.
                                elif not (m==2 and t<a*1.12):t=a*1.05;m=10;n0=-s;n1=0.;n2=0.
                        else:
                            c=1.045*s/dx
                            if c<DR[dr,2] and dy*c>DR[dr,3]:
                                if c<t:t=c;m=5;n0=-s;n1=0.;n2=0.
                            elif DR[dr,2]<t and dy*DR[dr,2]>DR[dr,3]:t=DR[dr,2];m=7;n0=0.;n1=0.;n2=-1.
                            elif dy<0 and DR[dr,3]/dy<t:t=DR[dr,3]/dy;m=7;n0=0.;n1=1.;n2=0.
            if opn:       # 복도로 열린 문짝
                hx_=-1.*.985;hz=DR[0,2];L=DR[0,2]-DR[0,1];ex=math.sin(ang);ez=-math.cos(ang);nx=ez;nz=-ex   # 문짝 법선(안쪽 면)
                den=dx*nx+nz
                if abs(den)>1e-6:
                    b=(hx_*nx+hz*nz)/den;px=dx*b-hx_;pz=b-hz;l=px*ex+pz*ez;y=dy*b
                    if 0<b<t and 0<l<L and DR[0,3]+.02<y<388/192-.02:t=b;m=9;n0=nx;n1=0.;n2=nz;u=l;v=y
                # 문짝 옆면(두께)
                tx=hx_+ex*L;tz=hz+ez*L;d2=dx*ex+ez
                if abs(d2)>1e-6:
                    b=(tx*ex+tz*ez)/d2;px=(dx*b-tx)*(-nx)+(b-tz)*(-nz);y=dy*b
                    if 0<b<t and 0<px<.05 and DR[0,3]+.02<y<388/192-.02 and d2<0:t=b;m=11;n0=ex;n1=0.;n2=ez;u=px;v=y
            T[j,i]=t;M[j,i]=m;N[j,i,0]=n0;N[j,i,1]=n1;N[j,i,2]=n2
            if m!=9 and m!=11:u=dx*t if (m in(1,2,4,7,8)) else t;v=dy*t
            U[j,i]=u;V[j,i]=v
    return T,M,N,U,V
def bx(u,v,u0,v0,u1,v1,w):
    """튀어나온 네모판: 안쪽 마스크, 기울기 u,v"""
    d=np.minimum(np.minimum(u-u0,u1-u),np.minimum(v-v0,v1-v));m=d>0;e=(d<w)&m;hu=np.minimum(u-u0,u1-u)<np.minimum(v-v0,v1-v);su=np.where(u-u0<u1-u,-1.,1.);sv=np.where(v-v0<v1-v,-1.,1.);return m,np.where(e&hu,su,0),np.where(e&~hu,sv,0)
def corridor(opn=False,ang=.55,S=S):
    yy,xx=np.mgrid[0:H*S,0:W*S].astype(np.float32);DX=((xx+.5)/S-192)/192;DY=((yy+.5)/S-300)/192;DR=np.array(DOORS,float)
    T,M,N,U,V=trace(DX,DY,OP,DR,1 if opn else 0,ang);X=DX*T;Y=DY*T;Z=T;s=np.sign(X);far=sm(2.2,6.5,Z);near=1-far
    A=np.ones_like(T);RP=np.zeros(T.shape,np.int8);bu=np.zeros_like(T);bv=np.zeros_like(T);add=np.zeros_like(T);tint=np.zeros(T.shape+(4,),np.float32)
    def paint(m,c,a=1.):
        c=C(c);a=np.broadcast_to(np.asarray(a,np.float32),T.shape);q=m&(a>0);tint[q,:3]=c;tint[q,3]=a[q]
    n1=fbm(U,V,.55,.55,3,4);n2=fbm(U,V,.10,.10,5,3);g=fbm(U,V,.012,.012,7,2)
    # ── 벽지: 넓은 줄과 가는 줄, 작은 마름모 무늬, 위에서 흘러내린 물자국
    w=np.isin(M,(3,4));u=np.where(M==4,X,Z);p=.125;q=(u/p)%1;st=np.where(q<.46,1.0,.86);st=np.where(np.abs(q-.46)<.035,.66,st);st=np.where((q>.93),.70,st);st=np.where(np.abs(q-.73)<.028,.98,st)
    vv=(V/.17+np.floor(u/p)*.5)%1;mo=(np.abs(q-.23)/.17+np.abs(vv-.5)/.26);st=np.where((mo<1)&(mo>.62),st*.86,st);k=sm(4.6,2.0,Z)*np.where(M==4,sm(6,2.,Z),1)
    A=np.where(w,(st*k+.925*(1-k))*(.93+.12*n1),A)
    drip=fbm(u,V*0,.09,1.,31,2);ln=.25+1.5*fbm(u,V*0,.35,1.,33,2);wt=w*sm(.52,.72,drip)*sm(1,.0,(V-CE)/ln);A=A*(1-.26*wt);stn=w*sm(.60,.74,fbm(u,V,.5,.8,37,4));A=A*(1-.16*stn)
    low=w*sm(.55,0,FL-.17-V)*sm(.35,.65,fbm(u,V,.16,.3,39,3));A=A*(1-.24*low)
    for z0,s0,v0,l in ((1.13,1,-1.44,.62),(2.66,-1,-1.42,.55),(3.48,1,-1.44,.7),(1.92,1,.95,.34)):      # 들뜬 벽지 이음매
        z1=z0+.020+.030*sm(0,1,(V-v0)/l)*(1-sm(.7,1,(V-v0)/l))+.012*(fbm(V,V*0,.09,1,41,2)-.5);m=(M==3)&(s==s0)&(V>v0)&(V<v0+l)&(Z>z0)&(Z<z1);A[m]=.50;m2=(M==3)&(s==s0)&(V>v0)&(V<v0+l)&(Z>=z1)&(Z<z1+.012);A[m2]=1.12
    ba=w&(V>FL-.19);cr=w&(V<CE+.075);RP[w]=0;RP[ba|cr]=3;A[ba|cr]=(.80+.25*n2)[ba|cr];hi=ba&(V<FL-.168);A[hi]*=1.55;A[ba&(np.abs(V-FL+.150)<.010)]*=.55;A[cr&(V>CE+.058)]*=1.5
    ao=w*(np.exp(-np.clip(V-CE,0,9)/.11)*.30+np.exp(-np.clip(FL-V,0,9)/.12)*.30);A*=1-ao
    # ── 천장: 석고판과 틀, 얼룩
    c=M==1;ty=(Z-1.0167)/(1/3);tx=X/.5;fx=np.abs((tx+.5)%1-.5)*.5;fy=np.abs((ty+.5)%1-.5)/3;gr=c&((fx<.0135)|(fy<.0135));RP[c]=2;cell=np.floor(tx)*7.13+np.floor(ty)*3.77
    pit=(fbm(X,Z,.0095,.0095,11,2)>.60)&(Z<3.2);A[c]=((.88+.16*h01(cell,1)+.10*(n2-.5))*np.where(pit,.84,1))[c];sg=np.where(h01(cell,2)>.86,.80,1);A[c]*=sg[c]
    for x0,z0,r in ((-.72,1.62,.30),(.78,2.45,.34),(-.6,3.9,.42),(.62,1.12,.2)):d=np.hypot(X-x0,Z-z0)/r+(fbm(X,Z,.11,.11,13,3)-.5)*.9;m=c&(d<1);A[m]*=np.where(d[m]>.86,.66,.85);
    A[gr]=1.12;A[c&~gr&((fx<.026)|(fy<.026))]*=.70;A[c&(np.abs(X)>.955)]*=.6
    lampm=np.zeros(T.shape,bool);pan=np.full(T.shape,-1,np.int8)
    for i,z in enumerate(LZ+[z+.35 for z in range(10,24)]):
        o=c&(np.abs(X)<.5)&(np.abs(Z-z)<1/6);A[o]=.55;f=c&(np.abs(X)<.475)&(np.abs(Z-z)<.142);pan[f]=min(i,8)
        tb=np.minimum(np.abs(Z-z-.068),np.abs(Z-z+.068));v=np.where(tb<.030,1.,np.where(tb<.046,.90,.76));v=np.where(np.abs(X)>.455,.62,v);v=np.where(np.abs(Z-z)<.008,.55,v);add[f]=(v*(1 if i<9 else .92**(i-8)))[f];lampm|=f
    # ── 바닥 카펫: 올, 얼룩, 사람이 다닌 자국
    f=M==2;RP[f]=1;path=np.exp(-(X/.42)**2);A[f]=(.86+.20*n1+.16*(g-.5)*sm(3.2,1.,Z)+.10*(n2-.5)+.06*path)[f]
    s1=fbm(X,Z,.42,.55,21,5)+.05*(g-.5);s2=fbm(X,Z,.16,.22,23,4)+.05*(g-.5);A[f&(s1>.585)]*=.86;A[f&(s1>.66)]*=.86;A[f&(s2>.70)]*=.90;A[f&(s1<.33)]*=1.07
    i_,j_=np.floor((xx+.5)/S),np.floor((yy+.5)/S);sp=h01(i_*1.731+j_*37.17,1);k=sm(5.,1.3,Z);A[f]*=(1+k*(.13*(sp>.80)-.15*(sp<.17)))[f]     # 카펫 올
    th=f&(np.abs(X)>.955)&np.any([(s==q[0])&(Z>q[1])&(Z<q[2]) for q in DOORS],axis=0);RP[th]=3;A[th]=.7
    A[f]*=(1-.42*np.exp(-(1-np.abs(X))/.10)*(np.abs(X)<1)*(~th))[f]
    # ── 문: 판 두 장, 손잡이, 107 번호판, 틀
    d=M==5;RP[np.isin(M,(5,9,11))]=4;RP[np.isin(M,(6,7))]=3;fr=np.isin(M,(6,7));A[fr]=(1.12+.2*(n2-.5))[fr];gu=np.zeros_like(T);gv=np.zeros_like(T)
    for q,(sd,z0,z1,top) in enumerate(DOORS):
        o=d&(s==sd)&(Z>z0)&(Z<z1);uu=(Z-z0)/(z1-z0) if True else 0;
        if opn and q==0:o=M==9;uu=1-U/(z1-z0)
        vv=(V-top)/(FL-top);wood=fbm(uu,vv,.035,.6,51+q,3);A[o]=(.90+.20*wood)[o];A[o&(vv>.93)]*=.80
        for a in ((.15,.07,.85,.44),(.15,.53,.85,.92)):m,eu,ev=bx(uu,vv*2.6,a[0],a[1]*2.6,a[2],a[3]*2.6,.045);m&=o;A[m]*=.93;e=m&((eu!=0)|(ev!=0));A[e]*=np.where((ev<0)|((eu>0)),.60,1.30)[e]
        sidek=.10 if not (opn and q==0) else .10;ku=1-sidek if False else sidek
        kd=np.hypot((uu-ku)*1.0,(vv-.505)*2.9);RP[o&(kd<.060)]=5;A[o&(kd<.060)]=1.15;A[o&(kd<.060)&(uu>ku+.02)]=.75;A[o&(np.hypot(uu-ku-.02,(vv-.52)*2.9)<.062)&(kd>=.060)]*=.55
        m=o&(np.abs(uu-ku-.05)<.085)&(np.abs(vv-.505)<.0065);RP[m]=5;A[m]=1.05
    if opn:A[M==11]=1.2
    # ── 벽에 붙은 것들: 문 옆 스위치, 콘센트, 갈라진 자리
    def plate(s0,z0,z1,v0,v1,b=.012):
        m,eu,ev=bx(Z,V,z0,v0,z1,v1,b);m&=(M==3)&(s==s0);sh=(M==3)&(s==s0)&(Z>z0+.008)&(Z<z1+.022)&(V>v0+.02)&(V<v1+.030)&~m;A[sh]*=.62;RP[m]=5;A[m]=.92;A[m&(ev<0)]=1.2;A[m&((ev>0)|(eu>0))]=.60;return m
    m=plate(-1,SW-.045,SW+.045,.26,.47);A[m&(np.abs(Z-SW)<.017)&(np.abs(V-.365)<.050)]=.62;A[m&(np.abs(Z-SW)<.013)&(np.abs(V-.345)<.026)]=1.25
    for s0,z0 in ((1,1.62),(-1,2.62),(1,3.45),(-1,4.1)):
        m=plate(s0,z0-.05,z0+.05,1.36,1.56)
        for v0 in (1.42,1.50):A[m&(np.abs(V-v0)<.020)&(np.abs(np.abs(Z-z0)-.018)<.007)]=.18
    # ── 빛
    nx,ny,nz=N[...,0]+0,N[...,1]+0,N[...,2]+0;E=lamps(X.astype(np.float32),Y.astype(np.float32),Z.astype(np.float32),nx,ny,nz,LAMP,OP,4,1.06);tot=E.sum(0)
    ce=(M==1);tot_c=np.zeros_like(tot);Ec=E.copy()
    for i in range(E.shape[0]):   # 천장은 벽·바닥에서 되비친 빛
        dd=(Z-LZ[i])**2+(np.abs(X)*.5)**2;Ec[i]=.34*np.exp(-dd/.9)+.16/(1+dd*1.3)
    E=np.where(ce[None],Ec*.95,E);
    if opn:         # 문 안쪽은 푸른 어둠, 열린 문짝은 안쪽 면이 어둡다
        E[:,M==9]*=.62;E[:,M==10]*=.0
    tot=E.sum(0)+1e-5;frac=E/tot
    L=1-np.exp(-tot*2.1);L=L**.80*(1-.022*np.clip(Z,0,20))*np.where(Z>11,sm(27,11,Z)**1.5,1)
    bt=np.kron(B16[:H,:W],np.ones((S,S),np.float32))+.5;q=9.;L=np.clip(L,0,1)*q;L=(np.floor(L)+sm(.22,.78,np.clip((L%1)+(bt-.5)*.62,0,1)))/q       # 빛을 아홉 단계로 끊고 경계만 점으로 섞는다
    t=L*A*1.04
    img=np.zeros(T.shape+(3,),np.float32)
    for i,r in enumerate((WALL,CARP,CEIL,TRIM,DOOR,MET)):o=RP==i;img[o]=tone(r,t[o])
    if opn:
        o=M==10;dz=(Z-DOORS[0][1])/1.0;fy=(V+.93)/2.95;wv=.5+.5*np.sin(Z*26+V*5+3*fbm(Z,V,.3,.3,61,2));img[o]=mixc('02070d','0b3a4a',np.clip(.18+.55*np.exp(-((dz-.62)/.30)**2)*np.exp(-((fy-.62)/.34)**2)+.18*wv*sm(.35,1,fy),0,1))[o];gd=o&(Z<2.42)&((np.abs(((Z*3.1+.3)%1)-.5)>.475)|(np.abs(((V*2.4)%1)-.5)>.475));img[gd]*=.62
    img[M==8]=0;gl=ramp('6d6a3c a9a85c dcdf8d f4f6be fdfde6 ffffff');img[lampm]=tone(gl,add[lampm])
    # 등 둘레에 번지는 빛(천장)
    halo=np.zeros_like(T)
    for i,z in enumerate(LZ):dx=np.clip(np.abs(X)-.475,0,9);dz_=np.clip(np.abs(Z-z)-.142,0,9);halo+=np.exp(-np.hypot(dx,dz_)/.085)
    img=np.where((ce&~lampm)[...,None],img+halo[...,None]*C('6f7440')*.62,img)
    img*=(1-.0*far)[...,None]
    # 문 열린 틈으로 바닥·문틀에 새어 나온 푸른빛
    if opn:
        gb_=np.exp(-((X+1.0)/.42)**2)*np.exp(-((Z-1.98)/.42)**2)*(M==2)+.7*(M==7)+.55*(M==6)*(Z>1.4)*(Z<2.6)*(X<0)*np.exp(-np.clip(V+.9,0,9)*0);gb_=gb_*min(1,.25+ang/.6);gb_=np.where(M==2,np.floor(gb_*5+bt)/5,gb_);img=img*(1-.35*gb_[...,None])+C('1f8f9c')*(gb_*.34)[...,None]
    ln=np.zeros((9,H,W),np.float32)
    pf=np.zeros((9,)+T.shape,np.float32)
    for i in range(9):pf[i]=np.where(lampm,(pan==i)*1.,frac[i]);ln[i]=down(pf[i])
    d_=down(img);mat=M[S//2::S,S//2::S];dep=T[S//2::S,S//2::S];sd=np.where(np.isin(M,(3,5,6)),s,0)[S//2::S,S//2::S];lm=lampm[S//2::S,S//2::S]
    e=edges(mat,dep,.055,.03)&~lm&(mat!=8);d_[e]*=.46
    k=np.zeros((H,W),bool)       # 재질이 바뀌는 모서리 가는 선
    for ax in (0,1):k|=((mat!=np.roll(mat,1,ax))|(sd!=np.roll(sd,1,ax)))&(dep<9)
    k[0]=0;k[:,0]=0;k&=~e&~lm&~np.roll(lm,1,0)&~np.roll(lm,1,1);d_[k]*=.62
    return np.clip(d_,0,1),np.clip(ln,0,1),mat,dep
def finish(d_,k=96,pal=None):return quant(np.clip(d_+B16[:H,:W,None]*.020,0,1),k,pal)
def write_lit(ln,f):
    for a in range(3):q=np.moveaxis(ln[a*3:a*3+3],0,-1);write((np.round(q*63)/63*255).astype(np.uint8),f%'abc'[a])
ANG=(.07,.15,.23,.32,.44,.56)       # 문이 열리는 각도
BOX=(44,150,176,580)
if __name__=='__main__':
    import time;t0=time.time();d_,ln,mat,dep=corridor();Q=[corridor(True,a)[0] for a in ANG];x0,y0,x1,y1=BOX;pal=palette(np.concatenate([d_,Q[-1]],1),112);f=lambda c:(finish(c,pal=pal)*255+.5).astype(np.uint8)
    im=f(d_);write(im,'cut1/img/corridor.png');write(im,'cut2/img/corridor.png');write_lit(ln,'cut1/img/lit_%s.png');ds=[f(q)[y0:y1,x0:x1] for q in Q]
    for i,q in enumerate(ds):write(q,'cut2/img/door_%d.png'%i)
    print('%.1f'%(time.time()-t0));al=lambda q:np.dstack([q,np.full(q.shape[:2],255,np.uint8)]);show([al(q) for q in ds[::2]]+[al(ds[-1])],'/tmp/z/door.png',2)
