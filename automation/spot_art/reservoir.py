# 1번 저수지: 댐 아래 고즈넉한 물가. 왼쪽 큰 느티나무 아래 낚시 데크, 건너편에 마을과 정자, 오른쪽에 콘크리트 댐
import sys
from flat import *
W,H,HZ,WL,DECK=270,660,241,336,285
SKY=[[(0,'1b2a5c'),(.3,'3d4790'),(.55,'8a69ab'),(.76,'e58ea2'),(.9,'ffbf98'),(1,'ffdcae')],[(0,'1c74ec'),(.4,'3a97fb'),(.72,'74bffd'),(1,'c3eaff')],
     [(0,'2b2266'),(.3,'5d2c80'),(.55,'b2437c'),(.76,'ee7452'),(.9,'ffae5a'),(1,'ffd888')],[(0,'060e30'),(.35,'0c1c52'),(.7,'1a367e'),(1,'3560b0')]]
SEA=[[(0,'f3b4a8'),(.18,'c48fb4'),(.5,'6f77b8'),(1,'3a5aa4')],[(0,'6fbcff'),(.12,'2f97fb'),(.5,'1585f5'),(1,'0a74e8')],[(0,'ffb469'),(.16,'e07a62'),(.45,'9a4c83'),(1,'4a3580')],[(0,'3a62ae'),(.2,'1f4488'),(.6,'14316e'),(1,'0f285e')]]
DEEP=[[(0,'5d8cc4'),(.1,'3f6fb0'),(.35,'2c5096'),(.7,'1d3470'),(1,'142650')],[(0,'12b4dc'),(.1,'069fda'),(.35,'0277cf'),(.7,'0552ae'),(1,'053a86')],[(0,'9a6aa4'),(.1,'6f4c96'),(.35,'463a86'),(.7,'2b2864'),(1,'1b1b48')],[(0,'235a9c'),(.1,'1a4a8a'),(.35,'11366e'),(.7,'0b2450'),(1,'07183a')]]
FAR=[('5a5fa8','ffc0b0',.96,.75),('ffffff','fffdf0',1.04,1.06),('5a3f90','ffa45e',1.02,.95),('2f4c84','7ba2e0',.72,.75)]
NEAR=[('6a6cb0','ffd2bc',.92,.85),('ffffff','fffaf0',1.04,1.04),('6a4a94','ffb070',1.04,1.05),('3a559c','84a4e0',.72,.75)]
FLOOR=[('4a62a8','a8b4d8',.80,.7),('d8ecff','fffdf4',1.02,1.05),('5a4694','d08a90',.78,.8),('2a4c94','7aa6e0',.62,.7)]
def far():
    a=Layer(W,H,1);a.ridge([(150,150,.62,.58),(256,146,.60,.6),(64,142,.60,.62),(204,122,.62,.66)],HZ,['3f78d0','5890e2','7eaef0','a8cdf8','e4f2ff'],3,.8);return a
