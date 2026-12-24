# 3번 타일 바다: 반쯤 잠긴 타일 도시. 왼쪽은 돔 정자의 기둥 사이 발판, 건너편 섬에 흰 집과 푸른 돔, 타일 등대, 물에 선 열쇠구멍 문
import sys
from flat import *
W,H,WL,HZ,DECK=270,661,329,279,299
SKY=[[(0,'3a4d92'),(.35,'8279ba'),(.62,'dfa0be'),(.84,'ffc9b0'),(1,'fff0cc')],[(0,'2ea8e8'),(.4,'66d6ee'),(.75,'a4f4ea'),(1,'e2fff2')],[(0,'3d2c7c'),(.3,'8a3a8a'),(.55,'e2607a'),(.78,'ff9e62'),(1,'ffe29a')],[(0,'081438'),(.4,'0f2c62'),(.75,'1c5088'),(1,'3a86ae')]]
SEA=[[(0,'ffd2c0'),(.16,'d8a4c0'),(.5,'7f88c0'),(1,'4a72b0')],[(0,'a4f6ea'),(.14,'4cd4d0'),(.5,'18acc0'),(1,'0a8cb4')],[(0,'ffc880'),(.16,'ee8a6c'),(.45,'a85a8c'),(1,'5a4490')],[(0,'4a94b8'),(.2,'256a96'),(.6,'164a7a'),(1,'103a68')]]
DEEP=[[(0,'7a9ccc'),(.1,'5684ba'),(.38,'3a62a0'),(.72,'28467c'),(1,'1c335e')],[(0,'16c4be'),(.1,'06a6b4'),(.38,'047ab0'),(.72,'06529c'),(1,'063a7c')],[(0,'b47c9c'),(.1,'84609e'),(.38,'56468e'),(.72,'38326e'),(1,'262450')],[(0,'1f7090'),(.1,'165a80'),(.38,'0e3e6a'),(.72,'0a2a50'),(1,'071e3c')]]
FT=[('6a74b4','ffdcc4',.96,.85),('ffffff','fffdf8',1.03,1.04),('704a98','ffb468',1.04,.95),('345c9a','8ccbe6',.72,.8)]
def main(out):
    B=Layer(W,H,1);B.ridge([(136,232,.36,.34),(182,222,.40,.42),(96,240,.3,.3)],HZ,['5cb4d8','74c8e2','96dcea','b8ecf0','e0fcf8'],4,.6)
    M=Layer(W,H,2);L=[]
    # 물에 선 열쇠구멍 문과 부러진 기둥
    g=M.rect(128,228,162,HZ);M.tiles(g,'tile',4,3,pattern='star');M.keyhole(145,HZ,20,40,'a8f0ea');gate=(np.hypot(M.X-145,M.Y-249)<10)|((np.abs(M.X-145)<8.6)&(M.Y>=249)&(M.Y<HZ));t=M.rect(124,223,166,229);M.put(t,hx('ffd35a'));M.put(M.rect(124,227,166,229),hx('b07a14'));M.outline(t);
    for x in(127,137,147,157):M.dome(x+3,223,3.4,5,'tile',ribs=2,gold=False)
    M.on&=~gate;M.outline(M.on&(M.X>130)&(M.X<160)&(M.Y>236)) if 0 else None
    M.column(112,252,HZ+1,6);q=M.rect(110,HZ-34,122,HZ-22);
    M.column(174,262,HZ+1,6,seed=2)
    # 언덕 도시
    hill=M.poly([(184,280),(190,266),(204,256),(222,240),(246,232),(272,228),(272,280)]);M.stones(hill,'warmrock',(12,8),4)
    def box(x,y,w,h,wall='white',win=2,door=False,top='flat'):
        c=R(wall);b=M.rect(x,y-h,x+w,y);M.put(b,c[4]);M.put(M.rect(x+int(w*.72),y-h,x+w,y),c[2]);M.put(M.rect(x,y-h,x+w,y-h+1),c[5]);M.outline(b)
        for i in range(win):a=x+3+int(i*(w-6)/max(1,win-.3));q=M.rect(a,y-h+4,a+3,y-h+8);M.put(q,hx('1a74ac'));M.put(M.rect(a,y-h+3,a+3,y-h+4),hx('ffd35a'));L.append((a,y-h+4))
        if door:M.keyhole(x+w//2,y,5,8,'124a84',gold=False)
    box(196,268,15,14,win=1);box(212,262,18,18,win=2);M.dome(221,244,8,9);box(232,270,16,14,win=2,door=False);box(250,262,22,26,win=2);M.dome(261,236,12,15);box(222,276,14,10,win=1);box(240,278,14,9,win=1);box(200,279,16,9,win=2);box(258,280,14,12,win=1);M.dome(265,268,5,6)
    for x,y in((192,270),(228,277),(236,279),(214,280),(252,281)):M.tuft(x,y,4,'leaf',x)
    for x,y in((246,250),(210,258)):   # 야자수
        M.line_(x,y,x+1,y-14,hx('8a5a30'),1);
        for a in range(6):M.line_(x+1,y-14,x+1+[-7,-5,-1,3,6,7][a],y-14+[2,-3,-5,-4,-1,3][a],hx(('2f7c56','56a066')[a%2]))
    # 타일 등대
    x=196;tw=M.poly([(x-6,256),(x-4,206),(x+5,206),(x+7,256)]);M.tiles(tw,'white',4,2,base=4)
    for y in(214,228,242):M.band(tw,y,6,3)
    M.outline(tw);p=M.rect(x-7,203,x+8,207);M.put(p,hx('ffd35a'));M.outline(p);l=M.rect(x-4,194,x+5,203);M.put(l,hx('fff2b0'));M.put(M.rect(x-1,194,x,203),hx('b07a14'));M.put(M.rect(x+2,194,x+3,203),hx('b07a14'));M.outline(l);M.dome(x+.5,194,6,7,ribs=3)
    # 돛단배
    for x,y,s_ in((92,276,1.),(170,277,.7)):
        h=M.poly([(x-8*s_,y-3*s_),(x+9*s_,y-3*s_),(x+6*s_,y+1),(x-6*s_,y+1)]);M.put(h,hx('a0561f'));M.outline(h);q=M.poly([(x,y-4*s_),(x,y-20*s_),(x+9*s_,y-5*s_)]);M.put(q,hx('f8fcfc'));M.put(q&(M.Y%4==0),hx('f27a3c'));M.outline(q);q=M.poly([(x-1,y-4*s_),(x-1,y-17*s_),(x-7*s_,y-5*s_)]);M.put(q,hx('e4ecf0'));M.outline(q)
    # 앞 정자: 기둥 둘, 지붕, 커튼, 발판
    N=Layer(W,H,3);roof=N.rect(-2,70,117,86);N.dome(42,72,74,62,'tile',ribs=8);N.tiles(roof,'tile',5,5);N.band(roof,73,9,2);cor=N.rect(-2,84,121,90);N.put(cor,hx('ffd35a'));N.put(N.rect(-2,88,121,90),hx('b07a14'));N.outline(cor)
    for x in range(2,120,8):q=N.disc(x,90,4,5)&(N.Y>=90);N.put(q,hx(('f8fcfc','2ea4c8')[(x//8)%2]));N.outline(q)
    back=N.rect(-2,90,18,DECK);N.tiles(back,'tile',5,8,pattern='star',base=2);N.keyhole(4,DECK,22,70,'0e3a5e')
    N.column(18,90,DECK,10);N.column(105,90,DECK,9,seed=3)
    for i in range(4):   # 젖혀 묶은 커튼
        cx=30+i*4;q=N.tube([(29+i*3,96),(36+i*2.5,150),(31+i*.8,196)],[3.4,3.0,2.]);N.put(q,hx(('ee6a4c','ff9a6a','d84a3c','ffb488')[i]))
    cu=N.tube([(32,96),(39,150),(32,196)],[6,6,3]);N.outline(cu&N.on);q=N.poly([(28,196),(37,196),(41,232),(26,232)]);N.put(q,np.where((N.X%4<2)[...,None],hx('ff9a6a'),hx('d84a3c')));N.outline(q);q=N.rect(27,194,38,198);N.put(q,hx('ffd35a'));N.outline(q)
    N.lantern(74,106,16,'ffe08a')
    dk=N.rect(-2,DECK,122,DECK+6);N.tiles(dk,'white',6,2,pattern='check',base=3);sd=N.rect(-2,DECK+6,118,DECK+19);N.tiles(sd,'tile',5,4,base=2);N.band(sd,DECK+8,9,4);b2=N.rect(-2,DECK+19,110,WL);N.bricks(b2,'teal',11,6,3);
    for i,(a,b) in enumerate(((122,DECK+7),(130,DECK+14),(138,DECK+21))):st=N.rect(114,b,a+4,WL);N.tiles(st,'tile',5,i,base=2);tp=N.rect(114,b-1,a+5,b+3);N.put(tp,hx('f8fcfc'));N.put(N.rect(114,b+2,a+5,b+3),hx('98a6b8'));N.outline(tp)
    for x in(40,):   # 화분
        p=N.poly([(x-6,DECK-10),(x+7,DECK-10),(x+4,DECK),(x-3,DECK)]);N.tiles(p,'roof',4,1,base=3);N.foliage(x,DECK-17,7,6,'leaf',5,9,(3,5));N.dots([(x-4,DECK-20),(x+3,DECK-17),(x,DECK-23)],'ff8ab0',2,2)
    N.vines(92,117,90,(16,44),'moss',4,6);N.vines(-2,14,90,(20,60),'moss',7,6)
    # 물속: 타일 계단과 쓰러진 기둥, 모자이크 바닥
    G=Layer(W,H,4);y0=622;f=G.rect(0,y0,W,H);G.tiles(f,'teal',9,3,base=2,line=None);ci=np.hypot(G.X-140,(G.Y-648)*2.2);G.put(f&(ci<44)&(ci>38),hx('ffd35a'));G.put(f&(ci<34)&((G.X+G.Y)%6<3),hx('ccf8f4'));G.put(f&(ci<12),hx('ff9a6a'));G.put(G.rect(0,y0,W,y0+2),hx('b4f4e0'))
    for i,(a,b,c_) in enumerate(((0,592,26),(0,602,44),(0,612,62))):st=G.rect(a,b,c_,b+12);G.tiles(st,'teal',6,i,base=2);tp=G.rect(a,b,c_+2,b+3);G.put(tp,hx('ffd35a'));G.put(G.rect(a,b+2,c_+2,b+3),hx('b07a14'));G.outline(tp)
    G.column(242,560,624,12);G.column(262,540,624,12,seed=2);ar=G.rect(236,556,272,564);G.tiles(ar,'teal',5,2,base=3);cl=G.poly([(176,628),(182,618),(226,626),(222,637)]);G.put(cl,np.where((((G.X-G.Y)//5)%2==0)[...,None],hx('f8fcfc'),hx('2ea4c8')));G.outline(cl)
    for i,(x,y) in enumerate(((70,628),(80,632),(168,632),(230,630),(12,594))):G.vines(x,x+9,y-14,(12,14),'leaf',i,4)
    # 물속 받침 기둥
    P=Layer(W,H,5);P.bricks(P.rect(-2,WL+1,112,WL+9),'teal',11,8,3)
    for x in(6,84):P.bricks(P.rect(x,WL+9,x+20,WL+92),'teal',10,7,x)
    ar=P.rect(26,WL+9,84,WL+36)&~P.disc(55,WL+38,27,28);P.bricks(ar,'teal',10,7,5)
    land=B.on|M.on|N.on;R_=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None];sky=(R_<HZ)&~land;sea=(R_>=HZ)&(R_<WL)&~N.on
    G.on|=False;fade=np.clip((R_-WL-8)/88,0,1);pm=P.on&(bayer(H,W)>fade*1.02-.02)
    rel=np.zeros((H,W));r=np.random.default_rng(3)
    for _ in range(150):y=int(r.integers(HZ+1,WL));w=int(r.integers(5,20));x=int(r.integers(80,W));rel[y,x:x+w]=r.choice([-.12,.18,.12])
    S=dict(i=2,W=W,H=H,WL=WL,HZ=HZ,sky=sky,sky_h=HZ,sea=sea,rel=rel,SKY=SKY,SEA=SEA,DEEP=DEEP,LINE=['fff0e4','e6fffa','ffe6b0','9ce4f0'])
    def city(t,f,Lx,c):
        if t in(DUSK,NIGHT):
            for x,y in L:f[y:y+4,x:x+3]=hx('ffd873')
            f[195:203,193:201]=hx('fff6c0')
        return f
    def light(t,f,Lx,c):
        if t==DAY:return f
        d=np.hypot((c['C']-74)/64,(c['R']-126)/72);d2=np.hypot((c['C']-60)/70,(c['R']-DECK)/26)+.3;k=np.floor(np.clip((1.12-np.minimum(d,d2))*3.2,0,3)+c['bay']*.8)/3*(.45,0,.65,.9)[t];return mix(f,tone(N.rgb,'9a6a5a','ffe2a4',1.05,.95),np.clip(k,0,1)[...,None])
    S['land']=[dict(rgb=B.rgb,m=B.on&~M.on&~N.on,tone=FT,fog=.5+.5*smooth(225,HZ,R_),fogcol=['f4bdb4','a4f2ea','f8946a','3a86b0'],fogk=(.70,.45,.60,.60)),dict(rgb=M.rgb,m=M.on&~N.on&(R_<HZ+3),tone=FT,fog=np.ones((H,W)),fogcol=['f0c0b8','b4f4ee','f8a070','3a80ac'],fogk=(.22,.08,.16,.22),light=city),dict(rgb=N.rgb,m=N.on,tone=FT,light=light)]
    S['floor']=dict(rgb=np.where(pm[...,None],P.rgb*.86,G.rgb),m=G.on|pm,tone=[('5a78b4','c0d0e4',.84,.75),('e4fbff','fffff8',1.02,1.04),('6a4c98','e0a09c',.84,.75),('2a5890','84c4dc',.64,.75)],drop=0,clear=650,span=110,k=.6)
    S['clear_under']=pm
    def on_sky(t,rgb,c):
        m=c['R']<HZ+1
        if t==NIGHT:stars(rgb,m,210,71);glow(rgb,m,150,256,110,54,'7fe4e0',4)
        if t==DAWN:stars(rgb,c['R']<80,36,72,fade=.5);glow(rgb,m,150,262,110,80,'fffadc',6)
        if t==DUSK:glow(rgb,m,176,252,130,110,'fff2ae',7);disc=np.hypot(c['C']-178,c['R']-240)<17;rgb[disc&m]=hx('fff4c0')
        cc=[('fff0e4','ecb8c8','a99ac8'),('ffffff','e8fffb','bdeef0'),('ffe6a0','f49a6a','b05a88'),('78b4cc','3f7ca2','28588a')][t]
        for i,(x,y,w,h) in enumerate(((150,206,56,7),(228,176,54,6),(116,190,38,5))):cloud(rgb,m,x,y,w,h,cc,80+i,.9)
    S['on_sky']=on_sky
    def on_sea(t,rgb,c):
        if t in(DAWN,DUSK):glitter(rgb,sea,(150,178)[t==DUSK],HZ,WL,('fff4dc','fff0b0')[t==DUSK],9+t,3,(6,16),.75)
        if t==NIGHT:glitter(rgb,sea,197,HZ,WL,'fff0b0',12,2,(3,14),.7)
    S['on_sea']=on_sea
    return compose(S,out)
if __name__=='__main__':sheet(main(sys.argv[1]),sys.argv[1]+'/2.png')
