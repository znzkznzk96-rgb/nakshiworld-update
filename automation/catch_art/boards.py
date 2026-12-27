"""재는 판 다섯. 도트 352x212. 판의 살은 (8,12)~(344,188), 눈금자는 y 146~176. 등급마다 재질이 다르다."""
from kit import *
W,H=352,212;X0,X1,Y0,Y1=12,516,18,282;R0,R1=219,264      # 칸(도트*1.5)
def corners(g,alb,z,seed,s=34,fancy=0):
    for i,(cx,sx) in enumerate(((X0-2,1),(X1+2,-1))):
        for j,(cy,sy) in enumerate(((Y0-2,1),(Y1+2,-1))):
            q=lambda u,v:(cx+sx*u,cy+sy*v)
            p=[q(0,0),q(s,0),q(s-3,7),q(s-12,9)]+([q(s-15,14),q(17,15),q(15,s-20)] if fancy else [q(12,12)])+[q(9,s-14),q(7,s-3),q(0,s)]
            metal(g,p,z,alb,seed+i*2+j)
            rivet(g,*q(6,6),z+2,alb);rivet(g,*q(s-10,4.5),z+2,alb,1.6);rivet(g,*q(4.5,s-10),z+2,alb,1.6)
def under(g,alb,seed):
    """판 밑의 두께와 그림자"""
    slab(g,X0-1,Y0+6,X1+1,Y1+13,8,-14,lambda r,d:C(alb)*(.55+.25*fbm(r.X,r.Y,30,3,seed,3))[...,None],3,2)
def wet(a,seed,tint=(214,238,255),n=70):return beads(a,seed,n,(18,16,334,142),tint)
def rule(g,z,face,seed,rim,rad=3):
    slab(g,X0+16,R0-3,X1-16,R1+3,rad+1,z,rim,2.2,1.6);slab(g,X0+20,R0,X1-20,R1,rad,z+2.4,face,1.4,.5,line=.8)
def pine():
    g=G(int(W*U),int(H*U));under(g,'5a3820',5);n=5;h=(Y1-Y0)/n
    for i in range(n):props.plank(g,(X0,Y0+i*h),(X1-X0,0),(0,h-.8),(0,-.1,1),0+(i%2)*.6,['a87040','94602f','b07a48','9a6636','a26c3c'][i],11+i*7,wear=.45,dark=.26)
    for x in (X0+30,X1-50):props.plank(g,(x,Y0-1),(0,Y1-Y0+2),(20,0),(0,0,1),4,'6f4522',61+x,nails=2,line=1.2)
    rule(g,6,lambda r,d:C('eadfba')*(.90+.16*fbm(r.X,r.Y,16,5,3,3))[...,None],3,'7a5a34');corners(g,'8d8a88',9,21,30);return wet(lit(g),7)
def canvas():
    g=G(int(W*U),int(H*U));under(g,'3a4a66',5);slab(g,X0,Y0,X1,Y1,7,0,lambda r,d:C('8497ac')*(.8+.35*fbm(r.X,r.Y,40,6,9,3))[...,None],7,4)      # 은테
    r,d=slab(g,X0+13,Y0+13,X1-13,R0-10,5,3,'2d62a8',3,-1.5);w=(np.sin(r.X/5.2+np.sin(r.Y/9)*1.2)*.5+.5)*.10+((r.X*1.0%2.6)<1.2)*.05+((r.Y%2.6)<1.2)*.05;A=C('20508f')*(.80+w+.24*fbm(r.X,r.Y,46,30,4,3))[...,None]
    for k in range(5):      # 천에 수놓은 물결
        yy=Y0+40+k*32;q=np.abs(r.Y-yy-np.sin(r.X/17+k*1.7)*5.5)<1.3;A=np.where((q&((r.X+k*9)%9<6.2))[...,None],C('5aa6e0'),A)
    st=np.abs(d-5.2)<.8;A=np.where((st&(((r.X+r.Y)%7)<4.2))[...,None],C('d9ecff'),A);g.put(r,A,(np.sin(r.X/15)*.10,np.sin(r.Y/13)*.14,1),4,1,line=0)
    rule(g,5,lambda r,d:C('dfe9f2')*(.90+.14*fbm(r.X,r.Y,18,5,3,3))[...,None],3,'6f8aa8');corners(g,'a9b8c8',9,31,38,1);return wet(lit(g),17,(196,232,255))
