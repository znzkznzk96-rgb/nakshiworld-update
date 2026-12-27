"""결과 카드 다섯. 도트 352x404. 살은 (12,16)~(340,392). 창 (26,46)~(326,214), 글 자리 (26,232)~(326,378).
키가 작은 화면에서는 창 가운데 줄을 덜어 내므로, 창 높이 구간(y 70~190)의 양옆 테는 무늬가 고르게 이어지게 한다."""
from kit import *
W,H=352,404
X0,Y0,X1,Y1=18,24,510,588                 # 살 바깥(칸)
WX0,WY0,WX1,WY1=39,69,489,321             # 창
PX0,PY0,PX1,PY1=39,348,489,567            # 글 자리
def ring(g,x0,y0,x1,y1,rad,t,z,alb,h=5.,line=1.,flat=.0,emis=None):
    """둥글게 솟은 테"""
    r=g.box(x0-1,y0-1,x1+1,y1+1);d=rrect(r,x0,y0,x1,y1,rad);r.m=r.m&(d>0)&(d<t);gy,gx=np.gradient(d);q=np.clip(d/t*2-1,-1,1);q=np.sign(q)*np.clip((np.abs(q)-flat)/(1-flat),0,1);c=np.sqrt(np.clip(1-q*q,0,1));A=alb(r,d) if callable(alb) else alb
    g.put(r,A,(gx*S*q*1.0,gy*S*q*1.0,c+.12),z+c*h,1,line=line,emis=emis(r,d) if emis else None)
def panel(g,z,alb,edge,deep=2.2):
    slab(g,PX0-3,PY0-3,PX1+3,PY1+3,7,z,edge,2.,1.2);slab(g,PX0,PY0,PX1,PY1,5,z+2.4,alb,1.6,.4,line=.7)
def hole(a,x0=26,y0=46,x1=326,y1=214,rad=5):
    """창을 뚫는다"""
    yy,xx=np.mgrid[0:a.shape[0],0:a.shape[1]];dx=np.abs(xx+.5-(x0+x1)/2)-(x1-x0)/2+rad;dy=np.abs(yy+.5-(y0+y1)/2)-(y1-y0)/2+rad;d=rad-(np.hypot(np.maximum(dx,0),np.maximum(dy,0))+np.minimum(np.maximum(dx,dy),0));a=a.copy();a[d>0]=0;return a
def body(g,z,alb):slab(g,X0+6,Y0+6,X1-6,Y1-6,10,z,alb,4,1.5)
def paper(c,seed,sp=.10):
    def f(r,d):
        n=fbm(r.X,r.Y,60,40,seed,4);A=C(c)*(1-sp*.5+sp*n)[...,None];A=A*(1-.20*(1-sm(0,16,d+(fbm(r.X,r.Y,9,9,seed+3,2)-.5)*7)))[...,None];return A
    return f
def leaf(g,x,y,l,w,a,z,c):
    ca,sa=math.cos(a),math.sin(a);t=np.linspace(0,1,9);up=[(x+ca*l*u+sa*w*math.sin(u*math.pi)**.8,y+sa*l*u-ca*w*math.sin(u*math.pi)**.8) for u in t];dn=[(x+ca*l*u-sa*w*.8*math.sin(u*math.pi)**.8,y+sa*l*u+ca*w*.8*math.sin(u*math.pi)**.8) for u in t[::-1]]
    for p,k,n in ((up+[(x,y)],1.15,(sa*.5,-ca*.5,.8)),(dn+[(x+ca*l,y+sa*l)],.78,(-sa*.5,ca*.5,.8))):
        r=g.poly(p);
        if r is not None:g.put(r,C(c)*k,n,z,1,line=.8)
