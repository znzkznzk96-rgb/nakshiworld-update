"""줄자(2.44): 낚시 릴을 닮은 몸통, 돌아가는 얼레와 손잡이, 코에 거는 걸쇠, 눈금이 찍히는 날, 날에 찍는 숫자.
등급마다 재질이 다르다. 몸통 도트 67x64, 얼레 40x40 열두 자세(시계 방향으로 30도씩), 걸쇠 16x26, 날 336x20(그림자까지), 숫자 5x7.
날은 몸통 그림의 y 41~55, 걸쇠 그림의 y 5~19를 지난다."""
from kit import *
CX,CY,R=54.,48.,40.5      # 몸통 가운데와 반지름(칸)
RIM=['c08a34','a9bccd','9a86c4','e2a92e','c9dcea'];STEEL=['8b8e92','a7b6c4','7f7596','c9963a','9fb6cc'];TAPE=['e8ac24','dfeaf4','bd92ec','ffc83a','24388a'];LOCK=['c8322a','2f86e0','d248c8','2fae7c','4fe8dc']
def disc(g,cx,cy,rad,edge,z,h,alb,line=1.,cup=0.,emis=None):
    """가장자리가 깎인 둥근 판. cup=가운데로 갈수록 오목하게"""
    r=g.box(cx-rad-1,cy-rad-1,cx+rad+1,cy+rad+1);x,y=r.X-cx,r.Y-cy;d=np.hypot(x,y)+1e-5;t=np.clip((rad-d)/edge,0,1);k=(1-t)*1.15-cup*d/rad*t;A=alb(r,d,np.arctan2(y,x)) if callable(alb) else alb
    g.put(r.sub(d<rad),A,(x/d*k,y/d*k,np.full(d.shape,.95)),z+t*h,1,line=line,emis=emis(r,d,np.arctan2(y,x)) if emis else None)
def torus(g,cx,cy,rad,w,z,h,alb,line=1.):
    r=g.box(cx-rad-w-1,cy-rad-w-1,cx+rad+w+1,cy+rad+w+1);x,y=r.X-cx,r.Y-cy;d=np.hypot(x,y)+1e-5;q=(d-rad)/w;c=np.sqrt(np.clip(1-q*q,0,1));A=alb(r,d,np.arctan2(y,x)) if callable(alb) else alb
    g.put(r.sub(np.abs(q)<1),A,(x/d*q,y/d*q,c+.12),z+c*h,1,line=line)
def ball(g,x,y,rad,z,alb,line=1.,glow=0.):
    q=g.box(x-rad-1,y-rad-1,x+rad+1,y+rad+1);u,v=(q.X-x)/rad,(q.Y-y)/rad;d=u*u+v*v;g.put(q.sub(d<1),C(alb)*(.9+.2*(v<0))[...,None],(u,v,np.sqrt(np.clip(1-d,0,1))+.08),z+np.sqrt(np.clip(1-d,0,1))*rad,1,line=line,emis=C(alb)*glow if glow else None)
def screw(g,x,y,z,alb,a=.6,r=2.5):
    rivet(g,x,y,z,alb,r);q=g.box(x-r,y-r,x+r,y+r);u=(q.X-x)*math.cos(a)+(q.Y-y)*math.sin(a);v=-(q.X-x)*math.sin(a)+(q.Y-y)*math.cos(a);g.put(q.sub((np.abs(v)<.62)&(np.abs(u)<r*.72)),C(alb)*.25,(0,0,1),z+2.2,.6)
