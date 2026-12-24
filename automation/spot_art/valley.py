# 2번 거꾸로 폭포 계곡: 호수 물이 하늘에 뜬 섬으로 거꾸로 솟는다. 왼쪽은 절벽에 매단 나무 발판과 굽은 소나무
import sys
from flat import *
W,H,WL,DECK=297,766,337,299
SKY=[[(0,'23336a'),(.35,'5b5fa6'),(.62,'b98fb8'),(.82,'f6b8a4'),(1,'ffe0bc')],[(0,'0a5cf0'),(.45,'1f98ff'),(.8,'6cd0ff'),(1,'bff0ff')],[(0,'33246e'),(.3,'74307e'),(.55,'d0526c'),(.76,'ff8d50'),(1,'ffd98a')],[(0,'061032'),(.4,'0b2358'),(.75,'174282'),(1,'2f70b4')]]
DEEP=[[(0,'6fa0b8'),(.1,'4f86a8'),(.4,'35668f'),(.75,'264b74'),(1,'1c385e')],[(0,'1fc0cc'),(.1,'0ba2c4'),(.4,'0582b6'),(.75,'05649c'),(1,'064c80')],[(0,'b07a92'),(.1,'855e8c'),(.4,'574480'),(.75,'3b3268'),(1,'28244e')],[(0,'1f6a92'),(.1,'165578'),(.4,'0e3c62'),(.75,'0a2a4a'),(1,'071e38')]]
FT=[('5a68a8','ffd0b4',.95,.8),('ffffff','fdfff0',1.04,1.06),('6a4690','ffa25c',1.03,.95),('27508a','6fa8dc',.68,.75)];NT=[('5e68a4','ffdcb8',.94,.86),('ffffff','fffff0',1.04,1.04),('5f4488','ffb468',1.02,1.05),('30508e','86b4e4',.70,.75)]
FALL=(203,219)
def main(out):
    B=Layer(W,H,1)
    for x,t,w,i in((40,196,52,1),(98,170,44,2),(150,214,40,3),(262,178,56,4),(300,206,40,5),(120,232,36,6),(236,238,34,7)):B.karst(x,t,WL,w,['2f6fb4','4a8cc8','6aa8d8','8cc4e6','b4def2','dcf4fa'],i,True,['2f7a94','3f94a0','5cb0a4','84ccaa','b4e4b4','dcf8cc'])
    M=Layer(W,H,2);M.karst(276,232,WL,46,['1c4668','2c6484','44829a','68a2ac','98c4bc','cce4d0'],11);M.karst(172,276,WL,30,['1c4668','2c6484','44829a','68a2ac','98c4bc','cce4d0'],12)
    # 하늘 섬과 사당
    M.island(212,146,92,34,'rock',5);M.foliage(180,136,9,6,'leaf',3,7,(4,7));M.foliage(247,137,8,5,'leaf',9,6,(4,6));M.pine_tree([(192,142),(196,128),(190,116),(198,106)],[3,2.4,2,1.3],[(188,112,7,2),(201,105,8,3),(200,121,6,2)],seed=4)
    x,y=222,142;b=M.rect(x-15,y-2,x+16,y+2);M.put(b,hx('b8c0c8'));M.outline(b)
    for d in(-11,-4,4,11):M.put(M.rect(x+d-1,y-15,x+d+1,y-2),hx('d0482c'));M.put(M.rect(x+d-1,y-15,x+d,y-2),hx('f27a3c'))
    q=M.rect(x-9,y-13,x+10,y-2);M.put(q&(M.X>x-3)&(M.X<x+4),hx('3a1c14'));M.put(q&((M.X<x-5)|(M.X>x+5)),hx('f0e0b8'))
    rf=M.poly([(x-22,y-14),(x-17,y-19),(x-8,y-26),(x+9,y-26),(x+18,y-19),(x+23,y-14)]);M.put(rf,hx('2c6a60'));M.put(rf&(M.X%4==0),hx('1c4a48'));M.put(rf&(M.Y<=y-25),hx('9ad8b0'));M.put(rf&(M.Y>=y-15),hx('58a088'));M.outline(rf);M.put(M.rect(x-1,y-30,x+2,y-26),hx('ffd23a'))
    M.island(120,96,34,13,'rock',8);M.tuft(114,90,5,'leaf',3);M.tuft(123,89,6,'leaf',5);M.island(262,92,26,11,'rock',9);M.tuft(262,86,5,'leaf',7)
    # 거꾸로 솟는 물기둥
    f=M.rect(FALL[0],170,FALL[1],WL);v=((np.sin(M.X*2.3)*43758.5)%1);k=((M.Y+(v*40).astype(int))%23)/23;c=np.array([hx(q) for q in('3cb4e0','7cd8f4','b8f0ff','ffffff')]);e=(M.X<FALL[0]+2)|(M.X>=FALL[1]-2);ix=np.where(e,1,np.where(k<.18,3,np.where(k<.45,2,np.where(v>.7,2,1))));ix=np.where((v<.2)&~e,0,ix);M.put(f,c[ix])
    r=np.random.default_rng(4)
    for i in range(46):x_=r.normal(211,11);y_=170+r.random()**2*60 if i%2 else r.uniform(300,WL);M.put(M.rect(int(x_),int(y_),int(x_)+1,int(y_)+int(r.integers(1,4))),hx('dcfaff'))
    # 앞 절벽, 굽은 소나무, 매단 발판
    N=Layer(W,H,3);cl=N.poly([(-2,-2),(66,-2),(74,18),(70,40),(58,56),(50,84),(56,112),(48,140),(36,168),(40,196),(34,226),(40,252),(34,276),(46,DECK),(60,DECK+16),(52,DECK+30),(58,WL),(-2,WL)]);N.stones(cl,'rock',(19,15),6)
    N.pine_tree([(44,150),(60,146),(74,132),(92,128),(106,112),(124,108)],[7,6,5,4,3,1.6],[(70,120,14,5),(96,114,15,6),(124,102,14,5),(110,126,10,4),(84,138,10,3)],seed=12)
    N.moss(cl,'moss',(6,20),.92,7)
    for y0,x0,x1 in((60,40,62),(118,20,56),(200,8,40),(256,6,40)):N.moss(N.rect(x0,y0,x1,y0+18)&cl,'moss',(5,16),1.,y0,rows=(y0,y0+1))
    for i,(x,y,q) in enumerate(((12,62,8),(30,58,6),(60,20,8),(14,120,9),(36,116,7),(12,204,8),(30,200,6),(10,262,8),(30,256,6),(50,96,5),(8,30,8))):N.tuft(x,y,q,'moss',i+20)
    N.vines(4,60,74,(14,34),seed=5,gap=9);N.vines(8,40,212,(8,26),seed=7,gap=9)
    for x,y in((24,54),(18,116),(40,196),(22,256),(56,14)):N.dots([(x-1,y),(x+1,y),(x,y-1),(x,y+1)],'ffffff');N.dots([(x,y)],'ffd23a')
    # 발판: 대나무 난간과 밧줄
    for a,b in((58,DECK+36),(96,DECK+30),(126,DECK+22)):N.line_(a,DECK+8,a-26,b,hx('6b3418'),3)
    N.planks(20,DECK,140,DECK+5,'plank',h=5,seed=4,nails=False)
    for i in range(20,140,12):N.planks(i,DECK+4,min(140,i+12),DECK+11,'plank',h=7,seed=i)
    for x in(36,132):N.post(x,DECK-17,DECK+14,6,'wood',seed=x,rope=DECK-11)
    for q in(0,1):N.line_(41,DECK-13+q*6,132,DECK-13+q*6,hx('e8d6a0'),1,4);N.line_(41,DECK-12+q*6,132,DECK-12+q*6,hx('8a6a34'),1,4)
    N.lantern(134,DECK-34+8,8,'ffb04a');N.line_(119,DECK-40,136,DECK-34,INK,2) if 0 else None
    N.post(131,DECK-40,DECK-16,4,'wood',seed=9,cap=True);N.lantern(142,DECK-36,3,'ffd86a');N.line_(133,DECK-39,143,DECK-39,hx('3a1c14'),2)
    N.grass(-2,34,DECK,'grass',(2,6),3,.7)
    # 물속: 이끼 낀 돌과 쓰러진 석등
    G=Layer(W,H,4)
    wl=G.poly([(-2,WL),(40,WL),(30,WL+26),(34,WL+58),(18,WL+92),(22,WL+130),(12,WL+170),(26,WL+178),(24,WL+206),(14,WL+236),(20,WL+262),(36,WL+274),(38,WL+300),(28,WL+330),(56,WL+352),(70,WL+390),(110,H),(-2,H)]);wr=G.poly([(299,WL+96),(286,WL+110),(290,WL+150),(278,WL+186),(282,WL+214),(270,WL+226),(268,WL+252),(280,WL+276),(262,WL+306),(250,WL+350),(216,WL+392),(190,H),(299,H)])
    G.stones(wl|wr,'rock',(20,16),8);G.moss(wl|wr,'moss',(3,9),.85,4);G.vines(6,30,WL+178,(10,24),seed=3,gap=8);G.vines(272,290,WL+226,(8,20),seed=6,gap=8)
    for i,(x,y,rx,ry) in enumerate(((120,H-22,30,20),(176,H-14,34,18))):G.boulder(x,y,rx,ry,'rock',i+30)
    G.on&=~(G.Y<WL+4);land=B.on|M.on|N.on;R_=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None];sky=(R_<WL)&~land
    fog=smooth(170,WL,R_)
    S=dict(i=1,W=W,H=H,WL=WL,sky=sky,sky_h=310,SKY=SKY,DEEP=DEEP,LINE=['ffeede','b8fff4','ffe0ac','8fd4f4'])
    def light(t,f,L,c):
        if t==DAY:return f
        d=np.hypot((c['C']-142)/62,(c['R']-DECK+26)/46);k=np.floor(np.clip((1.12-d)*3.2,0,3)+c['bay']*.8)/3*(.45,0,.7,.95)[t];return mix(f,tone(N.rgb,'a8683a','ffdc98',1.08,1.05),np.clip(k,0,1)[...,None])
    def water_glow(t,f,L,c):   # 물기둥은 어두울수록 스스로 빛난다
        if t==NIGHT:m=(c['C']>=FALL[0])&(c['C']<FALL[1])&(c['R']>=172);f[m]=mix(f,hx('8ff0ff'),.35)[m]
        if t in(DUSK,NIGHT):
            m=(c['C']>219)&(c['C']<226)&(c['R']>128)&(c['R']<140);f[m]=hx('ffc860')
        return f
    top=lambda a:a*(R_<WL)
    S['land']=[dict(rgb=B.rgb,m=B.on&~M.on&~N.on&(R_<WL),tone=FT,fog=.35+.65*fog,fogcol=['eeb0a6','9fe6ff','f58a5c','2a68aa'],fogk=(.70,.42,.62,.60)),dict(rgb=M.rgb,m=M.on&~N.on&(R_<WL),tone=NT,fog=fog*.8,fogcol=['f0c0b0','b4ecff','f79a68','3a78b4'],fogk=(.34,.18,.28,.30),light=water_glow),dict(rgb=N.rgb,m=N.on&(R_<WL),tone=NT,light=light)]
    S['floor']=dict(rgb=G.rgb,m=G.on,tone=[('5a78a8','b8c8d0',.8,.7),('c8f4ff','f8fff0',.96,1.),('5a4688','c890a0',.78,.8),('245080','70b0d8',.60,.7)],drop=0,clear=720,span=260,k=.70,k0=.16)
    def on_sky(t,rgb,c):
        m=c['R']<WL
        if t==NIGHT:stars(rgb,m,230,31)
        if t==DAWN:stars(rgb,c['R']<90,40,32,fade=.55);glow(rgb,m,196,250,110,84,'fff4cc',6)
        if t==DUSK:glow(rgb,m,196,256,122,104,'fff0a4',7)
        cc=[('ffe6d8','e0a6b8','a886b4'),('ffffff','e6f8ff','b4e2fb'),('ffd890','f08a5c','a34a78'),('5c84bc','35588e','214078')][t]
        for i,(x,y,w,h) in enumerate(((150,186,52,7),(268,160,40,5),(76,158,36,5))):cloud(rgb,m,x,y,w,h,cc,60+i,.92)
    S['on_sky']=on_sky
    def post(t,rgb,c):
        k=smooth(WL-50,WL-2,c['R'])*(c['R']<WL)*~N.on;g=np.exp(-((c['C']-211)/34)**2)*.5+.5;rgb[:]=fogged(rgb,('ffe6d2','e4fcff','ffc48a','5aa0d0')[t],k*.62*g,5)
    S['post']=post
    return compose(S,out)
if __name__=='__main__':sheet(main(sys.argv[1]),sys.argv[1]+'/1.png')
