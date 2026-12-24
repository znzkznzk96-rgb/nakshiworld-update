# 6번 우주 바다: 왼쪽은 착륙한 로켓과 금속 잔교, 하늘엔 줄무늬 가스 행성과 부서진 달, 수평선엔 수정 산과 전파 접시
import sys
from flat import *
import rift as _r
W,H,WL,HZ,DECK=308,752,429,321,353
SKY=[[(0,'0c1440'),(.35,'27336e'),(.62,'4f5aa4'),(.84,'a98ac8'),(1,'ffc6c8')],[(0,'0a2a86'),(.35,'1450c0'),(.65,'2c86ea'),(.86,'6cc4ff'),(1,'c0f4ff')],[(0,'1a0c46'),(.32,'4a1670'),(.6,'a02c82'),(.82,'f0607a'),(1,'ffb870')],[(0,'03041a'),(.4,'0a0a38'),(.72,'1a1562'),(.92,'3c1f92'),(1,'7a34c0')]]
SEA=[[(0,'ffc8c4'),(.12,'b79ac8'),(.45,'6480b8'),(1,'3a5c9c')],[(0,'b0f4ff'),(.12,'4cc0f6'),(.45,'1a8ce4'),(1,'0c68c8')],[(0,'ffb070'),(.14,'e2627e'),(.45,'8c3a86'),(1,'502872')],[(0,'6a3cb4'),(.14,'3038a0'),(.45,'16308a'),(1,'0c2068')]]
DEEP=[[(0,'4e74b0'),(.12,'3a5c9a'),(.42,'28427c'),(.75,'1a2c5c'),(1,'101d42')],[(0,'128ce0'),(.12,'0a72cc'),(.42,'0850a4'),(.75,'063476'),(1,'04204e')],[(0,'6c3486'),(.12,'522a74'),(.42,'3a1e5a'),(.75,'261440'),(1,'180d2c')],[(0,'12308a'),(.12,'0c2472'),(.42,'081752'),(.75,'050e36'),(1,'030822')]]
TN=[('7880c0','ffdcd4',.98,.84),('e8f0ff','ffffff',1.04,1.03),('8a4488','ffb47c',1.04,1.),('5c60c0','aea8ff',.80,.92)]
ROCK=['140c34','2a1c60','443290','6a50bc','9a80e0','d0c0ff']
def planet(A,cx,cy,r_,ramp,seed,ring=None):
    """줄무늬 가스 행성: 띠가 휘고 큰 소용돌이가 있다. 왼쪽 위에서 빛을 받는다"""
    c=R(ramp);X,Y=(A.X-cx)/r_,(A.Y-cy)/r_;m=np.hypot(X,Y)<1;an=.30;u=X*np.cos(an)+Y*np.sin(an);v=-X*np.sin(an)+Y*np.cos(an);z=np.sqrt(np.clip(1-u*u-v*v,0,1));lat=v+.10*z;w=lat*7.5+.22*np.sin(u*9/np.maximum(.35,z)+lat*14)+.12*np.sin(u*21+lat*31);b=np.floor(w);h=((np.sin(b*12.9+seed)*43758.5)%1);k=2+np.round(h*2.2).astype(int);k=np.where((w%1)<.16,k-1,k);k=np.where((w%1)>.80,k+1,k)
    sp=np.hypot((u-.22)/.30,(lat-.30)/.13);k=np.where(sp<1,np.where((np.sin(sp*9+np.arctan2(lat-.3,u-.22)*2)>0),5,3),k);k=np.where((sp>=1)&(sp<1.22),1,k)
    l=(-X*.62-Y*.60+z*.62)+(A.bay-.5)*.20;k=k+np.select([l>.92,l>.45,l>.02,l>-.34],[1,0,-1,-2],-3);A.put(m,c[np.clip(k,0,len(c)-1)]);A.outline(m,c[0]*.8);rim=m&(np.hypot(X+.05,Y+.05)>.965)&(X+Y<-.2);A.put(rim,c[-1]);return m