def face(k):
    """몸통 앞면의 재질: 도는 나뭇결 / 새긴 물결 / 자수정 조각면 / 금줄 두른 비늘 / 별이 뜬 밤"""
    def f(r,d,a):
        if k==0:
            t=props.grain(r.X*1.2,r.Y*1.2,5);A=C('8a4e24')*(1.10-.42*sm(.52,.68,t))[...,None]*(.90+.22*fbm(r.X,r.Y,9,9,3,2))[...,None];return A*np.where(np.abs((d%6.2)-3.1)<.55,.72,1.)[...,None]
        if k==1:
            A=C('1d57a6')*(.84+.34*fbm(r.X,r.Y,26,20,4,3))[...,None];w=np.abs(d-27.5-np.sin(a*11)*2.2)<.95;w2=np.abs(d-27.5-np.sin(a*11+1.3)*2.2+4.4)<.6;return np.where(w[...,None],C('bfe4ff'),np.where(w2[...,None],C('5a9fe0'),A))
        if k==2:
            _,_,c,_,_,ex,ey=wor(r.X,r.Y,7.5,7.5,8,.9);return mixc('2a1546','7a46c4',.10+.70*np.clip(.5+ex*.5-ey*.4,0,1))*(.9+.2*fbm(r.X,r.Y,14,14,3,2))[...,None]
        if k==3:
            A=C('9c1e16')*(.86+.28*fbm(r.X,r.Y,40,20,4,3))[...,None];row=np.floor(r.Y/6.4);u=((r.X+row%2*5.4)%10.8-5.4)/5.4;v=(r.Y%6.4)/6.4;s=np.abs(np.hypot(u,v)-.90)<.13;return np.where(s[...,None],C('e8a83a')*.86,A)
        A=mixc('0a1236','1c3a86',sm(.35,.75,fbm(r.X,r.Y,30,22,4,3)))+C('2aa0a8')*(sm(.52,.74,fbm(r.X+r.Y,r.Y,34,9,9,3))*.45)[...,None]+C('9a4ab0')*(sm(.55,.80,fbm(r.X-r.Y,r.X,34,9,19,3))*.40)[...,None];return A
    return f
def polish(alb,n=24):
    """닦은 쇠테: 잔 얼룩과 가는 눈금"""
    return lambda r,d,a:C(alb)*(.90+.20*fbm(r.X,r.Y,9,6,8,3))[...,None]*np.where((((a/math.tau*n)%1)<.12)&(d>R-4.2),.62,1.)[...,None]
def fish(g,x,y,l,z,c):
    """쇠판에 붙인 작은 물고기 표시"""
    t=np.linspace(0,math.tau,20);r=g.poly([(x-l*.12+math.cos(a)*l*.40,y+math.sin(a)*l*.27) for a in t]);g.put(r,C(c),((r.X-x)/l*1.6,(r.Y-y)/l*2.4,.8),z,1,line=1.);r=g.poly([(x+l*.20,y),(x+l*.52,y-l*.26),(x+l*.44,y),(x+l*.52,y+l*.26)]);g.put(r,C(c)*.9,(0,-.2,1),z,1,line=1.);q=g.box(x-l*.4,y-l*.2,x,y+l*.2);g.put(q.sub(np.hypot(q.X-x+l*.32,q.Y-y+l*.05)<.8),'201410',(0,0,1),z+1,1)
