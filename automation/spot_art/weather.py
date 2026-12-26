"""날씨와 낚시터 이벤트 그림(v2.36). 칸 크기는 game/addons/reservoir/spot_secrets.gd의 FRAMES, 아이콘은 weather.gd와 맞물린다.
사용: python3 weather.py <저장할 폴더> [이름들]"""
import sys,os,math,numpy as np
from PIL import Image
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','fight_fx'))
from make import C,WATER,GOLD,puffs,px,bubble,ray
FOAM=[C('3c78b4',210),C('8cc4ea',245),C('c4e6fa'),C('ecf9ff'),C('ffffff')]
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.
def bay(h,w):return np.tile(BAY,(h//4+1,w//4+1))[:h,:w]
def blank(h,w):return np.zeros((h,w,4))
def dots(a,rows,ink,x=0,y=0):
    """글자로 적은 도트 그림"""
    for i,r in enumerate(rows):
        for j,c in enumerate(r):
            if c in ink:a[y+i,x+j]=ink[c]
    return a
# ── 바람 부는 물낯의 흰 물결 [16×5, 6장]
def crest(n=6):
    F=[]
    for f in range(n):
        a=blank(5,16);u=(f+.5)/n;L=int(4+10*math.sin(math.pi*u));x0=8-L//2;h=math.sin(math.pi*u)
        for i in range(L):
            v=abs(i-L/2)/(L/2+.1);y=3-round(1.9*h*(1-v**2));px(a,x0+i,y,FOAM[4]);px(a,x0+i,y+1,FOAM[2],.8)
            if v<.55 and h>.6:px(a,x0+i,y+2,FOAM[1],.7)
        if .3<u<.8:px(a,x0-1,1,FOAM[4],.9);px(a,x0-2,2,FOAM[3],.7)
        F.append(a)
    return F
# ── 물낯 단면에 떨어지는 빗방울 [9×8, 5장]. 물선 y=7
def plip(n=5):
    F=[];W=C('f0fbff')
    for f in range(n):
        a=blank(8,9)
        if f==0:
            for y in range(0,7):px(a,4,y,W,.35+.09*y)
        elif f==1:
            for x,y in ((4,5),(4,6),(3,6),(5,6),(2,5),(6,5)):px(a,x,y,W)
        elif f==2:
            for x,y in ((4,3),(4,4),(3,6),(5,6),(1,4),(7,4),(2,6),(6,6)):px(a,x,y,W)
        elif f==3:
            for x,y in ((4,2),(0,4),(8,4),(2,6),(6,6)):px(a,x,y,W,.85)
        else:
            for x,y in ((4,3),(0,6),(8,6),(1,6),(7,6)):px(a,x,y,W,.55)
        F.append(a)
    return F
# ── 바람 소용돌이 줄기 [84×30, 12장]. 왼쪽에서 와서 끝에서 말린다
def gust(n=12):
    P=[]
    for i in range(150):
        t=i/149.
        if t<.62:x=2+58*(t/.62);y=20-5*math.sin(t/.62*3.0)
        else:
            q=(t-.62)/.38;r=8.5*(1-q*.80);an=1.35-q*7.2;x=63+math.cos(an)*r;y=11.5+math.sin(an)*r*.92
        P.append((x,y))
    F=[]
    for f in range(n):
        a=blank(30,84);u=f/(n-1);hi=min(1.,u*1.55);lo=max(0.,(u-.42)/.58)
        for i,(x,y) in enumerate(P):
            t=i/149.
            if lo<=t<=hi:
                k=min((t-lo)/.22,(hi-t)/.06+.35,1.);px(a,x,y,C('ffffff'),max(.12,k)*.95)
                if k>.75 and t<.7:px(a,x,y+1,C('cfe8fa'),k*.55)
        # 곁가지 두 줄
        for dy,s0,s1 in ((-7,.10,.46),(6,.22,.60)):
            for i in range(60):
                t=s0+(s1-s0)*i/59.
                if lo<=t/.72<=hi:px(a,2+58*t/.62,20-5*math.sin(t/.62*3.0)+dy,C('ffffff'),.5*min(1,(hi-t/.72)*8+.2))
        F.append(a)
    return F
# ── 사무실에서 날리는 서류 [15×15, 8장]
def paper(n=8):
    F=[]
    for f in range(n):
        a=blank(15,15);an=f/n*6.2832;ry=abs(math.cos(an))*.95+.10;sl=.45*math.sin(an+.6);y,x=np.mgrid[0:15,0:15]+.5;u=(x-7.5)/4.6;v=(y-7.5-sl*(x-7.5))/(5.6*ry);m=(np.abs(u)<1)&(np.abs(v)<1);front=math.cos(an)>0
        a[m]=C('f6f1df') if front else C('d8d2bd')
        if front and ry>.45:
            for k in (-.55,-.15,.25,.62):
                z=m&(np.abs(v-k)<.085/ry*.9)&(np.abs(u)<.72);a[z]=C('9aa7b4')
        e=m&((np.abs(u)>1-1/4.6)|(np.abs(v)>1-1/(5.6*ry)));a[e]=C('b9b29a') if front else C('a8a18a');F.append(a)
    return F
# ── 신전의 꽃잎 [9×9, 6장 × 금빛·산호빛]
def petal(n=6):
    F=[]
    for c0,c1,c2 in (('fff3b8','ffd257','d9902a'),('ffd9cf','ff9a84','c9584c')):
        for f in range(n):
            a=blank(9,9);an=f/n*3.1416;q=(1.,.8,.45,.3,.5,.85)[f];y,x=np.mgrid[0:9,0:9]+.5;ca,sa=math.cos(an),math.sin(an);u=((x-4.5)*ca+(y-4.5)*sa)/3.7;v=(-(x-4.5)*sa+(y-4.5)*ca)/(2.3*q+.25);w=1-.55*np.clip(u,0,1);m=(np.abs(u)<1)&(np.abs(v)<np.sqrt(np.clip(1-u*u,0,1))*w);a[m]=C(c1);a[m&(v<-.15)]=C(c0);a[m&(v>.45)]=C(c2);F.append(a)
    return F
# ── 활짝 열린 수문에서 터져 나오는 물 [44×58, 8장]. 위 가운데 (22, 2)
def flood(n=8):
    F=[];R=np.random.default_rng(3);S=[(R.uniform(-1,1),R.random(),R.uniform(.7,1.3),R.uniform(1.4,3.4)) for _ in range(120)];B=[(R.uniform(-1,1),R.uniform(3,6.4),R.random()) for _ in range(26)]
    for f in range(n):
        a=blank(58,44)
        for i in range(52):
            u=i/51.;w=6.5+7.5*u**.8
            for x in range(-int(w),int(w)+1):
                k=(math.sin(x*1.7+i*.10-f/n*6.2832)+math.sin(x*.9+3+i*.16-f/n*6.2832*2))*.25+.5;e=abs(x)/w;px(a,22+x,3+i,FOAM[4] if k>.62 and e<.85 else FOAM[3] if k>.40 else FOAM[2] if e<.8 else FOAM[1])
        for x,p,s,L in S:
            t=(p+f/n)%1;y=3+50*t*s
            if y<52:
                for q in range(int(L*2)):px(a,22+x*(6.5+7.5*t**.8),y-q,FOAM[4])
        L=[(22+x*17,53-2.2*math.sin((ph+f/n)*6.2832)-3*(1-abs(x)),r*(.8+.2*math.sin((ph+f/n)*6.2832)),.12) for x,r,ph in B];puffs(a,sorted(L,key=lambda q:q[1]),FOAM,0.);F.append(a)
    return F
# ── 뒤집혀 쏟아지는 폭포 [60×200, 8장]
def column(n=8):
    F=[];R=np.random.default_rng(6);S=[(R.uniform(-1,1),R.random(),R.uniform(4,17),int(R.integers(1,3))) for _ in range(150)]
    for f in range(n):
        a=blank(200,60)
        for i in range(200):
            u=i/199.;w=12.5+3.5*u+1.3*math.sin(i*.09-f/n*6.2832)
            for x in range(-int(w),int(w)+1):
                e=abs(x)/w;k=(math.sin(x*1.15+math.sin(i*.05)*1.2)+math.sin(x*2.3+i*.045-f/n*6.2832*2)*.8)*.28+.5
                if e>.86 and (i*7+x*3+f*5)%5<2:continue
                px(a,30+x,i,FOAM[4] if k>.66 else FOAM[3] if k>.42 else FOAM[2] if k>.24 else FOAM[1])
        for x,p,L,v in S:
            t=(p+f/n*v)%1;y=t*214-7;w=12.5+3.5*t
            for q in range(int(L)):px(a,30+x*(w+1.5),y-q,FOAM[4] if q<L*.7 else FOAM[2])
        F.append(a)
    return F
# ── 폭포 아래에서 솟구치는 물보라 [150×64, 8장]. 바닥 가운데 (75, 58)
def crash(n=8):
    F=[];R=np.random.default_rng(12);B=[(R.uniform(-1,1),R.random(),R.uniform(4,10.5)) for _ in range(54)];D=[(R.uniform(-1.,1.),R.random(),R.uniform(18,46)) for _ in range(60)]
    for f in range(n):
        a=blank(64,150);L=[]
        for x,p,r in B:
            t=(p+f/n)%1;q=abs(x);up=(30*(1-q)**1.2+7)*math.sin(math.pi*min(1,t*1.1));L.append((75+x*(34+34*t),57-up,r*(1-.55*t)*(.6+.5*(1-q)),.10-.2*t))
        puffs(a,sorted(L,key=lambda q:q[1]),FOAM,.45)
        for x,p,h in D:
            t=(p+f/n)%1;X=75+x*(18+56*t);Y=57-h*4*t*(1-t)*.98;bubble(a,X,Y,[.5,1.,1.][int(h)%3],FOAM)
        F.append(a)
    return F
# ── 빛기둥 [64×250]
def ray_sheet():
    h,w=250,64;y,x=np.mgrid[0:h,0:w];c=32+0*y;W=9+16*(y/h);e=np.abs(x-c)/W;k=np.clip(1-e,0,1)**.8*np.clip(y/30,0,1)*(1-.55*y/h);lv=np.floor(k*5+bay(h,w)*.98)/5;a=blank(h,w);a[...,:3]=C('ffe9a0')[:3];a[...,3]=np.clip(lv,0,1)*150;core=(e<.22)&(k>.3);a[core,:3]=C('fff8dc')[:3];return [a]
# ── 일식: 검은 달과 일렁이는 빛테 [280×280, 4장]
def corona(n=4):
    F=[];h=w=280;y,x=np.mgrid[0:h,0:w]+.5;dx,dy=x-140,y-140;D=np.hypot(dx,dy);A=np.arctan2(dy,dx);R0=104.
    for f in range(n):
        a=blank(h,w);t=f/n*6.2832;fl=(np.sin(A*5+t)*.5+np.sin(A*9-t*2+1)*.35+np.sin(A*17+t+2)*.25+np.sin(A*3+2.)*.6)*.5+.5;L=6+27*np.clip(fl,0,1.3)**1.7;k=np.clip(1-(D-R0)/L,0,1);q=np.floor(k*6+bay(h,w)*.98)/6;m=(D>R0)&(q>0);a[m,:3]=np.where(q[m][:,None]>.72,C('ffffff')[:3],np.where(q[m][:,None]>.36,C('ffe7a6')[:3],C('ff9c5a')[:3]));a[m,3]=np.clip(q[m]*1.15,0,1)*245
        dia=np.hypot(dx-R0*math.cos(-.75),dy-R0*math.sin(-.75));a[dia<9]=C('fff3c8');a[dia<6]=C('ffffff')
        for an in (-.75,-.75+1.5708):
            for s in (-1,1):ray(a,140+R0*math.cos(-.75),140+R0*math.sin(-.75),an+(3.1416 if s<0 else 0),2,34,2.4,[C('ffb35a'),C('ffd98a'),C('ffeebc'),C('fff8e0'),C('ffffff')])
        F.append(a)
    return F
# ── 고양이가 쓰는 연잎 우산 [30×22]
def umbrella():
    a=blank(22,30);y,x=np.mgrid[0:22,0:30]+.5;u=(x-14)/13.;v=(y-9)/8.;m=(u*u+v*v<1)&(y<9.6+1.1*np.sin(x*1.1));a[m]=C('5fae3e');a[m&(v<-.35-.25*u)]=C('9ad95a')
    for k in (-.7,-.35,0,.35,.7):
        z=m&(np.abs(u-k*(1+v)*1.0)<.045);a[z]=C('3f8a2c')
    p=np.pad(m,1);e=m&~(p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:]);a[e]=C('21521c')
    for i in range(10,22):px(a,14.5+(i>18),i,C('3f7a2a'));px(a,15.5+(i>18),i,C('21521c'))
    return [a]
# ── 천장에서 새는 물줄기 [10×286, 6장]. 아래로 갈수록 갈라지고 물방울이 섞인다
def stream(n=6):
    F=[];h=286;r=np.random.default_rng(12);S=[(r.uniform(1.5,7.5),r.uniform(0,48),r.uniform(20,40)) for _ in range(26)]
    for f in range(n):
        a=blank(h,10)
        for y in range(h):
            wide=2.4+1.6*y/h;c=4.5+.7*math.sin(y*.05+f/n*6.2832)*y/h
            for x in range(10):
                d=abs(x+.5-c-.5)
                if d<wide:
                    k=(math.sin(x*2.1+y*.11-f/n*6.2832*2+math.sin(y*.07+x))*.5+.5);a[y,x]=FOAM[4] if k>.62 else (FOAM[3] if k>.34 else FOAM[2]);a[y,x,3]=235 if d<wide-.9 else 150
        for x,p,L in S:
            y0=int((p*6+f*48)%h)
            for q in range(int(L)):
                if y0+q<h:a[y0+q,int(x)]=FOAM[4] if q>L*.5 else FOAM[3]
        for y in range(h-60,h):
            for x in range(10):
                if a[y,x,3]>0 and BAY[y%4,x%4]<(y-(h-60))/60*.45:a[y,x,3]=0
        F.append(a)
    return F
# ── 비처럼 떨어지는 별똥 [5×40, 6장 = 굵은 것 셋(하늘·금·보라), 가는 것 셋]. 머리가 아래
def streak():
    F=[]
    for big in (1,0):
        for ink in ('bfe6ff','ffe6b0','d8c8ff'):
            a=blank(40,5);c=C(ink)
            for y in range(40):
                k=(y/39.)**1.5
                for x in range(5):
                    d=abs(x-2)
                    if d==0 or (big and d==1 and y>16):
                        v=k*(1. if d==0 else .55);v=v if v>BAY[y%4,x%4]*.22 else 0;a[y,x]=c if d or y<30 else C('ffffff');a[y,x,3]=255*min(1.,v*1.1)
            if big:a[36:39,0:5]=np.where(a[36:39,0:5]*0==0,c,0);a[36,0,3]=a[36,4,3]=a[38,0,3]=a[38,4,3]=0;a[37,2]=C('ffffff')
            F.append(a)
    return F
# ── 아이콘 [15×15]: 비, 강풍, 폭풍우, 그리고 낚시터 이벤트 여섯
INK={'w':C('ffffff'),'c':C('d8e6f4'),'g':C('8fa6c4'),'b':C('4fb4ff'),'B':C('2a78d8'),'y':C('ffd84a'),'Y':C('f29a2e'),'k':C('1a2438'),'r':C('ff5a48'),'p':C('c77dff'),'P':C('7a3fd0'),'t':C('5ee0c8'),'o':C('ffb35a')}
ICONS=[
["","....wwww.......","..wwwwwwww.....",".wwwwwwwwwwww..","wwwwwwwwwwwwww.","cwwwwwwwwwwwwwc","ccccccccccccccc",".gggggggggggg..","","..b...b...b....",".bb..bb..bb..b.",".b...b...b..bb.","...b...b....b..","..bb..bb...b...","..b...b...bb..."],
["",".......www.....","......w...w....",".........ww....",".wwwwwwwww.....","","cccccccccccc...",".............cc","....wwwww....cc",".........w.ccc.",".........w.....",".gggg.www......","","..ggggggg......",""],
["....gggg.......","..gggggggg.....",".gggggggggggg..","gggggggggggggg.","kggggggggggggkk",".kkkkkkkkkkkk..","......yy.......",".b...yy....b...","bb..yyyyy.bb...","b.....yy..b....","..b..yy.....b..",".bb.yy.....bb..",".b..y......b...","",""],
["ggg.ggg.ggg.ggg","ggggggggggggggg","kkkkkkkkkkkkkkk","kwwk.kwwk.kwwk.","kwwk.kwwk.kwwk.",".ww...ww...ww..",".wwb..wwb..wwb.",".wwb..wwb..wwb.","wwwb.wwwb.wwwbb","wwwwbwwwwbwwwwb","bwwbbbwwbbbwwbb","BbbBBBbbBBBbbBB",".BBBBBBBBBBBBB.","",""],
[".....gggg......","...gggggggg....","..gkkggggkkg...","....wwwwww.....","....wbwwbw.....","....wbwwbw.....","....wwbwbw.....","....wbwwbw.....",".yy.wbwwbw.yy..",".yyywwbwwwyyy..","..yywwwwwwyy...",".wwwwwwwwwwww..","wwbwwwwwwwwbww.",".bbbbbbbbbbbb..",""],
[".......y.......",".y.....y.....y.","..y...yyy...y..","....yyyyyyy....","...yyywwwyyy...","...yywwwwwyy...",".yyyywwwwwyyyy.","...yywwwwwyy...","...yyywwwyyy...","....yyyyyyy....","..y..ooooo..y..",".y..ooooooo..y.","...ooooooooo...","...YYYYYYYYY...",""],
["............pp.","..........ppPp.","........ppPkP..","......ppPktPp..",".....pPkkwkPp..","....pPktkkPp...","...pPkkkkPp....","..pPkwkkPp..b..","..pPkkkPp..bbb.",".pPkkPPp..bkbbb","pPPPPpp....bbb.","ppppp.......b..","","",""],
["....kkkkkk.....","...kyyyyyyk....","..kyyykkyyyk...","..kyykkyyyyk...","..kyykkkkyyk...","..kyyyykkyyk...","..kyyyykyyyk...","...kyykyyyk....","....kyyyyk.....","....kggggk.....","....kccccr.....","....kggggkr....",".....kkkk.rr...","..........r.r..",""],
["....o.....o....","..o..wwwww..o..","....wkkkkkw....","...wkkkkkkkw...","o.wkkkkkkkkkw.o",".wkkkkkkkkkkkw.",".wkkkkkkkkkkkw.",".wkkkkkkkkkkkw.",".wkkkkkkkkkkkw.","o.wkkkkkkkkkw.o","...wkkkkkkkw...","....wkkkkkww...","..o..wwwwwyyw..","....o.....ow...",""]]
# ── 하늘을 덮는 비구름 띠 둘 [440×~96, 좌우로 이어진다]. 다른 구름과 같은 붓으로 그리고 색은 게임에서 입힌다
def bank(k):
    from common import G,cumulus,tone,Env
    W=660;g=G(W+300,210);r=np.random.default_rng(40+k);dark=Env((.20,-.86,.46),(.78,.78,.78),(.26,.26,.26),(.13,.13,.13),'000000',steps=(.04,.20,.40,.66))
    rows=[(96,74,9,250,0),(132,62,10,210,8),(158,40,11,170,16)] if k==0 else [(70,52,8,240,0),(98,36,11,170,8)]
    for y,h,n,w,z in rows:
        for i in range(n):
            x=(i+r.uniform(-.25,.25))*W/n;yy=y+r.uniform(-9,9);hh=h*r.uniform(.8,1.15);ww=w*r.uniform(.8,1.1);sd=int(r.integers(1000))
            for q in (-W,0,W):
                if -ww*.5<x+q+75<W+300+ww*.5:cumulus(g,x+q+75,yy,ww,hh,sd,z,30,warp=(8.,8.))
    im=np.asarray(tone(g,dark,6),float);im=im[:,50:50+440];im[...,:3]=70+im[...,:3]*.72;rows=np.nonzero(im[...,3].any(1))[0];return [im[rows[0]:rows[-1]+1]]
# ── 행성을 가리는 달 [208×208]
def moon():
    n=208;y,x=np.mgrid[0:n,0:n]+.5;D=np.hypot(x-104,y-104);a=blank(n,n);rng=np.random.default_rng(5);b=bay(n,n);v=.20+.10*np.sin(x*.031+y*.05)+.06*np.sin(x*.09-y*.07)
    for i in range(34):
        q,r=rng.uniform(0,6.28),94*math.sqrt(rng.uniform(0,1));R=rng.choice([4,5,7,9,13]);cx,cy=104+r*math.cos(q),104+r*math.sin(q);e=np.hypot(x-cx,(y-cy)*1.08)/R;v=np.where(e<.82,v-.10,np.where((e<1.08)&(y<cy),v-.05,np.where((e<1.12)&(y>=cy),v+.20,v)))
    v=v+.55*np.clip((D-88)/16,0,1)**2*np.clip((x-104)*.6-(y-104)*.8,0,99)/99;q=np.clip(np.floor(v*5+b*.95),0,4).astype(int);P=np.array([C('06051a')[:3],C('0d0a26')[:3],C('171336')[:3],C('2a2152')[:3],C('5a4a8c')[:3]]);m=D<104;a[m,:3]=P[q][m];a[m,3]=255;return [a]
# ── 행성 앞에 서 있는 안테나 [50×44, 새벽·낮·저녁·밤]. 달이 지나갈 때 다시 앞에 세운다
def dish():
    B=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','game','art','bg','spots');P=[np.asarray(Image.open('%s/5_land_%d.png'%(B,i)).convert('RGBA').crop((300,358,350,402)),float) for i in range(4)];day=P[1];m=(day[...,:3].max(-1)>105)&(day[...,3]>0);Y,X=np.mgrid[0:44,0:50];m&=(X*.62+Y>13)|(X>9);F=[]
    for p in P:q=p.copy();q[~m]=0;F.append(q)
    return F
ICONS.append([".......y.......","..y....y....y..","...y.......y...",".....yyyyy.....","....yyyyyyy....","...yyywwyyyy...","...yywwyyyyy...","yy.yyyyyyyyY.yy","...yyyyyyyYY...","...yyyyyyYYY...","....yyyYYYY....",".....YYYYY.....","...y.......y...","..y....y....y..",".......y......."])      # 맑음
ICONS+=[["","......wwww.....","....wwyyyw.....","...wyyyw.......","..wyyyw.....w..","..wyyyw....www.",".wyyyyw.....w..",".wyyyyw........",".wyyyyyw.......","..wyyyyyww.....","..wyyyyyyyyyw..","...wyyyyyyyw...","....wwyyyww....","......www......",""],      # 맑은 밤
["","......ww.......","..b...ww....o..","......ww.......","....wwwwww.....","wwwwwwwwwwwwwww",".wwwwwwwwwwwww.","....wwwwww.....","......ww....p..","......ww...ppp.","..t...ww....p..","......ww.......","...............","..........b....",""],      # 고요한 우주
["","....g...g......",".....g...g.....","....g...g......","...............","..wwwwwwwww....","..wrrrrrrrwww..","..wcccccccw..w.","..wcccccccw..w.","..wcccccccw..w.","..wcccccccwww..","..wcccccccw....","...wwwwwww.....",".ggggggggggg...",""]]      # 고요한 사무실
# ── 겨루기에 끼어드는 고양이 앞발. 튜토리얼의 앞발 그림을 매끈하게 키우고(새로 그리지 않는다), 팔은 팔목의 단면 하나를 그대로 길게 뽑는다
def scale2x(a):
    p=np.pad(a,((1,1),(1,1),(0,0)));c=p[1:-1,1:-1];u,d,l,r=p[:-2,1:-1],p[2:,1:-1],p[1:-1,:-2],p[1:-1,2:];eq=lambda a,b:(a==b).all(-1)[...,None];z=np.zeros((a.shape[0]*2,a.shape[1]*2,4),np.uint8)
    z[::2,::2]=np.where(eq(l,u)&~eq(l,d)&~eq(u,r),u,c);z[::2,1::2]=np.where(eq(u,r)&~eq(u,l)&~eq(r,d),r,c);z[1::2,::2]=np.where(eq(d,l)&~eq(d,r)&~eq(l,u),l,c);z[1::2,1::2]=np.where(eq(r,d)&~eq(r,u)&~eq(d,l),d,c);return z
def paw():
    B=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','game','art','tutorial','paw.png');s=np.array(Image.open(B).convert('RGBA'));s[21,9]=s[22,9];s[21,10]=s[21,11];s=scale2x(scale2x(s));h,w=s.shape[:2]
    d=np.array([.643,-.766]);n=np.array([.766,.643]);cut=np.array([60.,50.])      # 팔이 뻗는 쪽, 팔을 가로지르는 쪽, 단면을 뜨는 자리(그림 칸)
    H,W=360,328;off=H-h;y,x=np.mgrid[0:H,0:W]+.5;q=np.stack([x-cut[0],y-off-cut[1]],-1);along=q@d;over=q@n;o=np.zeros((H,W,4),np.uint8);o[off:,:w]=s
    X=np.clip((cut[0]+over*n[0]).astype(int),0,w-1);Y=np.clip((cut[1]+over*n[1]).astype(int),0,h-1);arm=(along>0)&(over>-24)&(over<30);o[along>0]=0;o[arm]=s[Y,X][arm]
    r=np.random.default_rng(2);tuft=np.array([184,190,206,255],np.uint8);base=np.array([222,226,235,255],np.uint8)      # 털 몇 가닥
    for k in range(16):
        t=18+k*19+r.uniform(-4,4);v=r.uniform(-9,16)
        for i in range(26):
            for j in range(8 if 3<i<20 else 4):
                p=cut+d*(t-i*.5)+n*(v+j*.5-i*.16);a,b=int(p[1]+off),int(p[0])
                if 0<=a<H and 0<=b<W and (o[a,b]==base).all():o[a,b]=tuft
    return [o.astype(float)]
def icons():
    a=blank(15,15*len(ICONS))
    for i,r in enumerate(ICONS):dots(a,r,INK,i*15)
    return [a]
def save(F,name,out):
    a=np.concatenate(F,1);Image.fromarray((np.clip(a,0,255)+.5).astype(np.uint8)).save('%s/%s.png'%(out,name));print(name,len(F),F[0].shape[1],F[0].shape[0])
ALL={'fx_crest':crest,'fx_plip':plip,'fx_gust':gust,'fx_paper':paper,'fx_petal':petal,'fx_flood':flood,'fx_column':column,'fx_crash':crash,'fx_ray':ray_sheet,'fx_corona':corona,'fx_moon':moon,'fx_dish':dish,'fx_bank_0':lambda:bank(0),'fx_bank_1':lambda:bank(1),'fx_umbrella':umbrella,'fx_stream':stream,'fx_streak':streak,'paw_big':paw,'weather_icons':icons}
if __name__=='__main__':
    for k,f in ALL.items():
        if len(sys.argv)<3 or k in sys.argv[2:]:save(f(),k,sys.argv[1])
