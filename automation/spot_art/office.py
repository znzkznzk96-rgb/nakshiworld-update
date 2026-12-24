# 5번 심해 사무실: 정면에서 본 물 찬 사무실. 큰 창 너머가 깊은 바다라 창밖 색과 형광등으로 시간대를 나타낸다
import sys
from flat import *
W,H,WL,HZ,DECK=310,754,431,346,349
WIN=(150,196,300,306)   # 창 안쪽
SEA=[[(0,'8fb8b4'),(.2,'5a94a0'),(.6,'356c80'),(1,'275468')],[(0,'4e9f80'),(.2,'1c8070'),(.6,'10696a'),(1,'0b565c')],[(0,'c8743c'),(.2,'8a4a48'),(.6,'573650'),(1,'3e2a48')],[(0,'2c4a64'),(.2,'183650'),(.6,'0f2840'),(1,'0a1e34')]]
DEEP=[[(0,'3c7488'),(.2,'2c5c72'),(.6,'1c4056'),(1,'122c40')],[(0,'0e6a66'),(.2,'0a5a5a'),(.6,'06454a'),(1,'033036')],[(0,'5a3850'),(.2,'442c48'),(.6,'2c1f38'),(1,'1c1428')],[(0,'12304a'),(.2,'0d243c'),(.6,'08182c'),(1,'050f20')]]
VIEW=[[(0,'b8c4dc'),(.3,'6c94c0'),(.7,'34608e'),(1,'1c3c62')],[(0,'9cf4f0'),(.3,'34b8dc'),(.7,'0c78bc'),(1,'064a88')],[(0,'ffb878'),(.3,'d86a78'),(.7,'6c3478'),(1,'341c50')],[(0,'1c3c78'),(.3,'102450'),(.7,'081638'),(1,'040a20')]]
TN=[('5a7088','dcecdc',.88,.50),('ffffff','fffdf4',1.03,1.04),('70303c','ff9c54',.94,.98),('30497a','7098c4',.80,.58)]
WALL=['7a5a14','a88018','d0a21e','ecc22c','fadc5a','fff0a0'];PANEL=['4a3414','6c4e1c','8f6a24','b08634','cca858','e6cc8c']
LAMPS=[(176,166,56),(262,166,40),(70,166,44)]
def main(out):
    A=Layer(W,H,1);c=R(WALL);r=np.random.default_rng(3)
    # 벽지: 세로 줄무늬와 얼룩
    w=A.rect(0,0,W,HZ);k=np.where((A.X%14)<2,2,np.where((A.X%14)<8,3,4));k=np.where(((A.X%14)==11)&((A.Y%11)<3),2,k);st=np.zeros((H,W))
    for _ in range(26):x,y,a,b=r.uniform(0,W),r.uniform(100,HZ),r.uniform(6,24),r.uniform(5,30);st=np.maximum(st,1-np.hypot((A.X-x)/a,(A.Y-y)/b))
    for _ in range(15):x=int(r.uniform(0,W));L_=int(r.uniform(20,90));y=int(r.uniform(150,250));st[y:y+L_,x:x+int(r.integers(1,3))]=.7
    k=k-(st+(A.bay-.5)*.5>.42)-(st+(A.bay-.5)*.4>.78);A.put(w,c[np.clip(k,0,5)])
    dd=A.rect(0,300,W,HZ);A.planks(0,300,W,HZ,PANEL,h=16,vertical=True,seed=3,nails=False,line=None);tr=A.rect(0,297,W,302);A.put(tr,R(PANEL)[4]);A.put(A.rect(0,301,W,302),R(PANEL)[0]);A.put(A.rect(0,297,W,298),R(PANEL)[5])
    # 천장 판
    ce=A.rect(0,0,W,156);k=np.where((A.X%34<1)|(A.Y%18<1),0,np.where((A.X%34<2)|(A.Y%18<2),4,np.where((np.sin(A.X*7.1+A.Y*3.7)*999%1)>.93,2,3)));cc=R(['5a4a1e','8a7430','a89040','c4ac56','d8c478','eee0a8']);A.put(ce,cc[k]);A.put(A.rect(0,154,W,158),R(PANEL)[1]);A.put(A.rect(0,157,W,158),hx('2a1c0a'))
    # 창틀과 블라인드 (창밖은 시간대별로 칠한다)
    x0,y0,x1,y1=WIN;fr=A.rect(x0-6,y0-6,x1+20,y1+7);A.put(fr,hx('8896aa'));A.put(A.rect(x0-6,y0-6,x1+20,y0-4),hx('d8e0ea'));A.put(A.rect(x0-6,y1+4,x1+20,y1+7),hx('58667e'));A.outline(fr);win=A.rect(x0,y0,x1+20,y1);A.put(win,hx('0c78bc'));bar=win&((np.abs(A.X-198)<2)|(np.abs(A.X-249)<2)|(np.abs(A.Y-250)<1.5));win&=~bar;A.put(bar,hx('8896aa'));A.outline(bar&(A.X%99999>=0)) if 0 else None
    sill=A.rect(x0-10,y1+5,W,y1+10);A.put(sill,hx('c4ccd8'));A.put(A.rect(x0-10,y1+9,W,y1+10),hx('465060'));A.outline(sill)
    bl=A.rect(x0-2,y0-3,x1+20,y0+17);A.put(bl,np.where(((A.Y-y0)%4<2)[...,None],hx('f0e8c8'),hx('b0a478')));A.outline(bl);win&=~bl;
    for x in(160,210,262):A.line_(x,y0+17,x,y0+30,hx('d8d0a8'))
    bf=Layer(W,H,2)   # 창턱 물건
    # 문, 비상구, 시계, 벽보
    d=A.rect(112,240,140,HZ);A.planks(112,240,140,HZ,'wood',h=14,vertical=True,seed=4,nails=False);A.outline(d);A.put(A.rect(118,250,134,272),hx('cfe8e0'));A.put(A.rect(118,250,120,272),hx('ffffff'));A.outline(A.rect(118,250,134,272));A.put(A.rect(134,292,137,296),hx('ffd35a'));fr=A.rect(109,237,143,240);A.put(fr,hx('8f6a24'));A.outline(fr)
    e=A.rect(114,222,139,233);A.put(e,hx('1c8a4c'));A.outline(e);A.dots([(118,225),(119,225),(118,227),(117,228),(119,228),(116,230),(120,230)],'f0fff0');A.put(A.rect(123,226,134,228),hx('f0fff0'));A.put(A.rect(123,229,131,230),hx('f0fff0'))
    ck=A.disc(126,196,11);A.put(ck,hx('f8f4e4'));A.put(ck&~A.disc(125,195,10),hx('c0b48c'));A.outline(ck);A.line_(126,196,126,189,INK);A.line_(126,196,131,198,INK);A.dots([(126,187),(126,205),(117,196),(135,196)],'8a2a1c')
    for x,y,w_,h_,col in((34,196,22,28,'e8f0f4'),(60,204,16,20,'ffd88a'),(82,194,22,16,'cfe0f0'),(84,214,18,22,'f4c0b0')):q=A.rect(x,y,x+w_,y+h_);A.put(q,hx(col));A.outline(q);[A.put(A.rect(x+3,y+4+j*4,x+w_-3-(j%3)*3,y+5+j*4),hx('5a6478')) for j in range((h_-5)//4)];A.dots([(x+w_//2,y+1)],'e03a2c',2,2)
    ac=A.rect(160,161,206,181) if 0 else None
    # 전등: 줄에 매단 형광등
    LM=[]
    for x,y,w_ in LAMPS:
        for q in(x+8,x+w_-9):A.line_(q,158,q,y+1,INK)
        g=A.rect(x,y,x+w_,y+4);A.put(g,hx('c4ccd8'));A.outline(g);t=A.rect(x+2,y+4,x+w_-2,y+8);A.put(t,hx('fffbe0'));A.outline(A.rect(x+1,y+3,x+w_-1,y+9));A.put(t,hx('fffbe0'));LM.append((x+w_/2,y+6,w_/2,t))
    # 물에 잠긴 칸막이 책상들과 모니터
    M=Layer(W,H,4);scr=np.zeros((H,W),bool)
    for x,w_,y in((154,64,330),(236,70,326)):
        p=M.rect(x,y,x+w_,y+28);M.put(p,hx('7a8a9c'));M.put(p&((M.X+M.Y)%3==0),hx('8c9cae'));M.put(M.rect(x,y,x+w_,y+3),hx('c4ccd8'));M.outline(p)
        for i,q in enumerate((x+8,x+w_-28)):
            m=M.rect(q,y-17,q+20,y-3);M.put(m,hx('d8d0b8'));M.put(M.rect(q+14,y-17,q+20,y-3),hx('b0a68c'));M.outline(m);s_=M.rect(q+2,y-15,q+14,y-6);M.put(s_,hx('103a34'));scr|=s_;M.put(M.rect(q+6,y-3,q+13,y),hx('8a8068'))
            for j in range(3):M.put(M.rect(q+3,y-13+j*2,q+6+(j*3+i*2)%7,y-12+j*2),hx('5cf0b0'))
        for j in range(3):M.put(M.rect(x+34+j*4 if w_<66 else x+36+j*4,y-3-j,x+38+j*4,y),hx(('e8f0f4','f4c0b0','cfe0f0')[j]))
    pl=M.poly([(222,346),(224,334),(234,334),(236,346)]);M.put(pl,hx('d4502a'));M.outline(pl);M.foliage(229,322,9,9,'leaf',4,11,(3,5))
    # 앞: 서류함 뗏목, 책상, 책장
    N=Layer(W,H,3);N.planks(-2,196,44,DECK,'wood',h=9,seed=3,nails=False);bk=R(['20304a','8a2c28','c8923a','2a6a5c','d8d0b8','5a3a7a','b85a34','3a6a9c'])
    for j,y in enumerate((203,238,273,308)):
        s_=N.rect(2,y,40,y+30);N.put(s_,hx('2a140c'));x=3;i=0
        while x<38:
            w_=int(r.integers(3,6));h_=int(r.integers(18,28));lean=(i%7==5);col=bk[int(r.integers(0,8))];q=N.rect(x,y+30-h_,min(39,x+w_),y+30);N.put(q,col);N.put(N.rect(x,y+30-h_,x+1,y+30),np.minimum(255,col*1.35));N.put(N.rect(x,y+34-h_,min(39,x+w_),y+35-h_),np.minimum(255,col*1.6));N.outline(q);x+=w_;i+=1
        sh=N.rect(-2,y+30,44,y+35);N.put(sh,hx('cf7f2c'));N.put(N.rect(-2,y+33,44,y+35),hx('6b3418'));N.outline(sh)
    N.outline(N.rect(-2,196,44,DECK));q=N.rect(4,184,26,196);N.planks(4,184,26,196,'oldwood',h=6,seed=5);q=N.rect(28,188,42,196);N.put(q,hx('e8f0f4'));N.outline(q)
    # 책상 상판과 서랍
    top=N.rect(-2,DECK,136,DECK+7);N.planks(-2,DECK,136,DECK+7,'plank',h=7,seed=6,nails=False);N.planks(-2,DECK+7,132,DECK+13,'wood',h=6,seed=7,nails=False)
    for x in(2,92):
        cab=N.rect(x,DECK+13,x+38,DECK+70);N.planks(x,DECK+13,x+38,DECK+70,'wood',h=19,seed=x,nails=False)
        for j in range(3):q=N.rect(x+3,DECK+16+j*18,x+35,DECK+31+j*18);N.put(q,hx('b8641f'));N.put(N.rect(x+3,DECK+16+j*18,x+35,DECK+17+j*18),hx('f0ad4c'));N.put(q&((N.X*3+N.Y*7)%23==0),hx('8a4418'));N.outline(q);h_=N.rect(x+14,DECK+22+j*18,x+25,DECK+25+j*18);N.put(h_,hx('ffe9b0'));N.outline(h_)
        N.outline(cab)
    dk=N.rect(40,DECK+13,92,DECK+70);N.put(dk,hx('2a1410'));N.put(dk&(N.Y>DECK+44),hx('3e2018'));ch=N.rect(52,DECK+38,80,DECK+44);N.put(ch,hx('3a4c68'));N.outline(ch);N.put(N.rect(64,DECK+44,68,DECK+64),hx('58667e'))
    fl=N.poly([(-2,DECK+68),(136,DECK+68),(146,DECK+74),(142,DECK+82),(-2,DECK+82)]);N.stones(fl,['4a3a1c','7a6230','a08444','c4a65c','e0c880','f4e4ac'],(18,9),6)
    mug=N.rect(112,DECK-9,120,DECK);N.put(mug,hx('f8fcfc'));N.put(N.rect(117,DECK-9,120,DECK),hx('a8b6c2'));N.outline(mug);N.outline(N.rect(119,DECK-7,123,DECK-3));N.put(N.rect(113,DECK-6,116,DECK-3),hx('e05a4a'));pp=N.poly([(122,DECK),(124,DECK-3),(134,DECK-3),(135,DECK)]);N.put(pp,hx('f4f0e0'));N.outline(pp)
    # 물 위에 떠다니는 것들
    O=Layer(W,H,6)
    for x,y,k_ in((176,372,0),(258,388,1),(214,404,2),(286,364,3)):
        if k_==0:q=O.poly([(x-9,y),(x-5,y-4),(x+8,y-5),(x+10,y-1)]);O.put(q,hx('f4f0e0'));O.outline(q);O.line_(x-4,y-2,x+5,y-3,hx('8a90a0'))
        if k_==1:q=O.disc(x,y-5,7,6)&(O.Y<y);O.put(q,hx('ffd23a'));h_=O.disc(x-5,y-11,4.4);O.put(h_,hx('ffd23a'));O.outline(q|h_);O.put(O.rect(x-11,y-11,x-8,y-9),hx('f27a3c'));O.dots([(x-6,y-12)],'1a1014');O.put(O.rect(x,y-7,x+4,y-5),hx('e0a81c'))
        if k_==2:q=O.poly([(x-13,y),(x-12,y-10),(x+11,y-10),(x+12,y)]);O.put(q,hx('c89458'));O.put(O.rect(x-2,y-10,x+2,y),hx('e8c890'));O.outline(q);O.put(O.rect(x+4,y-6,x+9,y-4),hx('7c4420'))
        if k_==3:q=O.disc(x,y-3,8,3.4);O.put(q,hx('3a4c68'));O.outline(q);O.line_(x,y-6,x,y-13,hx('58667e'),1);b=O.rect(x-6,y-24,x+7,y-13);O.put(b,hx('4a5e80'));O.outline(b)
    R_=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None];near=N.on&(R_<WL+14);sea=(R_>=HZ)&(R_<WL)&~near&~M.on
    # 창밖 바다 풍경
    V=Layer(W,H,7);V.ridge([(170,286,.5,.5),(232,276,.45,.5),(286,288,.5,.5)],y1,['0e3a5e','165a80','20789a','3a9ab4','6cc4cc'],5,.6)
    for x in(158,186,226,270,292):V.vines(x,x+7,y1-46,(40,46),'teal',x,5)
    for i in range(16):x,y=r.uniform(156,304),r.uniform(222,276);V.dots([(x,y),(x+1,y),(x+2,y)],'cfeef0');V.dots([(x+3,y-1),(x+3,y+1)],'cfeef0')
    LL=np.zeros((H,W))
    for cx,cy,h_,_ in LM:LL+=np.exp(-(((C-cx)/(h_*1.9))**2+((R_-cy)/64)**2*np.where(R_<cy,3.,1.)))
    rel=np.zeros((H,W))
    for _ in range(150):y=int(r.integers(HZ+1,WL));w_=int(r.integers(6,26));x=int(r.integers(110,W));rel[y,x:x+w_]=r.choice([-.16,.20,.12])
    rel[HZ:HZ+3]=-.3
    S=dict(i=4,W=W,H=H,WL=WL,HZ=HZ,sky=np.zeros((H,W),bool),sky_h=HZ,sea=sea,rel=rel,keep=near,SKY=[[(0,'000000'),(1,'000000')]]*4,SEA=SEA,DEEP=DEEP)
    def mk(rgb,keep_w=False):
        def light(t,f,L,c):
            if t!=DAY:
                full=tone(rgb,('8aa8a8','ffffff','b04a38','a8803c')[t],('f4fff4','ffffff','ffc478','ffe8a4')[t],1.02,(.7,1,1.05,1.)[t]);kk=np.floor(np.clip(LL,0,1)*4+c['bay']*.8)/4*(.8,0,.85,.95)[t];f=mix(f,full,np.clip(kk,0,1)[...,None])
            for _,_,_,tb in LM:f=np.where((tb&(L.get('id')=='wall'))[...,None],hx(('f0fffa','fffbe0','ffd89a','fff6cc')[t]),f)
            if L.get('id')=='wall':
                u=(R_-y0)/(y1-y0);v=bands(VIEW[t],np.clip(u+.04*np.sin(C*.05),0,1),9,.5);vv=np.where(V.on[...,None],mix(v,tone(V.rgb,*(('5a78a8','c8d8e8',.8,.6),('ffffff','ffffff',1,1),('70387c','ffa080',.8,.7),('1c3c70','4a80b8',.5,.7))[t]),.75),v)
                for i in range(5):b=((C-156-i*33+(R_-y0)*.42)%165<9)&(R_<y0+76);vv=np.where(b[...,None],mix(vv,hx(('d8e8f0','dffcff','ffd0a0','5a88c8')[t]),.20),vv)
                gl=(((C+R_*.9)%97)<5);vv=np.where(gl[...,None],mix(vv,hx('ffffff'),.12),vv);f=np.where(win[...,None],vv,f);ex=e&(f@LW>0)
                if t==NIGHT:f=np.where(e[...,None],tone(rgb,'ffffff','ffffff',1.05,1.1),f)
            if L.get('id')=='desk' and t in(DUSK,NIGHT,DAWN):f=np.where(scr[...,None],np.maximum(f,M.rgb*1.05),f)
            return f
        return light
    S['land']=[dict(rgb=A.rgb,m=R_<HZ,tone=TN,light=mk(A.rgb),id='wall'),dict(rgb=M.rgb,m=M.on&(R_<HZ+10),tone=TN,light=mk(M.rgb),id='desk'),dict(rgb=N.rgb,m=near,tone=TN,light=mk(N.rgb))]
    def on_sea(t,rgb,c):   # 창과 등이 물에 비친 띠, 떠다니는 물건
        for y in range(HZ+2,WL):
            u=(y-HZ)/(WL-HZ)
            for x in range(152,304):
                if sea[y,x] and ((x*7+y*13)%11)<7*(1-u) and (np.sin(y*.9+x*.05)>-.2):rgb[y,x]=mix(rgb[y,x],hx(('a8c8e0','7ce8e8','f08a70','2c5088')[t]),.34*(1-u))
        f=tone(O.rgb,*TN[t]);m=O.on&sea;rgb[m]=f[m];sh=shift(O.on,3,False)&sea&~O.on;rgb[sh]=rgb[sh]*.72
    S['on_sea']=on_sea
    # 형광등이 물에 비친 자리(빨강=세기, 초록=물). 게임의 LampGlow가 일렁이게 그린다
    g=np.zeros((437,414,3));yy,xx=np.mgrid[0:437,0:414];dx=((xx+390)*W/804).astype(int).clip(0,W-1);dy=((yy+680)*H/1956).astype(int).clip(0,H-1);wt=sea&~O.on;g[...,1]=wt[dy,dx]*255.;v=np.zeros((437,414))
    for cx,cy,h_,_ in LM[:2]:v+=np.exp(-((dx-cx)/(h_*.62))**2)
    g[...,0]=np.clip(v,0,1)*(.45+.55*smooth(HZ,WL,dy))*wt[dy,dx]*255.;Image.fromarray(g.clip(0,255).astype('uint8')).save(f'{out}/4_glow.png')
    return compose(S,out)
if __name__=='__main__':sheet(main(sys.argv[1]),sys.argv[1]+'/4.png')