def body(k,down_):
    g=G(100,96);m=STEEL[k];rim=RIM[k]
    disc(g,CX+1.6,CY+3.2,R,3,-16,2,C(rim)*.30)      # 몸통의 두께
    slab(g,CX-37,83.5,CX+38,92.5,3,-6,lambda r,d:C(m)*(.80+.34*fbm(r.X,r.Y,14,4,5,3))[...,None],2.6,2.2,line=1.3);screw(g,CX+30,88,0,rim,.4,2.2)      # 받침
    # 잠금 단추: 눌리면 두 칸 내려간다
    y=3.6 if down_ else .4;slab(g,CX-14,y,CX+8,y+12,3,-4,lambda r,d:C(LOCK[k])*(.92+.2*(r.Y<y+4))[...,None],2.6,2.6,line=1.3)
    for i in range(3):slab(g,CX-9.4+i*5.4,y+2.4,CX-7.6+i*5.4,y+7,.6,0,C(LOCK[k])*.5,.6,-.6,line=0)
    disc(g,CX,CY,R,3.,0,3,polish(rim),line=1.4);torus(g,CX,CY,R-4.6,2.5,3,2.6,polish(rim),line=1.2)
    disc(g,CX,CY,33.6,1.6,3.6,.8,face(k),line=1.,cup=.20,emis=None if k<4 else (lambda r,d,a:C('2a7ad0')*(sm(.50,.75,fbm(r.X+r.Y,r.Y,34,9,9,3))*.30)[...,None]))
    if k==4:
        q=g.box(CX-34,CY-34,CX+34,CY+34);rr=np.random.default_rng(11)
        for i in range(24):a,d=rr.uniform(0,math.tau),rr.uniform(26.5,32);s=.8 if i%4 else 1.35;x,y=CX+math.cos(a)*d,CY+math.sin(a)*d;g.put(q.sub(np.hypot(q.X-x,q.Y-y)<s),'f2fbff',(0,0,1),5,1,emis=C('c8e8ff')*(.6 if i%4 else 1.))
    torus(g,CX,CY,24.6,2.1,4.4,2.2,C(rim)*1.08,line=1.1);disc(g,CX,CY,22.8,1.,2.,-1.2,C('120d10') if k!=4 else C('050818'),line=.6)
    for i in range(4):a=math.pi/4+i*math.pi/2+.12;screw(g,CX+math.cos(a)*29.2,CY+math.sin(a)*29.2,6,rim,.5+i,2.3)
    if k==2:      # 테를 뚫고 돋은 수정
        for i,(a,l,w) in enumerate(((-1.12,13,3.4),(-.86,20,4.6),(-.52,25,5.4),(-.20,18,4.4),(.06,11,3.2))):crystal(g,CX+math.cos(a)*(R-13),CY+math.sin(a)*(R-13),l*.92,w,a,16+i,['c07cff','a45cf4','d49cff'][i%3],.3)
    # 날이 나오는 입
    slab(g,3,57,31,89.5,3.4,10,lambda r,d:C(m)*(.84+.30*fbm(r.X,r.Y,4,16,5,3))[...,None],2.8,3,line=1.4);slab(g,2.4,60.4,7.8,85.6,1.6,15,C(m)*1.25,1.8,2,line=1.);slab(g,9.6,61.8,12.,84.2,.8,13.4,C(m)*.32,.8,-.8,line=0)
    for y in (62.6,83.6):screw(g,21,y,14,m,.9 if y<70 else -.4,2.2)
    fish(g,20.6,73,13,14,rim if k not in (3,) else 'fff0a8');return lit(g,k=64)
def reel(k,i):
    """도는 얼레: 구멍 다섯으로 감긴 날이 보이고, 손잡이 끝에 알이 달렸다"""
    g=G(60,60);c=30.;a0=i*math.tau/12;m=STEEL[k] if k in (0,3) else RIM[k]
    disc(g,c,c,22.4,1.,-6,1,lambda r,d,a:C(TAPE[k])*np.where((d%3.0)<1.0,.62,1.)[...,None]*(.80+.26*np.cos(a+.9))[...,None],line=.6,emis=None if k<4 else (lambda r,d,a:C('3a6ae0')*.25*np.ones(d.shape+(1,))))
    r=g.box(c-22,c-22,c+22,c+22);x,y=r.X-c,r.Y-c;d=np.hypot(x,y)+1e-5;h=np.ones(d.shape,bool);e=np.full(d.shape,9.)
    for j in range(5):
        a=a0+.62+j*math.tau/5;q=np.hypot(x-math.cos(a)*13.4,y-math.sin(a)*13.4)-5.2;h&=q>0;e=np.minimum(e,q)
    t=np.clip(np.minimum(e,21.2-d)/1.5,0,1);gy,gx=np.gradient(np.minimum(e,21.2-d));n=(1-t)*1.0;g.put(r.sub(h&(d<21.2)),C(m)*(.92+.2*fbm(r.X,r.Y,6,6,4,2))[...,None],(-gx*S*n,-gy*S*n,np.full(d.shape,.95)),0+t*1.2,1,line=1.)
    ex,ey=c+math.cos(a0)*18.6,c+math.sin(a0)*18.6;bx,by=c-math.cos(a0)*10.5,c-math.sin(a0)*10.5
    rr,L,Q,tx,ty,ra=props.tube(g,[(bx,by,3.6),(c,c,3.3),(ex,ey,2.7)],2);g.put(rr,np.clip(C(['f2c860','ffffff','e0ccff','fff2b8','8ff0ea'][k])*1.05,0,1),props.round_n(Q,tx,ty),7+(1-Q*Q)*2,1,line=1.8)
    disc(g,c,c,5.6,2.,10,2.,C(m)*1.0,line=1.4);ball(g,c,c,3.5,12,['b8322a','2f86e0','c45cf0','d8241c','7af0ea'][k],1.,[0,.1,.25,.12,.5][k])
    ball(g,ex,ey,5.6,12,['8a3a1c','1f6fd0','9a48f0','c81e18','fff0c0'][k],1.6,[0,0,.12,.04,.18][k]);return lit(g,k=48)
