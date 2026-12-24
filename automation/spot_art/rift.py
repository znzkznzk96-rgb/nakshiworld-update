# 4번 균열 해협: 수정이 솟은 바다. 기울어진 등대 섬, 뒤집힌 채 뜬 산, 물속엔 거대한 뼈. 배는 등불 돛단배
import sys
from flat import *
W,H,WL,HZ,DECK=270,660,329,273,299
SKY=[[(0,'1c1e58'),(.3,'3a3a86'),(.58,'7c62b0'),(.8,'d68cc0'),(.93,'ffc0b4'),(1,'ffe6c6')],[(0,'2c3cb0'),(.35,'5a62dc'),(.65,'8c94f4'),(.86,'c4c4ff'),(1,'fbe6f8')],[(0,'1a1050'),(.3,'44187a'),(.58,'93247e'),(.8,'e23f6e'),(.93,'ff8a50'),(1,'ffd07a')],[(0,'06051e'),(.4,'150f48'),(.72,'2c1a70'),(.92,'5a2a96'),(1,'8a3cae')]]
SEA=[[(0,'ffc4b8'),(.16,'c884bc'),(.5,'6a5aa8'),(1,'403c86')],[(0,'d8c8ff'),(.15,'9c90f4'),(.5,'6660d4'),(1,'4842b0')],[(0,'ff9e5e'),(.16,'d64a78'),(.5,'7a2482'),(1,'3e186a')],[(0,'6a34a0'),(.2,'3a2080'),(.6,'22145c'),(1,'180e46')]]
DEEP=[[(0,'7a70c0'),(.1,'5a52a4'),(.4,'403a86'),(.75,'2c2866'),(1,'1f1c4e')],[(0,'7a78f0'),(.1,'5e5cdc'),(.4,'4442b8'),(.75,'302e92'),(1,'221e6c')],[(0,'9a3a92'),(.1,'6e2a86'),(.4,'4c1c72'),(.75,'341456'),(1,'240e40')],[(0,'38228a'),(.1,'2a1a70'),(.4,'1c1254'),(.75,'130c3e'),(1,'0d082e')]]
ROCK=['1a1238','30225a','4c3a82','7058ae','9c84d4','d0c0f4'];CR=['1c2a78','2c56b8','3c9ce0','6cdcf4','b4f8ff','ffffff'];CP=['3a1478','6a28b8','a84ce8','dc80fc','f8c0ff','ffffff']
TN=[('7078b8','ffd8d0',.98,.82),('dcdcff','ffffff',1.05,1.0),('8a4490','ffae78',1.04,1.),('5450b0','a898f0',.78,.92)]
def _add3(cls):
    def crystal(s,x,y,w,h,lean=0.,ramp=CR,line='120a2c'):
        """육각 수정: 면마다 밝기가 다르다"""
        c=R(ramp);tx,ty=x+lean*h,y-h;sh=y-h*.80;L=x-w/2+lean*(y-sh);Rr=x+w/2+lean*(y-sh);m1=s.poly([(x-w/2,y),(L,sh),(tx-w*.10,ty),(tx-w*.02,sh+w*.2),(x-w*.12,y)]);m2=s.poly([(x-w*.12,y),(tx-w*.02,sh+w*.2),(tx-w*.10,ty),(Rr-w*.24,sh),(x+w*.26,y)]);m3=s.poly([(x+w*.26,y),(Rr-w*.24,sh),(tx-w*.10,ty),(Rr,sh+w*.1),(x+w/2,y)])
        for m,k in((m1,4),(m2,3),(m3,1)):s.put(m,c[k])
        g=m2&((s.X-s.Y//2)%9==0);s.put(g,c[4]);s.put(m1&((s.X+s.Y//3)%7==0),c[5]);a=m1|m2|m3;s.put(a&(s.Y>y-h*.25),mixc(s.rgb,c[1],.35)[...]);s.outline(a,hx(line));return a
    setattr(cls,'crystal',crystal)
def mixc(rgb,c,t):return rgb+(c-rgb)*t
_add3(Layer)
def boat():
    """등불 돛단배 128x118칸. 갑판은 위에서 76칸, 물선은 약 107칸"""
    B=Layer(128,118,5);dk=76
    # 돛대와 접은 돛, 줄
    B.line_(24,8,2,70,hx('6a4a30'));B.line_(24,8,112,72,hx('6a4a30'));B.post(21,4,dk,6,'wood',seed=2,cap=True)
    sl=B.poly([(24,14),(24,58),(-2,64),(-2,30)]);B.put(sl,hx('b84ce0'));k=((B.X+B.Y*.35)%9);B.put(sl&(k<3),hx('dc80fc'));B.put(sl&(k>7),hx('7a2cb0'));B.put(sl&(np.hypot(B.X-10,B.Y-40)<6),hx('ffe08a'));B.outline(sl);bm=B.rect(-2,57,27,60);B.put(bm,hx('a0561f'));B.outline(bm)
    fl=B.poly([(26,4),(40,8),(26,12)]);B.put(fl,hx('ff6a5a'));B.outline(fl)
    # 선체: 앞이 높이 휘어 오른 배
    hull=B.poly([(-2,dk+2),(88,dk+2),(102,dk-4),(113,dk-14),(121,dk-24),(125,dk-23),(120,dk-6),(110,dk+16),(96,dk+30),(80,dk+38),(-2,dk+38)]);B.planks(-2,dk-26,128,118,'wood',h=7,seed=3,mask=hull,nails=False)
    st=hull&(B.Y>=dk+16)&(B.Y<dk+21);B.put(st,hx('e8e0f4'));B.put(st&(B.Y==dk+20),hx('9a8cc0'));lo=hull&(B.Y>=dk+27);B.put(lo,B.rgb*np.array([.62,.42,.86]));
    for x in range(8,92,16):q=B.disc(x,dk+12,2.6);B.put(q,hx('ffd35a'));B.outline(q)
    for x,y in((16,dk+24),(17,dk+27),(48,dk+23),(74,dk+25)):B.dots([(x,y),(x,y+2)],'7a3a1c',2,2)
    B.outline(hull);B.planks(-2,dk,90,dk+4,'plank',h=4,seed=8,nails=False)
    rl=B.tube([(88,dk+1),(103,dk-5),(114,dk-15),(122,dk-25)],[2.2,2.2,2.2,2.4]);B.put(rl,hx('f0ad4c'));B.outline(rl);hd=B.disc(122,dk-27,4.5);B.put(hd,hx('ffd35a'));B.put(hd&(B.X<121)&(B.Y<dk-28),hx('fff0b0'));B.outline(hd)
    # 뱃전 물건: 그물 더미, 상자, 등
    q=B.rect(-2,dk-14,13,dk);B.planks(-2,dk-14,13,dk,'oldwood',h=5,seed=4);n=B.disc(10,dk-3,11,7)&(B.Y<dk);B.put(n,hx('4a9a8a'));B.put(n&((B.X+B.Y)%4==0),hx('9ae0c8'));B.put(n&((B.X-B.Y)%4==0),hx('2a6a60'));B.outline(n)
    B.lantern(36,20,4,'ffc860');B.line_(25,16,37,16,hx('6b3418'),2);return B
def main(out):
    F=Layer(W,H,1);F.ridge([(60,252,.5,.5),(98,258,.5,.5),(24,246,.5,.4),(206,256,.5,.5)],HZ,['5a48a0','6c5ab4','8472c8','a494e0','ccc0f4'],3,.7)
    M=Layer(W,H,2);L=[]
    # 왼쪽 수정 무리
    for x,h,w,l,r_ in((6,54,16,-.10,CP),(30,34,11,.16,CP),(18,70,15,.04,CR),(44,22,8,.24,CR),(128,16,6,-.1,CP),(135,24,7,.06,CR),(142,14,5,.2,CP)):M.crystal(x,HZ+1,w,h,l,r_)
    # 기울어진 등대 섬
    isl=M.poly([(184,HZ+1),(192,262),(204,255),(222,250),(244,252),(258,259),(268,264),(274,HZ+1)]);M.stones(isl,ROCK,(11,8),4)
    ax,ay,an=226,252,.17;ca,sa=np.cos(an),np.sin(an);T=lambda u,v:(ax+u*ca+v*sa,ay-v*ca+u*sa)
    tw=M.poly([T(-9,-4),T(9,-4),T(6,58),T(-6,58)]);vv=(M.X-ax)*sa-(M.Y-ay)*ca;uu=(M.X-ax)*ca+(M.Y-ay)*sa;c=np.where(((vv//10)%2<1)[...,None],hx('f0ecff'),hx('d84a78'));M.put(tw,c*np.where(uu>3,.66,np.where(uu>-1,.88,1.))[...,None]);M.outline(tw)
    for u0,u1,v0,v1,col in((-9,9,58,61,'ffd35a'),(-5,5,61,71,'fff2b0'),(-7,7,71,73,'4c3a82')):q=M.poly([T(u0,v0),T(u1,v0),T(u1,v1),T(u0,v1)]);M.put(q,hx(col));M.outline(q)
    q=M.poly([T(-7,73),T(7,73),T(0,83)]);M.put(q,hx('d84a78'));M.put(q&(uu<-1),hx('ff8aa8'));M.outline(q)
    for v in(14,34):q=M.poly([T(-2,v),T(2,v),T(2,v+6),T(-2,v+6)]);M.put(q,hx('2a1a58'))
    for x,h,w,l,r_ in((252,30,10,.12,CR),(262,46,13,-.05,CP),(200,18,7,-.2,CP),(243,14,6,.2,CP)):M.crystal(x,264,w,h,l,r_)
    # 뒤집힌 채 떠 있는 산
    U=Layer(W,H,3);u=U.ridge([(50,96,.8,.8),(68,74,.95,1.0),(88,98,.8,.8)],118,['3a2a78','54409c','7a62c4','a48ce4','d8ccff'],9,.8);cut=U.on&(np.abs(U.X-68)<35);U.on&=cut
    up=np.flipud(U.rgb[40:118]);uo=np.flipud(U.on[40:118]);y0=112;x_=204
    hh,ww=uo.shape;dst=np.zeros((H,W),bool);dr=np.zeros((H,W,3));n_=W-x_;sx=slice(33,33+n_);dst[y0:y0+hh,x_:]=uo[:,sx];dr[y0:y0+hh,x_:]=up[:,sx];M.put(dst&~M.on,dr);M.outline(dst&~isl&(M.Y<y0+hh),hx('1a1238')) if 0 else None
    cp=M.rect(x_+8,y0-4,x_+106,y0+3);M.stones(M.poly([(x_-3,y0+3),(x_+6,y0-5),(x_+24,y0-8),(x_+48,y0-6),(x_+66,y0-7),(x_+76,y0+3)]),ROCK,(12,7),6)
    for x,h,w,l,r_ in((x_+18,14,6,-.1,CR),(x_+27,24,8,.08,CP),(x_+48,13,6,.15,CR)):M.crystal(x,y0-5,w,h,l,r_)
    # 물속: 거대한 뼈와 수정, 낮은 바닥
    G=Layer(W,H,4);y0=620;m=G.Y>=y0+5*np.sin(G.X*.04)+2*np.sin(G.X*.11);c=R(['3a2a78','54409c','6c58b4','8a78cc','b0a0e4','dcd0ff']);d=G.Y-y0;G.put(m,c[np.select([(((G.Y+4*np.sin(G.X*.09))%10)<2)&(np.sin(G.X*.21+G.Y*1.7)>.1),d<14],[4,3],2)]);G.outline(m,hx('1a1238'))
    bone=['5a5490','8a84bc','b8b4dc','dcdaf2','f4f2ff','ffffff']
    for i in range(6):   # 갈비뼈
        x=150+i*17;h=[34,48,56,56,46,32][i];r_=G.tube([(x+8,632),(x+2,632-h*.5),(x+5,632-h*.85),(x+15,632-h)],[2.6,2.8,2.4,1.4]);G.blob(r_,bone,mx=6)
    sp=G.tube([(142,630),(190,624),(246,628)],[3,4,3]);G.blob(sp,bone,mx=7)
    for i in range(9):q=G.disc(148+i*12,626+2*np.sin(i),4,5);G.blob(q,bone,mx=7)
    sk=G.poly([(98,632),(102,624),(118,618),(126,607),(138,606),(146,615),(145,632)]);G.blob(sk,bone,mx=14);G.put(G.disc(133,616,4,4.5),hx('1a1238'));G.put(G.disc(107,624,1.8,1.6),hx('1a1238'))
    for i in range(8):G.put(G.rect(101+i*4,632,103+i*4,636),hx('f4f2ff'))
    wl=G.poly([(-2,470),(8,480),(6,510),(16,530),(12,556),(22,580),(30,610),(26,634),(-2,634)]);wr=G.poly([(272,500),(262,512),(266,540),(252,566),(258,590),(248,612),(252,634),(272,634)]);G.stones(wl|wr,ROCK,(15,12),8)
    for x,y,h,w,l,r_ in((14,532,26,9,.25,CR),(8,484,20,8,.3,CP),(26,584,24,9,.3,CP),(34,628,34,11,.12,CR),(46,630,20,8,.3,CP),(256,568,26,9,-.3,CP),(262,514,18,7,-.35,CR),(246,628,30,10,-.2,CR),(92,630,16,6,-.1,CR),(98,631,24,8,.1,CP)):G.crystal(x,y,w,h,l,r_)
    land=F.on|M.on;sky=(R_:=np.arange(H)[:,None]*np.ones((1,W)))<HZ;sky=sky&~land;C=np.ones((H,1))*np.arange(W)[None];sea=(R_>=HZ)&(R_<WL)
    rel=np.zeros((H,W));r=np.random.default_rng(3)
    for _ in range(210):y=int(r.integers(HZ+1,WL));w=int(r.integers(5,24));x=int(r.integers(-6,W));rel[y,max(0,x):x+w]=r.choice([-.16,.22,.14])
    S=dict(i=3,W=W,H=H,WL=WL,HZ=HZ,sky=sky,sky_h=HZ,sea=sea,rel=rel,SKY=SKY,SEA=SEA,DEEP=DEEP,LINE=['ffdce8','eee2ff','ffb88c','a070f0'])
    def gl(t,f,Lx,c):   # 수정은 밤에 빛나고 등대는 저녁부터 켜진다
        if t in(DUSK,NIGHT):
            q=(M.rgb@LW>150)&(M.rgb[...,2]>200);f=np.where(q[...,None],mix(f,M.rgb,(.35,.75)[t==NIGHT]),f);v=(vv>=62)&(vv<70)&(np.abs(uu)<4)&M.on;f[v]=hx('fff6c0')
        return f
    S['land']=[dict(rgb=F.rgb,m=F.on&~M.on&(R_<HZ),tone=TN,fog=smooth(HZ-34,HZ,R_)*.6+.4,fogcol=['f0b0c0','cdc8ff','f0586a','5a2c98'],fogk=(.6,.45,.5,.5)),dict(rgb=M.rgb,m=M.on&(R_<HZ),tone=TN,fog=.5+.5*smooth(HZ-60,HZ,R_),fogcol=['f0b0c0','dcd4ff','f0586a','5a2c98'],fogk=(.24,.12,.18,.22),light=gl)]
    S['floor']=dict(rgb=G.rgb,m=G.on,tone=[('6a70c0','dcc0ec',.92,.8),('c0c0ff','ffffff',1.0,.95),('9a5098','ffb0b0',.94,.9),('5c58c0','b4a0ff',.86,1.)],drop=0,clear=648,span=260,k=.66,k0=.04)
    def on_sky(t,rgb,c):
        m=c['R']<HZ+1
        if t==NIGHT:stars(rgb,m,300,91,('7a6ad8','c0b0ff','ffffff','ffc8f0'))
        if t in(DAWN,DUSK):stars(rgb,c['R']<120,70,92,('9a8ad8','d8c8ff','ffffff','ffe0f0'),fade=.6)
        sx=160;g=[(100,60,'ffe8d8',5),(120,70,'ffffff',5),(130,90,'ffd890',7),(90,44,'d070f0',4)][t];glow(rgb,m,sx,HZ,g[0],g[1],g[2],g[3]);d=np.hypot(c['C']-sx,c['R']-HZ)<(11,13,15,9)[t];rgb[d&m]=hx(('fff4dc','ffffff','fff0b0','f0a0ff')[t])
        cc=[('ffd8dc','c08cc0','7a64a8'),('ffffff','dcd4ff','b0a4f8'),('ffb070','c23c78','6a1c70'),('8a5cd0','4a2c92','2c1a66')][t]
        for i,(x,y,w,h) in enumerate(((92,240,60,5),(170,236,54,5))):cloud(rgb,m,x,y,w,h,cc,100+i,.9)
    S['on_sky']=on_sky
    S['on_sea']=lambda t,rgb,c:glitter(rgb,sea,160,HZ,WL,('fff0dc','ffffff','ffe090','d888ff')[t],20+t,2,(4,15),.7)
    B=boat();bt=[('7078b8','ffd8c8',.96,.88),('f4f0ff','ffffff',1.04,1.04),('7a4a98','ffb070',1.04,1.),('4c50aa','a098ec',.74,.85)]
    for t in range(4):
        f=tone(B.rgb,*bt[t]);wm=tone(B.rgb,'b8743c','ffe2a0',1.08,1.05);d=np.hypot((B.X-36)/56,(B.Y-30)/50);d2=np.hypot((B.X-50)/60,(B.Y-76)/20)+.3;k=np.floor(np.clip((1.1-np.minimum(d,d2))*3,0,3)+B.bay*.8)/3*(.5,0,.75,1.)[t];save(mix(f,wm,np.clip(k,0,1)[...,None]),B.on,f'{out}/3_boat_{t}.png')
    c=Image.open(ART+'rift/cloud_bank.png').convert('RGBA');ca=np.asarray(c).astype(float);cl=ca[...,:3]@LW;am=ca[...,3]>110;lo,hi=np.percentile(cl[am],[6,97])   # 구름층: 밝기 단계만 찍고 색은 게임에서 입힌다
    for i,w in enumerate((182,155,150,162)):
        h=round(w*c.height/c.width);sm=np.asarray(Image.fromarray(np.clip((cl-lo)/(hi-lo)*255,0,255).astype('uint8')).resize((w,h),Image.BOX)).astype(float)/255;v=np.floor(np.clip(sm,0,.999)*5+bayer(h,w)*.35)/5;save(np.repeat(np.clip(v,0,1)[...,None]*255,3,2),cover(am,w,h),f'{out}/3_bank_{i}.png')
    for i,(n,s_) in enumerate(((32,3),(21,4),(27,6),(18,9))):   # 떠다니는 수정 바위
        K=Layer(n,n,s_);K.boulder(n/2,n*.56,n*.38,n*.34,ROCK,s_);K.crystal(n*.42,n*.42,n*.24,n*.38,-.1,(CR,CP)[i%2]);K.crystal(n*.64,n*.46,n*.18,n*.26,.2,(CP,CR)[i%2]);save(K.rgb,K.on,f'{out}/3_rock_{i}.png')
    return compose(S,out)
if __name__=='__main__':
    o=main(sys.argv[1]);b=[]
    for t,a in enumerate(o):
        im=Image.fromarray(np.clip(a,0,255).astype('uint8')).convert('RGBA');im.alpha_composite(Image.open(f'{sys.argv[1]}/3_boat_{t}.png'),(0,299-76));b.append(np.asarray(im.convert('RGB')))
    sheet(b,sys.argv[1]+'/3.png')