def wood():
    g=G(int(W*U),int(H*U));body(g,-6,'5c3a20')
    for x0,y0,x1,y1,s in ((X0-6,Y0+9,X1+6,Y0+9,3),(X0-6,Y1-9,X1+6,Y1-9,5),(X0-2,(WY1+PY0)/2+0,X1+2,(WY1+PY0)/2+0,9)):props.log(g,x0,y0,x1,y1,10 if s!=9 else 8.5,6,s,alb='94602f',cap=False)
    for x,s in ((X0+9,21),(X1-9,27)):props.log(g,x,Y0-7,x,Y1+7,10,9,s,alb='8a5829',cap=False)
    for cx in (X0+9,X1-9):      # 모서리를 동여맨 밧줄
        for cy in (Y0+9,Y1-9,(WY1+PY0)/2):
            for k in (-1,0,1):
                props.rope(g,[(cx-12,cy-9+k*3.6),(cx+12,cy+9+k*3.6)],2.0,24,alb='cdb083');props.rope(g,[(cx-12,cy+9+k*3.6),(cx+12,cy-9+k*3.6)],2.0,27,alb='d8bd92')
    panel(g,2,paper('eed9ab',3),'5a3818');R=np.random.default_rng(4)
    for cx,cy,sx,sy in ((X0+4,Y0+2,1,1),(X1-4,Y0+2,-1,1),(X0+4,Y1-2,1,-1),(X1-4,Y1-2,-1,-1)):
        for k in range(8):a=R.uniform(-.5,1.9);leaf(g,cx+sx*R.uniform(-4,14),cy+sy*R.uniform(-4,14),R.uniform(12,21),R.uniform(3.6,5.6),math.atan2(math.sin(a)*sy,math.cos(a)*sx),32+k,['4e8a2e','6aa83a','3c7426','86bb48'][k%4])
    return hole(lit(g,k=80))
def steel():
    g=G(int(W*U),int(H*U));body(g,-6,'22405f')
    ring(g,X0,Y0,X1,Y1,13,17,4,lambda r,d:C('93a6ba')*(.80+.40*fbm(r.X,r.Y,50,8,5,3))[...,None],6,flat=.35)
    def enamel(r,d):
        u=(r.X+r.Y);w=np.sin(u/6.0)*.5+.5;return mixc('1b4f97','3f8fd8',(w>.52)*1.)*(.86+.25*fbm(r.X,r.Y,12,12,6,2))[...,None]
    ring(g,X0+5.5,Y0+5.5,X1-5.5,Y1-5.5,9,6,11,enamel,1.6,line=.7)
    slab(g,X0+8,WY1+4,X1-8,PY0-5,4,5,lambda r,d:C('8fa3b8')*(.84+.3*fbm(r.X,r.Y,50,6,8,3))[...,None],3,3)
    panel(g,2,paper('dbe8f3',3,.08),'5f7a96')
    for cx,cy,sx,sy,sd in ((X0+13,Y0+13,1,1,1),(X1-13,Y0+13,-1,1,2),(X0+13,Y1-13,1,-1,3),(X1-13,Y1-13,-1,-1,4)):      # 조개
        r=g.box(cx-24,cy-24,cx+24,cy+24);ox,oy=cx-sx*13,cy-sy*13;dx,dy=(r.X-ox)*sx,(r.Y-oy)*sy;a=np.arctan2(dy,dx);q=np.hypot(dx,dy);rr=31+1.9*np.abs(np.cos((a-.785)*9));m=(q<rr)&(a>-.32)&(a<1.89);rib=np.cos((a-.785)*18)
        A=mixc('e8f1fa','8db4da',sm(.2,.9,q/rr))*(.86+.16*rib)[...,None];g.put(r.sub(m),A,(-np.sin(a)*rib*.0*sx+np.sin((a-.785)*18)*np.sin(a)*-.6*sx+dx/rr*.5*sx,np.sin((a-.785)*18)*np.cos(a)*.6*sy+dy/rr*.5*sy,.8),18+(1-q/rr)*5,1,line=1.);rivet(g,ox+sx*4,oy+sy*4,27,'e8f4ff',3.2)
    return hole(lit(g,k=80))