def mid():
    a=Layer(W,H,2);a.ridge([(252,176,.52,.4),(24,176,.5,.52),(112,186,.55,.5),(166,178,.56,.54)],HZ,['1a5494','2670ac','3d90ac','6cb08c','a4cc78'],12,.9)
    # 건너편 언덕과 밭두렁
    hill=a.poly([(-2,241),(-2,214),(18,209),(44,212),(66,206),(92,204),(116,210),(136,220),(150,230),(158,241)]);c=R('grass');k=(a.Y-200+3*np.sin(a.X*.11))%9;col=np.where((k<1.2)[...,None],c[1],np.where((k<4)[...,None],c[3],c[2]));col=np.where(((a.Y<213)&(k<5))[...,None],c[4],col);a.put(hill,col);a.outline(hill,hx('174a2a'))
    for i,(x,y,q) in enumerate(((4,212,7),(14,209,6),(60,207,5),(70,206,6),(118,210,6),(128,214,7),(138,221,6),(40,214,5),(150,232,5))):a.tuft(x,y,q,'pine' if i%3==0 else 'leaf',i+3)
    P=[]
    P+=a.house(20,225,15,9,'roof',seed=1);P+=a.house(42,232,17,10,'blue_roof',seed=2);P+=a.house(66,224,14,8,'roof',seed=3);P+=a.house(90,236,16,9,'roof',seed=4,chim=False)
    # 언덕 위 정자
    x=103;y=205;b=a.rect(x-9,y-1,x+10,y+3);a.put(b,hx('b8c0c8'));a.outline(b)
    for d in(-7,-2,3,7):a.put(a.rect(x+d,y-10,x+d+1,y),hx('c04028'))
    rf=a.poly([(x-15,y-9),(x-10,y-12),(x-4,y-17),(x+5,y-17),(x+11,y-12),(x+16,y-9)]);a.put(rf,hx('2c6a60'));a.put(rf&(a.Y<=y-16),hx('8ad0a8'));a.put(rf&((a.X+a.Y)%3==0),hx('1c4a48'));a.outline(rf);a.dots([(x-1,y-19),(x,y-20),(x,y-19)],'e8b840')
    # 물가 돌과 갈대
    r=np.random.default_rng(5)
    for i in range(26):a.boulder(r.uniform(-2,156),240-r.uniform(0,3),r.uniform(3,6),r.uniform(2,4),'warmrock',i)
    # 댐: 부벽과 수문, 쏟아지는 물
    d=a.poly([(164,241),(172,196),(272,196),(272,241)]);c=R('stone');a.put(d,c[3]);k=(a.Y-196)%9==0;a.put(d&k,c[2])
    for x in range(178,272,17):
        q=a.poly([(x-3,241),(x-1,192),(x+4,192),(x+7,241)]);a.put(q,c[4]);a.put(q&(a.X>x+2),c[2]);a.outline(q)
    for x in(184,201,235,252):q=a.rect(x,206,x+7,213);a.put(q,hx('1c2c44'));a.put(a.rect(x,206,x+7,207),c[1])
    w=a.rect(218,203,229,241);wc=np.where(((a.X*5+a.Y//3)%4==0)[...,None],hx('ffffff'),np.where(((a.X+a.Y//5)%3==0)[...,None],hx('a8dcf8'),hx('dff4ff')));a.put(w,wc)
    top=a.rect(166,190,272,197);a.put(top,c[4]);a.put(a.rect(166,190,272,191),c[5]);a.put(a.rect(166,195,272,197),c[2]);a.outline(top);a.outline(d)
    for x in range(168,272,6):a.put(a.rect(x,186,x+1,190),c[1])
    a.put(a.rect(166,185,272,186),c[5])
    t=a.rect(205,168,219,190);a.put(t,hx('e4ecf0'));a.put(a.rect(214,168,219,190),hx('a8b6c2'));a.outline(t);q=a.poly([(202,169),(206,162),(218,162),(222,169)]);a.put(q,hx('d4502a'));a.put(q&(a.Y<164),hx('ffa860'));a.outline(q);a.put(a.rect(208,173,212,177),hx('3a5a80'));a.put(a.rect(208,181,212,185),hx('3a5a80'));P+=[(208,173),(208,181)]
    a.dots([(221+i*2+(i%2),239-(i%3)) for i in range(-4,6)],'ffffff',2,1)
    return a,P
def near():
    a=Layer(W,H,3)
    # 느티나무 줄기와 가지
    t=a.tube([(6,300),(9,250),(6,200),(12,150),(22,112),(30,84)],[17,13,11,10,8,6]);b1=a.tube([(12,150),(34,128),(62,112),(92,104),(112,107)],[7,6,4.5,3,1.6]);b2=a.tube([(8,190),(-6,160),(-14,140)],[7,5,4]);b3=a.tube([(24,108),(52,92),(76,72)],[5,4,2]);root=a.poly([(-2,300),(-2,262),(20,262),(27,278),(38,290),(40,300)])
    m=t|b1|b2|b3|root;a.blob(m,'oldwood',light=(1,-.35),mx=18);c=R('oldwood');bark=(np.sin(a.X*1.25+np.sin(a.Y*.13)*2.2)+.6*np.sin(a.Y*.31+a.X*.4)>1.05)&t;a.put(bark,c[0]);kn=a.disc(9,222,4,6);a.put(kn,c[0]);a.put(a.disc(9,222,2.4,4.2),hx('1a1014'));a.outline(m)
    bank=a.poly([(-2,DECK+2),(34,DECK+2),(42,DECK+14),(38,DECK+24),(46,DECK+34),(43,WL),(-2,WL)]);a.stones(bank,'rock',(15,11),4);a.moss(bank,'moss',(3,10),.95,5)
    for x,y,q in((8,318,5),(30,326,4),(20,306,4)):a.tuft(x,y,q,'moss',x)
    # 데크
    a.planks(-2,DECK,118,DECK+5,'plank',h=5,seed=2,nails=False);q=a.rect(-2,DECK+5,116,DECK+15);
    for i in range(0,117,13):a.planks(i-2,DECK+4,min(118,i+11),DECK+11,'plank',h=7,seed=i+3)
    a.planks(-2,DECK+11,112,DECK+17,'wood',h=6,seed=9)
    for x,y1,w in((52,333,8),(78,329,7),(103,326,9)):a.post(x,DECK+13,y1,w,'wood',seed=x,cap=False)
    a.post(103,DECK-13,DECK+16,9,'wood',seed=5,rope=DECK-6)
    # 텐트와 살림살이
    p=a.poly([(12,DECK),(33,DECK-37),(57,DECK)]);a.put(p,hx('ee8a22'));l=p&(a.X<33-(a.Y-(DECK-37))*.05);a.put(l,hx('ffc04a'));a.put(p&(a.X>45+(DECK-a.Y)*-.32)&(a.X>33),hx('c25414'));dr=a.poly([(24,DECK),(33,DECK-27),(41,DECK)]);a.put(dr,hx('4a1a10'));fl=a.poly([(33,DECK-27),(41,DECK),(47,DECK),(35,DECK-28)]);a.put(fl,hx('ffe79a'));a.put(p&((a.Y-DECK)%8==0)&~dr,hx('d8701c'));a.outline(p);a.line_(33,DECK-37,33,DECK-42,INK);a.dots([(33,DECK-42),(34,DECK-42),(35,DECK-41)],'e03a2c')
    # 가지에 매단 등과 이파리
    a.lantern(92,122,16);
    for i,(x,y,rx,ry,n) in enumerate(((10,96,34,30,24),(46,78,34,22,20),(84,72,28,15,14),(0,140,16,20,9),(108,88,14,8,7),(30,48,50,26,22),(76,42,34,20,14))):a.foliage(x,y,rx,ry,'leaf',i*7+4,n,(6,11))
    for x,y,n in((62,112,3),(100,108,3),(40,126,2)):a.foliage(x,y,8,3,'leaf',x,n,(4,6))
    a.grass(-2,30,DECK+1,'grass',(2,7),4,.7)
    return a
def floor():
    a=Layer(W,H,4);c=R('sand');y0=618+5*np.sin(a.X*.035+1)+3*np.sin(a.X*.09);m=a.Y>=y0;d=(a.Y-y0);k=np.select([d<1.5,(((a.Y*1.0+3.5*np.sin(a.X*.10+a.Y*.2))%9)<2)&(np.sin(a.X*.23+a.Y*1.9)>.0),d<16],[5,4,3],2);k=np.where(((a.X*7+a.Y*13)%53==0),1,k);a.put(m,c[k])
    # 가라앉은 나룻배
    b=a.poly([(150,604),(158,622),(214,630),(232,612),(226,609),(210,618),(166,612)]);a.planks(146,600,236,634,'oldwood',h=5,seed=7,mask=b,nails=False)
    for i,(x,y,rx,ry) in enumerate(((-4,600,26,34),(26,616,20,18),(48,628,13,10),(276,596,28,40),(248,618,18,18),(228,632,12,9),(118,636,9,6),(84,644,15,10),(182,648,17,10),(140,652,8,5))):a.boulder(x,y,rx,ry,'rock',i+2)
    a.moss(a.on&(a.Y<612)&~m,'moss',(1,4),.55,3);return a
def main(out):
    F=far();M,P=mid();N=near();G=floor();land=F.on|M.on|N.on;R_=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None];sky=(R_<HZ)&~land;near_m=N.on;sea=(R_>=HZ)&(R_<WL)&~near_m
    rel=np.zeros((H,W));r=np.random.default_rng(3)
    for _ in range(230):y=int(r.integers(HZ+2,WL));w=int(r.integers(5,24));x=int(r.integers(-8,W));rel[y,max(0,x):x+w]=r.choice([-.14,.16,.10])
    for x,w in((52,8),(78,7),(103,9)):   # 말뚝 비침
        for y in range(326,WL):o=int(1.5*np.sin(y*.9));rel[y,x+o:x+w+o]=-.38
    S=dict(i=0,W=W,H=H,WL=WL,HZ=HZ,sky=sky,sky_h=HZ,sea=sea,rel=rel,SKY=SKY,SEA=SEA,DEEP=DEEP,LINE=['ffe0d0','8ff2ff','ffd9a0','7fb4f0'])
    def light(t,f,L,c):   # 매단 등의 불빛이 세 단계로 번진다
        if t==DAY:return f
        d=np.hypot((c['C']-92)/66,(c['R']-136)/62);d2=np.hypot((c['C']-60)/74,(c['R']-DECK)/30)+.25;k=np.clip((1.12-np.minimum(d,d2))*3.2,0,3);k=np.floor(k+c['bay']*.8)/3*(.5,0,.7,.95)[t];return mix(f,tone(N.rgb,'b06a3a','ffdf9c',1.10,1.05),np.clip(k,0,1)[...,None])
    def night_windows(t,f,L,c):
        if t in(DUSK,NIGHT):
            for x,y in P:f[y:y+3,x:x+3]=hx('ffd873')
        return f
    S['land']=[dict(rgb=F.rgb,m=F.on&~M.on&~N.on,tone=FAR,fog=.55+.45*smooth(150,HZ,R_),fogcol=['f0b0b0','bfe4ff','f07c62','2a4e94'],fogk=(.55,.42,.45,.50)),dict(rgb=M.rgb,m=M.on&~N.on,tone=FAR,fog=smooth(178,HZ,R_)*.4+.25,fogcol=['e4a4b0','a8dcff','e0705e','2a4c90'],fogk=(.40,.10,.28,.30),light=night_windows),dict(rgb=N.rgb,m=N.on,tone=NEAR,light=light)]
    S['floor']=dict(rgb=G.rgb,m=G.on,tone=FLOOR,drop=0,clear=640,span=90,k=.55)
    def on_sky(t,rgb,c):
        if t==NIGHT:stars(rgb,R_<HZ,190,11)
        if t==DAWN:stars(rgb,R_<95,46,12,fade=.6);glow(rgb,R_<HZ,140,196,120,64,'fff0c0')
        if t==DUSK:glow(rgb,R_<HZ,140,200,130,86,'ffe9a0',6)
        cc=[('ffd9d0','d79ab8','a878ae'),('ffffff','dff2ff','a9d6fb'),('ffcf86','e8745c','96447c'),('4a68a8','2c4680','1d3468')][t]
        for i,(x,y,w,h) in enumerate(((150,156,54,6),(232,146,60,7),(98,148,36,4))):cloud(rgb,R_<HZ,x,y,w,h,cc,40+i,.9)
    S['on_sky']=on_sky
    def on_sea(t,rgb,c):
        if t in(DAWN,DUSK):glitter(rgb,sea,150,HZ,WL,('ffe6cf','ffd98a')[t==DUSK],5+t,2,(5,20))
        for x in range(219,229):   # 댐에서 떨어진 물거품
            for y in range(HZ,HZ+5):
                if (x*3+y*7)%5<3:rgb[y,x]=mix(rgb[y,x],hx('ffffff'),.6)
    S['on_sea']=on_sea
    return compose(S,out)
if __name__=='__main__':sheet(main(sys.argv[1]),sys.argv[1]+'/0.png')
