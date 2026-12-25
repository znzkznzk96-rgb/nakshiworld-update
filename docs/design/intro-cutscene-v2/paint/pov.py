# 2컷 시계 시점: 타일 바닥(마른 바닥), 물이 번지는 순서 지도, 다리 층
from kept import *
from inner import ramp,tone
from scipy import ndimage as nd
HZ=-1100.;TP=78.;TILE=ramp('0c1718 16292a 26413f 3d605d 5a837e 7ea79f a3c9bf c6e4d9 e4f7ec fbfffa')
def ground(w,h):
    yy,xx=np.mgrid[0:h*S,0:w*S].astype(np.float32);X=(xx+.5)/S;Y=(yy+.5)/S;d=(640-HZ)/(Y-HZ);return X,Y,(X-180)*d,d*(640-HZ)*.92+0.       # 바닥 좌표(멀수록 촘촘)
def floor_tile(w=360,h=640):
    X,Y,u,z=ground(w,h);v=(z-z.min());a,b=(u+30)/TP,v/TP;i,j=np.floor(a),np.floor(b);fa,fb=a-i,b-j;e=np.minimum(np.minimum(fa,1-fa),np.minimum(fb,1-fb))*TP;k=i*17.3+j*5.71+9;r=h01(k,1)
    n=fbm(u,v,46,46,5,4);f=fbm(u,v,3.,3.,7,3);g=e<1.7;L=.80+.07*r+.10*(n-.5)+.03*(f-.5);wx=np.minimum(fa,1-fa)*TP;wy=np.minimum(fb,1-fb)*TP
    L=np.where(e>1.7,L-.16*np.exp(-(e-1.7)/3.2),L);hi=(e>=1.7)&(e<3.6)&((fb>.5)&(wy<3.6)|(fa<.5)&(wx<3.6));L=np.where(hi,L+.10,L)                                                # 볼록한 모서리
    L=np.where(g,.33+.10*f,L);st=sm(.56,.74,fbm(u,v,60,40,31,4))*.13+sm(.55,.75,fbm(u,v,14,14,33,3))*np.exp(-e/7.)*.16;L-=st*(~g)
    for ii in range(9):          # 금 간 타일
        q=np.random.default_rng(20+ii);cx,cy=q.uniform(-170,170),q.uniform(0,560);t=q.uniform(0,3.14);du,dv=u-cx,v-cy;c=du*math.sin(t)-dv*math.cos(t)+7*(fbm(u,v,11,11,40+ii,3)-.5)*2;l=np.abs(du*math.cos(t)+dv*math.sin(t));m=(np.abs(c)<.75)&(l<q.uniform(16,38))&~g;L=np.where(m,.42,L);L=np.where((c>.75)&(c<1.7)&(l<30)&~g,L+.05,L)
    # 천장 등이 비친 자리(반들거림): 줄눈에서 끊긴다
    jx=(h01(k,11)-.5)*9;jy=(h01(k,12)-.5)*9
    for x0,y0,w0,h0,am in ((176,74,74,17,.20),(176,128,74,17,.15)):dx=np.abs(X+jx-x0)-w0;dy=np.abs(Y+jy-y0)-h0;L=np.where(~g,L+am*sm(5,-3,np.maximum(dx,dy)),L)
    L*=1-.20*sm(210,420,np.hypot(X-180,(Y-250)*.72));return L,g,e,(X,Y,u,v,k)
def dots_(L,q=9.,j=.62):
    h,w=L.shape[0]//S,L.shape[1]//S;bt=np.kron(B16[:h,:w],np.ones((S,S),np.float32))+.5;v=np.clip(L,0,1)*q;return (np.floor(v)+sm(.22,.78,np.clip((v%1)+(bt-.5)*j,0,1)))/q