def main(out):
    P=Layer(W,H,1);pm=planet(P,196,214,78,['3a1438','7a2c5c','b84a68','e87c6c','f8ae7c','ffd8a0','fff2d0'],5)
    # 얇은 고리 두 줄
    th=-.30;ux=(P.X-196)*np.cos(th)+(P.Y-214)*np.sin(th);uy=-(P.X-196)*np.sin(th)+(P.Y-214)*np.cos(th);el=np.hypot(ux/134,uy/24);
    for a,b,col in((.80,.86,'f8d8b0'),(.86,.89,'b06a90'),(.90,.985,'ffe8c8'),(.985,1.0,'9a5a88')):q=(el>=a)&(el<b)&~(pm&(uy<0));P.put(q,hx(col))
    sh=pm&(np.hypot(ux/134,(uy-7)/24)<1.0)&(np.hypot(ux/134,(uy-7)/24)>.82)&(uy>0)&~((el>=.80)&(el<1));P.rgb[sh]*=.72
    # 부서진 달과 파편
    m=P.disc(76,196,17);cut=m&~((P.X+P.Y*.6+3*np.sin(P.Y*.9))>201);P.blob(cut,['3a4470','5a6896','8492bc','b0bcdc','d8e0f2','ffffff'],mx=22)
    for x,y,q in((70,190,3.2),(64,200,2.4),(76,204,2.8),(70,181,2)):e=P.disc(x,y,q)&cut;P.put(e,hx('5a6896'));P.put(e&(P.X>x)&(P.Y>y),hx('d8e0f2'))
    for i,(x,y,q) in enumerate(((88,186,5),(95,196,4),(89,206,5),(101,186,2.6),(104,203,3),(110,193,2),(98,212,2.4),(114,207,1.6))):P.blob(P.poly([(x-q,y),(x-q*.3,y-q),(x+q,y-q*.4),(x+q*.7,y+q*.8),(x-q*.4,y+q)]),['3a4470','5a6896','8492bc','b0bcdc','d8e0f2','ffffff'],mx=8)
    M=Layer(W,H,2)
    F=Layer(W,H,3);F.ridge([(150,300,.6,.6),(178,292,.7,.7),(120,306,.5,.5),(290,296,.6,.6)],HZ,['2a1c60','3a2a80','5442a4','7a64cc','a898ec'],4,.7)
    CR,CP=_r.CR,_r.CP
    for x,h,w,l,r_ in((140,20,7,-.15,CP),(148,32,9,.05,CR),(157,18,6,.2,CP),(284,40,11,-.06,CR),(296,52,13,.05,CP),(274,24,8,-.2,CP),(305,30,9,.1,CR)):M.crystal(x,HZ+1,w,h,l,r_)
    # 전파 접시 기지
    b=M.poly([(214,HZ+1),(220,308),(258,308),(266,HZ+1)]);M.stones(b,ROCK,(10,7),4)
    bs=M.rect(224,294,254,308);M.put(bs,hx('c4ccd8'));M.put(M.rect(244,294,254,308),hx('8896aa'));M.put(M.rect(224,300,254,302),hx('e05a4a'));M.outline(bs)
    for x in(228,235):M.put(M.rect(x,296,x+4,299),hx('ffe08a'))
    M.line_(238,294,232,280,hx('8896aa'),2);M.line_(240,294,246,281,hx('8896aa'),2);ds=M.poly([(222,266),(228,280),(242,284),(256,276),(259,262)]);M.blob(ds,['3a4458','58667e','8896aa','b8c4d0','e4ecf2','ffffff'],light=(1,-.4),mx=16);op=M.poly([(222,266),(240,269),(259,262),(242,260)]);M.put(op,hx('58667e'));M.outline(op);M.line_(241,266,246,250,hx('d8e0ea'),1);M.dots([(245,248),(246,248),(245,249),(246,249)],'ff5a4a')
    M.line_(262,308,262,286,hx('8896aa'),1);M.dots([(262,285)],'ff5a4a',1,2)
    # 앞: 로켓과 잔교
    N=Layer(W,H,4);L=N.poly([(-2,DECK+10),(118,DECK+10),(128,DECK+18),(116,DECK+34),(92,DECK+46),(60,DECK+54),(20,DECK+50),(-2,DECK+44)]);N.stones(L,ROCK,(16,12),5)
    for x,y,h,w,l,r_ in((104,DECK+44,16,6,.5,CP),(70,DECK+58,18,7,.3,CR),(28,DECK+54,14,6,-.2,CP)):
        pass
    dk=N.rect(-2,DECK,124,DECK+5);N.put(dk,hx('b8c4d0'));N.put(dk&(N.Y==DECK),hx('eaf2f6'));N.put(dk&(N.X%14==0),hx('343e54'));N.put(dk&(N.Y>=DECK+3),hx('8896aa'));N.outline(dk);ed=N.rect(-2,DECK+5,122,DECK+12);k=((N.X+N.Y)//6)%2==0;N.put(ed,np.where(k[...,None],hx('ffd23a'),hx('2a2434')));N.put(ed&(N.Y==DECK+5),hx('fff0a0'));N.outline(ed)
    for x in(8,56,104):q=N.rect(x,DECK+12,x+9,DECK+20);N.put(q,hx('58667e'));N.put(N.rect(x,DECK+12,x+3,DECK+20),hx('8896aa'));N.outline(q)
    for x in(32,80):q=N.rect(x,DECK+6,x+5,DECK+10);N.put(q,hx('5cf0e0'));N.outline(q)
    N.post(116,DECK-16,DECK,5,'metal',seed=3);q=N.disc(118.5,DECK-19,4.5);N.put(q,hx('7af4e8'));N.put(q&(N.X<118)&(N.Y<DECK-20),hx('ffffff'));N.outline(q)
    # 로켓: 배 부른 몸통, 빨간 코와 날개
    cx=30;body=(np.abs(N.X-cx)<=13.5*np.sqrt(np.clip(1-((N.Y-(DECK-50))/61.)**2,0,1))+1)&(N.Y>=DECK-112)&(N.Y<DECK-10);u=(N.X-cx)/14.;c=R(['8896aa','a8b4c4','c8d2dc','e4ecf0','f8fcfc','ffffff']);k=np.select([u<-.62,u<-.1,u<.36,u<.72],[3,5,4,2],0);N.put(body,c[k]);nose=body&(N.Y<DECK-82);N.put(nose,R('roof')[np.select([u<-.4,u<.1,u<.5],[3,4,3],2)]);
    for y in(DECK-82,DECK-34):q=body&(N.Y>=y)&(N.Y<y+3);N.put(q,hx('465060'));N.put(q&(N.Y==y),hx('b8c4d0'))
    N.put(body&(N.Y>=DECK-31)&(N.Y<DECK-24),hx('e05a3a'));N.outline(body);
    for y,q in((DECK-64,7),(DECK-44,4.6)):o=N.disc(cx,y,q);N.put(o,hx('ffd35a'));N.outline(o);g=N.disc(cx,y,q-2);N.put(g,hx('2a6ac0'));N.put(g&(N.X+N.Y<cx+y-1),hx('8adcff'));N.outline(g)
    for s_ in(-1,1):f=N.poly([(cx+s_*11,DECK-46),(cx+s_*24,DECK-24),(cx+s_*25,DECK),(cx+s_*17,DECK-6),(cx+s_*9,DECK-14)]);N.put(f,hx('d4502a'));N.put(f&((N.X-cx)*s_<15),hx('f27a3c'));N.outline(f)
    f=N.rect(cx-2,DECK-36,cx+3,DECK-2);N.put(f,hx('f27a3c'));N.put(N.rect(cx+1,DECK-36,cx+3,DECK-2),hx('a0301a'));N.outline(f);nz=N.poly([(cx-8,DECK-11),(cx+9,DECK-11),(cx+11,DECK-4),(cx-10,DECK-4)]);N.put(nz,hx('58667e'));N.put(nz&(N.X<cx-2),hx('8896aa'));N.outline(nz);N.line_(cx,DECK-110,cx,DECK-118,hx('b8c4d0'),1);N.dots([(cx,DECK-119)],'ff5a4a',1,2)
    for i in range(6):q=N.rect(48+i,DECK-6-i*6,0,0)
    cr=N.rect(-2,DECK-13,9,DECK);N.put(cr,hx('4a9a8a'));N.put(cr&(N.Y<DECK-11),hx('9ae0c8'));N.put(N.rect(-2,DECK-7,9,DECK-5),hx('ffd23a'));N.outline(cr)
    # 물속: 거의 비어 있고 바닥 끝에 수정과 운석
    G=Layer(W,H,5);wl=G.poly([(-2,590),(20,596),(28,622),(22,650),(36,672),(30,700),(48,752),(-2,752)]);wr=G.poly([(310,560),(292,572),(286,600),(294,630),(276,652),(280,690),(262,752),(310,752)]);G.stones(wl|wr,ROCK,(15,12),7)
    for x,y,h,w,l,r_ in((26,614,26,9,.2,CR),(22,598,18,7,.05,CP),(36,676,30,10,.22,CP),(290,594,26,9,-.24,CP),(280,656,34,11,-.18,CR),(296,566,18,7,-.1,CR)):G.crystal(x,y,w,h,l,r_)
    for x,y,a,b_ in((78,748,30,16),(150,752,26,14),(220,748,28,16)):G.boulder(x,y,a,b_,ROCK,x)
    R_=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None];land=(P.on|M.on|F.on|N.on)&(R_<HZ);sky=(R_<HZ)&~land;sea=(R_>=HZ)&(R_<WL)&~N.on
    rel=np.zeros((H,W));r=np.random.default_rng(3)
    for _ in range(210):y=int(r.integers(HZ+2,WL));w=int(r.integers(5,24));x=int(r.integers(-6,W));rel[y,max(0,x):x+w]=r.choice([-.14,.20,.12])
    S=dict(i=5,W=W,H=H,WL=WL,HZ=HZ,sky=sky,sky_h=HZ,sea=sea,rel=rel,SKY=SKY,SEA=SEA,DEEP=DEEP)
    fg=smooth(HZ-40,HZ,R_)
    pt=[('7a80c8','ffe4dc',1.0,.72),('d0d8ff','ffffff',1.06,.96),('b05090','ffd49a',1.06,1.02),('8a80e0','e8d8ff',.92,.96)]
    def lit(L0):
        def f_(t,f,L,c):
            if t in(DUSK,NIGHT):
                q=((L0.rgb[...,1]>200)&(L0.rgb[...,2]>180)&(L0.rgb[...,0]<200))|((L0.rgb[...,0]>240)&(L0.rgb[...,2]<150)&(L0.rgb[...,1]>200));f=np.where(q[...,None],mix(f,L0.rgb,.8),f)
            return f
        return f_
    def light(t,f,L,c):
        f=lit(N)(t,f,L,c)
        if t==DAY:return f
        d=np.hypot((c['C']-116)/54,(c['R']-DECK+18)/40);d2=np.hypot((c['C']-40)/60,(c['R']-DECK-4)/16)+.35;k=np.floor(np.clip((1.05-np.minimum(d,d2))*3,0,3)+c['bay']*.8)/3*(.4,0,.6,.9)[t];return mix(f,tone(N.rgb,'5a8a9a','c8fff4',1.05,.9),np.clip(k,0,1)[...,None])
    S['land']=[dict(rgb=P.rgb,m=P.on&(R_<HZ),tone=pt,fog=smooth(HZ-70,HZ,R_)*.9+.05,fogcol=['f4b4c4','a4ecff','ff8a78','5a2cae'],fogk=(.60,.50,.42,.34)),dict(rgb=F.rgb,m=F.on&~M.on&(R_<HZ),tone=TN,fog=.4+.6*fg,fogcol=['e8b0c8','a4e4ff','f07880','4a289c'],fogk=(.6,.5,.45,.45)),dict(rgb=M.rgb,m=M.on&(R_<HZ),tone=TN,fog=.3+.7*fg,fogcol=['e8b0c8','b4ecff','f07880','4a289c'],fogk=(.30,.16,.2,.2),light=lit(M)),dict(rgb=N.rgb,m=N.on&(R_<WL),tone=TN,light=light)]
    S['floor']=dict(rgb=G.rgb,m=G.on,tone=[('6a78b8','ccd0f0',.9,.8),('b8ccff','ffffff',1.,.95),('8a4c90','f0a8b8',.9,.9),('5460c0','a8a4ff',.84,1.)],drop=0,clear=700,span=200,k=.62)
    def on_sky(t,rgb,c):
        m=R_<HZ+1;stars(rgb,m,(150,70,190,420)[t],131+t,('7a88e0','b8d0ff','ffffff','ffd0f4'),fade=(.7,.55,.8,1.)[t]);glow(rgb,m,196,214,(112,118,116,108)[t],(110,116,114,106)[t],('ffe0f0','d8fbff','ffc0a0','8a7cff')[t],5)
        if t==NIGHT:
            for k,(y0,col) in enumerate(((176,'38e0c0'),(206,'8a5cff'))):yy=y0+14*np.sin(C*.035+k)+7*np.sin(C*.09+k*2);d=(R_-yy)/34;f=np.where(d>0,np.clip(1-d*2.4,0,1),np.clip(1+d*.9,0,1))*(.55+.45*np.sin(C*.31+k)*np.sin(C*.13));ks=np.floor(np.clip(f,0,1)*4+c['bay']*.8)/4;rgb[:]=np.where((m&(ks>0))[...,None],mix(rgb,hx(col),ks[...,None]*.42),rgb)
    S['on_sky']=on_sky
    def on_sea(t,rgb,c):
        glitter(rgb,sea,196,HZ,WL,('ffe8e4','ecffff','ffd090','b080ff')[t],160+t,2,(18,22),.5)
        # 잔교와 로켓이 물에 비친 모습
        for y in range(DECK+50,WL):
            u=(y-DECK-50)/(WL-DECK-50);src=int(DECK+48-(y-DECK-50)*1.1)
            for x in range(0,126):
                xs=int(x+2*np.sin(y*.8))
                if sea[y,x] and 0<=xs<W and N.on[src,xs] and (y%3!=0):rgb[y,x]=mix(rgb[y,x],tone(N.rgb[src,xs][None],*TN[t])[0],.30*(1-u))
    S['on_sea']=on_sea
    K=Layer(19,19,8);K.blob(K.disc(9,9,8.6),['6a72b8','8f98d8','b8c2f0','dbe2ff','f4f6ff','ffffff'],line=None,mx=20)   # 작은 달
    for x,y,q in((6,7,2.2),(12,6,1.5),(11,12,2.4),(6,13,1.4)):e=K.disc(x,y,q);K.rgb[e]=K.rgb[e]*.80
    for t in range(4):save(tone(K.rgb,*(('b0b0e0','ffe8e8',1,.8),('d8e8ff','ffffff',1.05,.8),('d090b0','ffe0b0',1,.9),('ffffff','ffffff',1,1))[t]),K.on,f'{out}/5_moon_{t}.png')
    return compose(S,out)
if __name__=='__main__':sheet(main(sys.argv[1]),sys.argv[1]+'/5.png')