def amethyst():
    g=G(int(W*U),int(H*U));body(g,-6,'1d1430')
    def eb(r,d):t=props.grain(r.X*.5+r.Y,r.X-r.Y*.5,7);return C('372a48')*(.75+.55*fbm(r.X,r.Y,40,6,5,3))[...,None]*(1-.3*sm(.6,.66,t))[...,None]
    ring(g,X0,Y0,X1,Y1,12,17,4,eb,6,flat=.45);ring(g,X0+6.6,Y0+6.6,X1-6.6,Y1-6.6,8,3.8,11,'9a6ad8',1.6,line=.7,emis=lambda r,d:C('6a3ab0')*.35)
    slab(g,X0+8,WY1+4,X1-8,PY0-5,4,5,eb,3,3);slab(g,X0+18,(WY1+PY0)/2-1.6,X1-18,(WY1+PY0)/2+1.6,1,9,'9a6ad8',1,.6,line=.6)
    panel(g,2,paper('e6daf2',3,.10),'5a3f86')
    for cx,cy,sx,sy,sd in ((X0+8,Y0+8,1,1,1),(X1-8,Y0+8,-1,1,2),(X0+8,Y1-8,1,-1,3),(X1-8,Y1-8,-1,-1,4)):
        R=np.random.default_rng(sd)
        for k in range(6):a=math.atan2(sy,sx)+R.uniform(-1.0,1.0);crystal(g,cx+R.uniform(-5,5),cy+R.uniform(-5,5),R.uniform(14,24),R.uniform(3.4,5.6),a,18+k,['b57cf5','9560e0','d2a4ff'][k%3],.18)
    return hole(lit(g,k=84))
def gilt():
    g=G(int(W*U),int(H*U));body(g,-6,'5a1410')
    def gold(r,d):
        A=C('d49a2c')*(.78+.45*fbm(r.X,r.Y,14,14,5,3))[...,None];v=(r.X+r.Y);return A
    def scale(r,d):
        # 테를 따라 도는 비늘 돋을새김
        hor=np.minimum(r.Y-Y0,Y1-r.Y)<np.minimum(r.X-X0,X1-r.X);u=np.where(hor,r.X,r.Y);w=np.where(hor,np.minimum(r.Y-Y0,Y1-r.Y),np.minimum(r.X-X0,X1-r.X));c=(u%8-4)/4;v=(w-5)/9;s=np.hypot(c,v-.1);return np.where((np.abs(s-.80)<.16)[...,None],C('8a5210'),mixc('f0c052','c98a22',sm(0,.8,s)))
    ring(g,X0-2,Y0-2,X1+2,Y1+2,14,20,4,gold,7,flat=.2);ring(g,X0+4.5,Y0+4.5,X1-4.5,Y1-4.5,9,9,12,scale,1.4,line=.6)
    ring(g,WX0-6,WY0-6,WX1+6,WY1+6,8,4.2,9,gold,2.5)
    slab(g,X0+8,WY1+6,X1-8,PY0-5,4,5,lambda r,d:C('8c1c14')*(.85+.3*fbm(r.X,r.Y,40,10,8,3))[...,None],3,3)
    panel(g,2,paper('f8e9bf',3,.10),'a8741c')
    for cx,cy,sx,sy in ((X0+4,Y0+4,1,1),(X1-4,Y0+4,-1,1),(X0+4,Y1-4,1,-1),(X1-4,Y1-4,-1,-1)):      # 파도 머리 장식
        q=lambda u,v:(cx+sx*u,cy+sy*v)
        for a,b,c,rr,z in (((-8,30),(-10,-6),(22,-10),7.5,20),((0,40),(6,8),(44,0),5.0,18),((14,-4),(34,-14),(46,4),4.0,24),((-4,14),(-14,34),(4,46),4.0,24)):
            P=props.bez(q(*a),q(*b),q(*c),14);props_=[(x,y,max(1.2,rr*math.sin(math.pi*(.18+.82*(i/13)))**.8)) for i,(x,y) in enumerate(P)];r,L,Q,tx,ty,ra=props.tube(g,props_,1);g.put(r,C('e2ab38')*(.86+.3*fbm(r.X,r.Y,9,9,6,2))[...,None],props.round_n(Q,tx,ty),z+np.sqrt(np.clip(1-Q*Q,0,1))*4,1,line=1.2)
        x,y=q(9,9);rr=8.5;b=g.box(x-rr-1,y-rr-1,x+rr+1,y+rr+1);d=np.hypot(b.X-x,b.Y-y)/rr;g.put(b.sub(d<1),mixc('ff6a4a','8c140c',sm(.1,1,d)),((b.X-x)/rr,(b.Y-y)/rr,np.sqrt(np.clip(1-d*d,0,1))+.1),32,1,line=1.2,emis=C('ff5a2a')*.10)
    return hole(lit(g,k=90))