def ebony():
    g=G(int(W*U),int(H*U));under(g,'1c1424',5);n=4;h=(Y1-Y0)/n
    for i in range(n):props.plank(g,(X0,Y0+i*h),(X1-X0,0),(0,h-.8),(0,-.1,1),0,['33283e','2b2136','382c44','2e243a'][i],41+i*7,wear=.35,dark=.45,lite='a07cc8')
    for x0,y0,x1,y1 in ((X0+16,Y0+14,X1-16,Y0+16.4),(X0+16,R0-14,X1-16,R0-11.6),(X0+16,Y0+14,X0+18.4,R0-11.6),(X1-18.4,Y0+14,X1-16,R0-11.6)):slab(g,x0,y0,x1,y1,.8,2,'9a6ad8',.8,.6,line=.6)      # 자수정 상감
    rule(g,5,lambda r,d:C('2a1e3e')*(.9+.5*fbm(r.X,r.Y,24,8,3,3))[...,None],3,'6d4aa4');corners(g,'7d7594',8,51,30)
    for cx,cy,sx,sy,sd in ((X0+4,Y0+6,1,1,1),(X1-4,Y1-8,-1,-1,2),(X1-6,Y0+4,-1,1,3)):      # 모서리에 돋은 수정
        R=np.random.default_rng(sd)
        for k in range(7):
            a=math.atan2(sy,sx)+R.uniform(-.95,.95)+math.pi*0;l=R.uniform(15,40 if k<3 else 24);crystal(g,cx+R.uniform(-3,9)*sx,cy+R.uniform(-3,9)*sy,l,R.uniform(3.4,6.2),a+math.pi*(1 if k%3==0 else 0)*.0,14+k,['c58aff','a66af2','e0b4ff'][k%3])
    return wet(lit(g,k=80),27,(226,204,255))
def lacquer():
    g=G(int(W*U),int(H*U));under(g,'5a1410',5)
    def red(r,d):
        A=C('861a14')*(.88+.22*fbm(r.X,r.Y,90,30,4,3))[...,None];u=(r.X%22-11)/11;row=np.floor(r.Y/11);u=((r.X+row%2*11)%22-11)/11;v=(r.Y%11)/11;s=np.abs(np.hypot(u,v*1.0)-.92)<.075;return np.where((s&(d>9))[...,None],A*1.30+C('401008')*.2,A)      # 비늘 무늬
    slab(g,X0,Y0,X1,Y1,9,0,red,6,4)
    def gold(r,d):return C('d49a2c')*(.82+.4*fbm(r.X,r.Y,12,5,8,3))[...,None]
    for x0,y0,x1,y1 in ((X0+12,Y0+11,X1-12,Y0+14.5),(X0+12,R0-13,X1-12,R0-9.5),(X0+12,Y0+11,X0+15.5,R0-9.5),(X1-15.5,Y0+11,X1-12,R0-9.5)):slab(g,x0,y0,x1,y1,1.2,4,gold,1.2,1.,line=.8)
    q=g.box(X0+20,Y0+18,X1-20,R0-16)      # 금실로 새긴 물결
    for k,(yy,am) in enumerate(((R0-34,9),(R0-46,7),(Y0+34,7))):
        w=yy+np.sin(q.X/24+k*2.1)*am+np.sin(q.X/9.5+k)*1.8;g.put(q.sub((np.abs(q.Y-w)<1.25)&(fbm(q.X,q.Y,34,4,70+k,2)>.40)),'f2c65a',(0,-.4,.8),5,1)
    rule(g,6,lambda r,d:C('ecd08a')*(.88+.18*fbm(r.X,r.Y,16,5,3,3))[...,None],3,'b57a18');corners(g,'cf9a34',9,71,42,1);return wet(lit(g,k=84),37,(255,232,176))
def glass():
    g=G(int(W*U),int(H*U));under(g,'0a1030',5)
    def night(r,d):
        n=fbm(r.X,r.Y,120,46,4,4);b=fbm(r.X+r.Y*.8,r.Y,150,20,9,3);A=mixc('070c26','111d4c',sm(.35,.75,n));A=A+C('1f7684')*(sm(.52,.74,b)*.42)[...,None]+C('6a3a86')*(sm(.55,.80,1-b)*.34)[...,None];return A
    slab(g,X0,Y0,X1,Y1,9,0,night,5,4)
    q=g.box(X0+14,Y0+10,X1-14,R0-14);R=np.random.default_rng(5)
    for k in range(120):
        x,y=R.uniform(X0+18,X1-18),R.uniform(Y0+14,R0-16);s=.75 if k%6 else 1.4;p=q.sub(np.hypot(q.X-x,q.Y-y)<s);g.put(p,'e8f4ff',(0,0,1),4.5,1,emis=C('b8d8ff')*(.5 if k%6 else 1.))
    for x0,y0,x1,y1 in ((X0+3,Y0+3,X1-3,Y0+6.5),(X0+3,Y1-6.5,X1-3,Y1-3),(X0+3,Y0+3,X0+6.5,Y1-3),(X1-6.5,Y0+3,X1-3,Y1-3)):      # 오로라가 도는 테
        r=g.box(x0,y0,x1,y1);t=(r.X+r.Y*1.7)/ (X1-X0)*3%3;c=np.where((t<1)[...,None],mixc('5df2d0','7ab8ff',t%1),np.where((t<2)[...,None],mixc('7ab8ff','ff9ad8',t%1),mixc('ff9ad8','5df2d0',t%1)));g.put(r,c*.55,(0,0,1),5,1,emis=c*.42,line=.6)
    rule(g,6,lambda r,d:C('101c50')*(.9+.5*fbm(r.X,r.Y,30,8,3,3))[...,None],3,'5fa8c8');corners(g,'93a9bd',9,91,34,1);return wet(lit(g,k=96),47,(206,255,246))
if __name__=='__main__':
    L=[f() for f in (pine,canvas,ebony,lacquer,glass)]
    for k,a in enumerate(L):save(a,'board_%d'%k)
    look(L,cols=2,z=1,f='/tmp/ca/boards.png');print([a.shape for a in L])