def seep(g,w=360,h=640,seed=4,boots=None):
    """물이 닿는 때(0~1): 줄눈 여기저기서 먼저 배어 나와 타일 안쪽으로 번진다"""
    G_=g[S//2::S,S//2::S];X,Y=np.meshgrid(np.arange(w,dtype=np.float32),np.arange(h,dtype=np.float32));s=fbm(X,Y,70,70,seed,2);s=(s-s.min())/(s.max()-s.min());s=np.clip(s+.10*(fbm(X,Y,9,9,seed+1,2)-.5),0,1)*.50;T=np.full((h,w),9.,np.float32)
    if boots is not None:G_=G_|boots
    for q in np.linspace(0,.5,26):
        m=G_&(s<=q)
        if m.any():T=np.minimum(T,q+nd.distance_transform_edt(~m)/(40./.46))
    T+=.05*(fbm(X,Y,6,6,seed+2,2)-.5);return np.clip(T/T.max(),0,1),G_
def loose_legs(lg):
    """화면 밖으로 이어지는 왼다리·오른다리 그림(3컷에서 허공에 흔들 때 쓴다). 바깥은 다리 방향으로 끌어 채운다"""
    for nm,x0,x1,ax in (('l',-90,186,(-.39,.92)),('r',186,460,(.33,.94))):
        w,h=x1-x0,480;Y,X=np.mgrid[0:h,0:w];X=X+x0;Y=Y+320;k=np.zeros((h,w));dx,dy=ax
        for _ in range(260):o=(X-k*dx<3)|(X-k*dx>355)|(Y-k*dy>637);k=np.where(o,k+1,k)
        x=np.clip(np.round(X-k*dx),3,355).astype(int);y=np.clip(np.round(Y-k*dy),0,637).astype(int);im=lg[y,x].copy();im[(x<186)!=(nm=='l')]=0;write(im,'cut3/img/leg_%s.png'%nm)
if __name__=='__main__':
    lg,TR,lm=legs();write(lg,'cut2/img/legs.png');write((heights(TR,lm)*255+.5).astype(np.uint8),'cut2/img/legs_h.png');write(arm(),'cut2/img/arm.png');loose_legs(lg);L,gr,e,_=floor_tile();a=lg[...,3]>0;sh=np.kron(a.astype(np.float32),np.ones((S,S),np.float32));sd=np.zeros_like(sh)
    for dx,dy,k in ((7,9,.5),(14,16,.5)):sd+=k*cv2.warpAffine(sh,np.float32([[1,0,dx*S],[0,1,dy*S]]),(sh.shape[1],sh.shape[0]))
    sd=cv2.GaussianBlur(sd,(0,0),S*1.6);sd=np.where(sd>.62,1,np.where(sd>.22,.6,0));t=dots_(L)*(1-.40*sd);im=tone(TILE,t);d=quant(np.clip(down(im)+B16[:640,:360,None]*.014,0,1),48);write((d*255+.5).astype(np.uint8),'cut2/img/floor.png')
    T,G_=seep(gr);write((T*255+.5).astype(np.uint8),'cut2/img/seep.png');ys,xs=np.nonzero(G_&(T<.24)&~a);R_=np.random.default_rng(3);o=R_.permutation(len(xs));P=[]
    for i in o:
        if all((xs[i]-x)**2+(ys[i]-y)**2>28**2 for x,y in P) and 6<xs[i]<354 and 6<ys[i]<634:P.append((int(xs[i]),int(ys[i])))
        if len(P)>=44:break
    open('/tmp/seep.txt','w').write('['+', '.join('Vector2(%d, %d)'%p for p in P)+']');print(len(P))
    c=Image.fromarray((d*255).astype(np.uint8)).convert('RGBA');c.alpha_composite(Image.fromarray(lg));arm=Image.open(OUT/'cut2/img/arm.png');c2=c.copy();c2.alpha_composite(arm,(0,190));show([c,c2,Image.fromarray((T*255).astype(np.uint8)).convert('RGBA')],'/tmp/z/pov.png',2)