def star():
    g=G(int(W*U),int(H*U));body(g,-6,'060a1e')
    def night(r,d):n=fbm(r.X,r.Y,60,60,4,4);return mixc('0a1030','20307a',sm(.35,.75,n))
    ring(g,X0,Y0,X1,Y1,13,17,4,night,6,flat=.45)
    def au(r,d):
        t=((r.X-X0)/(X1-X0)+(r.Y-Y0)/(Y1-Y0)*1.3)*2.2%3;return np.where((t<1)[...,None],mixc('5df2d0','7ab8ff',t%1),np.where((t<2)[...,None],mixc('7ab8ff','ff9ad8',t%1),mixc('ff9ad8','5df2d0',t%1)))
    for o,w in ((1.4,2.4),(13.4,2.2)):ring(g,X0+o,Y0+o,X1-o,Y1-o,12-o*.4,w,11,lambda r,d:au(r,d)*.55,1.,line=.6,emis=lambda r,d:au(r,d)*.45)
    slab(g,X0+8,WY1+4,X1-8,PY0-5,4,5,night,3,3);R=np.random.default_rng(8)
    for k in range(64):      # 테에 박힌 별
        s=R.random();e=R.integers(4);x,y=((X0+R.uniform(5,12) if e<1 else X1-R.uniform(5,12)),Y0+s*(Y1-Y0)) if e<2 else (X0+s*(X1-X0),Y0+R.uniform(5,12) if e<3 else Y1-R.uniform(5,12));q=g.box(x-3,y-3,x+3,y+3);rr=.8 if k%5 else 1.5;g.put(q.sub(np.hypot(q.X-x,q.Y-y)<rr),'ffffff',(0,0,1),14,1,emis=C('c8e4ff')*.8)
    panel(g,2,paper('16245a',3,.5),'5fa8c8')
    for cx,cy,sx,sy in ((X0+12,Y0+12,1,1),(X1-12,Y0+12,-1,1),(X0+12,Y1-12,1,-1),(X1-12,Y1-12,-1,-1)):      # 초승달과 별
        q=g.box(cx-22,cy-22,cx+22,cy+22);d=np.hypot(q.X-cx,q.Y-cy);d2=np.hypot(q.X-cx-sx*6.5,q.Y-cy-sy*6.5);g.put(q.sub((d<17)&(d2>12.5)),mixc('fdf6d8','b8c8e8',sm(6,17,d)),((q.X-cx)/17,(q.Y-cy)/17,.7),20+(17-d)*.2,1,line=1.2,emis=C('fff2c0')*.12)
        x,y=cx+sx*7,cy+sy*7;p=[]
        for k in range(8):a=k*math.pi/4+math.pi/4*0;rr=10.5 if k%2==0 else 3.0;p.append((x+math.cos(a)*rr,y+math.sin(a)*rr))
        r=g.poly(p);g.put(r,'fff6d0',((r.X-x)/14,(r.Y-y)/14,.8),24,1,line=.8,emis=C('ffe9a0')*.35)
    return hole(lit(g,k=90))
if __name__=='__main__':
    L=[f() for f in (wood,steel,amethyst,gilt,star)]
    for k,a in enumerate(L):save(a,'card_%d'%k)
    look(L,cols=3,z=1,f='/tmp/ca/cards.png')