def clasp(k):
    """날 끝의 걸쇠: 판을 못 둘로 박고, 끝을 아래로 꺾었다"""
    g=G(24,39);m=STEEL[k];slab(g,4,5,21.5,31,2.2,2,lambda r,d:C(m)*(.86+.26*fbm(r.X,r.Y,3,12,5,3))[...,None],2.2,2,line=1.4);slab(g,1.2,2,6.6,37,1.8,5,C(m)*1.15,2,2.4,line=1.4)
    for y in (12,24.5):screw(g,14.5,y,6,RIM[k],.7 if y<20 else -.5,2.5)
    return lit(g,k=24)
BLADE=[('6a3c0a','ffe27c','f2b92e','fff4bc','d8961c','8a5410'),('3c5878','ffffff','e2edf6','ffffff','b4c8da','6a86a2'),('341758','ecd8ff','c49cf0','fbf2ff','9a70d2','5a3492'),('7a3c04','fff0a0','ffcc42','ffffe4','e49a1e','9a5a0a'),('040a24','5a7ade','22367e','8fd8ff','16245c','0a1440')]      # 테, 윗빛, 바탕, 윤, 그늘, 아랫테
def blade():
    """오목하게 휜 쇠 날. 눈금과 숫자는 물고기에 맞춰 게임이 찍는다"""
    a=np.zeros((20*5,336,4),np.uint8)
    for k,(o,l,b,s,d,u) in enumerate(BLADE):
        y=k*20;rows=[o,l,b,b,s,l,b,b,b,b,b,d,d,u,o]
        for j,c in enumerate(rows):a[y+j]=rgba(c)
        for j,v in enumerate((120,80,40)):a[y+15+j]=(0,0,0,v)
    return a
DIGIT=['.###.#...##...##...##...##...#.###.','..#...##....#....#....#....#...###.','.###.#...#....#...#...#...#...#####','.###.#...#....#..##.....##...#.###.','...#...##..#.#.#..#.#####...#....#.','######....####.....#....##...#.###.','.###.#....#....####.#...##...#.###.','#####....#...#...#...#....#....#...','.###.#...##...#.###.#...##...#.###.','.###.#...##...#.####....#....#.###.']
def digits():
    a=np.zeros((7,60,4),np.uint8);a[...,:3]=255
    for n,t in enumerate(DIGIT):a[:,n*6:n*6+5,3]=(np.array([c=='#' for c in t]).reshape(7,5)*255)
    return a
if __name__=='__main__':
    import json
    B=[body(k,d) for d in (0,1) for k in range(5)];W=[reel(k,i) for k in range(5) for i in range(12)];L=[clasp(k) for k in range(5)]
    save(sheet(B),'tape');save(np.concatenate([sheet(W[k*12:k*12+12]) for k in range(5)],0),'reel');save(sheet(L),'clasp');save(blade(),'blade');save(digits(),'digit')
    f=OUT/'cells.json';M=json.loads(f.read_text());h,w=B[0].shape[:2];M['tape']=[[i*w,0,w,h] for i in range(10)];h,w=W[0].shape[:2];M['reel']=[[i%12*w,i//12*h,w,h] for i in range(60)];h,w=L[0].shape[:2];M['clasp']=[[i*w,0,w,h] for i in range(5)];M['blade']=[[0,k*20,336,20] for k in range(5)];f.write_text(json.dumps(M,separators=(',',':')))
    print(B[0].shape,W[0].shape,L[0].shape)
