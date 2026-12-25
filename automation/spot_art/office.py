# 5번 심해 사무실: 물 찬 사무실을 정면에서 본다. 큰 창 너머는 깊은 바다. 시간대는 창밖 색과 형광등으로 나타낸다
from tilework import *
from scene import *
W,H,HZ,WL,DECK=620,1508,692,862,698
ZF=1000.
PANES=[(300,426,92,70),(400,426,94,70),(502,426,120,70),(300,504,92,108),(400,504,94,108),(502,504,120,108)]
LAMPS=[(352,332,112),(524,332,80),(140,332,88)]
VIEW=[[(392,'c0d0e4'),(470,'7ca4cc'),(550,'4478a4'),(612,'2a5478')],[(392,'a8f6f0'),(460,'48c8e0'),(540,'1488c4'),(612,'0a5c98')],[(392,'ffc484'),(460,'e4788a'),(540,'84407e'),(612,'44245c')],[(392,'2c5494'),(460,'183466'),(540,'0c1e44'),(612,'071230')]]
def seaview(g,r,t):
    """창밖 바다"""
    ys=[a for a,_ in VIEW[t]];cs=np.array([C(c) for _,c in VIEW[t]]);v=np.stack([np.interp(r.Y,ys,cs[:,i]) for i in range(3)],-1);lit,sh=(('d8e8f4','3a6484'),('d8fff8','0a4a80'),('ffdca8','3a1e50'),('7ab0ec','050f28'))[t]
    for i,(x0,w) in enumerate(((330,16),(372,8),(430,22),(500,10),(556,24),(600,9))):b=np.exp(-((r.X-x0-(r.Y-392)*-.42)/w)**2)*np.clip(1-(r.Y-392)/190,0,1);b=np.floor(b*4+(fbm(r.X,r.Y,3,8,i,2)-.5))/4;v=v+(C(lit)-v)*np.clip(b,0,1)[...,None]*.34
    for k,(y0,am,f,sd) in enumerate(((566,26,.60,5),(584,20,.34,6),(600,14,.08,7))):
        top_=y0-am*(fbm(r.X,r.X*0,34,1,sd,4)-.5)*2.4;m=r.Y>top_;c=C(sh)*(1-f)+v*f;hl=(r.Y<top_+2.4)&(fbm(r.X,r.Y,7,3,sd+9,2)>.46);tx=(fbm(r.X,r.Y,9,5,sd+20,3)>.55);c=c*(1+.16*tx)[...,None];c=np.where(hl[...,None],c*.6+C(lit)*.4*(1-f*.5),c);v=np.where(m[...,None],c,v)
    R_=np.random.default_rng(11)
    for x,h,a in ((312,92,1.),(322,64,.8),(384,104,.9),(446,80,1.),(456,112,.9),(486,58,.8),(530,96,1.),(590,118,.9),(604,74,1.)):   # 해초
        c=x+np.sin(r.Y*.075+x)*3.6;m=(np.abs(r.X-c)<1.5)&(r.Y>612-h);q=(np.abs(np.abs(r.X-c-2.2*np.sign(np.sin(r.Y*.62+x)))-1.2)<1.5)&(r.Y>612-h)&(np.sin(r.Y*.62+x)*np.sin(r.Y*.62+x)>.35);v=np.where((m|q)[...,None],v*.35+C(('5a8a84','1c8a70','7a4a50','0e3a4c')[t])*.65,v)
    for i in range(34):   # 물고기 떼
        cx,cy=(344,452) if i<14 else (548,474) if i<26 else (440,540);x,y=cx+R_.normal(0,17),cy+R_.normal(0,8);k=1. if i%4 else 1.5;m=(((r.X-x)/(3.*k))**2+((r.Y-y)/(1.15*k))**2<1)|((r.X>x+2.4*k)&(r.X<x+4.8*k)&(np.abs(r.Y-y)<(r.X-x-2.*k)*.62));v=np.where(m[...,None],v*.30+C(lit)*.70,v)
    m=((r.X+r.Y*.9)%226<10)|((r.X+r.Y*.9+22)%226<4);v=np.where(m[...,None],v*.86+.14,v);return np.clip(v,0,1)
def tube_lamp(g,x,y,w,on,col):
    for q in (x+14,x+w-14):t=tube(g,[(q,300,.5),(q,y+1,.5)],1);g.put(t[0],'5a5a66',round_n(t[2],t[3],t[4]),30,1)
    r=g.poly([(x-3,y+7),(x+w+3,y+7),(x+w-4,y),(x+4,y)]);g.put(r,mixc('c8ccd4','8a90a0',(fbm(r.X,r.Y,9,3,3,2)>.6)*1.),(0,-.4,.9),34,1,line=.8);r=g.box(x+2,y+6.4,x+w-2,y+16);v=(r.Y-y-6.4)/9.6;tb=np.abs(np.abs(v-.5)-.23)<.17;ends=(r.X<x+7)|(r.X>x+w-7);A=np.where(tb[...,None],C('fffdf0'),C('6a6a70'));A=np.where((tb&ends)[...,None],C('8a8a90'),A);em=np.where((tb&~ends)[...,None],C(col)*on,0);g.put(r,A,(0,0,1),36,1,line=.8,emis=em)
def book(g,x,y,w,h,z,c,seed,lean=0.):
    r=g.poly([(x,y),(x+w,y),(x+w+lean,y-h),(x+lean,y-h)]);u=(r.X-x-lean*(y-r.Y)/h)/w*2-1;v=(y-r.Y)/h;A=C(c)*(.88+.2*fbm(r.X,r.Y,3,8,seed,2))[...,None];k=int(h01(np.float64(seed),1)*4);bd=((np.abs(v-.12)<.022)|(np.abs(v-.88)<.022)) if k!=1 else (np.abs(v-.82)<.05);A=np.where(bd[...,None],C('e8c870'),A)
    if k in (0,2) and w>5:t=(np.abs(u)<.5)&(v>.36)&(v<.70)&(np.sin(r.Y*2.6+seed)>-.1);A=np.where(t[...,None],C('f0e4c8')*.9,A)
    if k==3:t=(np.abs(v-.62)<.13)&(np.abs(u)<.78);A=np.where(t[...,None],C('e8dcc0'),A);t2=t&(np.sin(r.Y*3.1)>.35);A=np.where(t2[...,None],C('5a4a48'),A)
    g.put(r,A,(u*.7,-.04,.8),z+(1-u*u)*1.2,1-.34*(np.abs(u)>.86),line=.9)
def leaking(g,R_):
    """창틀과 창턱 사이 틈에서 새는 물: 창턱에 고였다가 넘쳐 떨어진다"""
    r=g.box(288,619,326,633);d=((r.X-304)/17)**2+((r.Y-627.5)/4.6)**2+(fbm(r.X,r.Y,5,2.4,23,2)-.5)*.9;g.put(r.sub(d<1),mixc('7cc4d4','d8f8ff',(fbm(r.X,r.Y,5,1.6,24,2)>.55)*1.),(0,-.85,.5),-23,1,emis=C('5ab0c0')*.10)
    t_=tube(g,[(302,622,.9),(299,629,1.9),(297,637,2.4),(296.6,662,2.7),(298,HZ,3.6)],6);k=fbm(t_[0].X*2.,t_[0].Y,1.6,16,22,2);g.put(t_[0],mixc('6cc0d4','eafcff',(k>.54)*1.),round_n(t_[2],t_[3],t_[4]),-18,1,emis=C('5ab0c0')*.10)
    for x,n in ((309,20),(318,12)):t_=tube(g,[(x,633,.8),(x+.5,633+n,.9)],1);g.put(t_[0],'9cdcea',round_n(t_[2],t_[3],t_[4]),-18.5,1,emis=C('5ab0c0')*.10)   # 옆으로 새는 물방울
    [dabs(g,[[298+R_.normal(0,7),HZ-R_.uniform(0,7),1.6,1.2,0,0,-.4,1,*C('e8ffff'),-14,1,0,0,.4,.3]]) for _ in range(16)]
def room(g,t,leak=True):
    R_=np.random.default_rng(3)
    # 벽지
    r=g.box(0,300,W,HZ);st=np.floor(r.X/14);fx,fy=(r.X/14-st)*2-1,((r.Y/20+(st%2)*.5)%1)*2-1;p,_=motif('lily',fx*1.25,fy*1.15);b=np.where(st%2==0,1.,.90);A=mixc('e0b52a','c8981c',np.clip((fbm(r.X,r.Y,46,60,5,4)-.36)*1.5,0,1))*b[...,None];A=np.where((p&(st%2==0))[...,None],A*1.13,A);A=np.where((np.abs(np.abs(fx)-1)<.09)[...,None],A*.80,A)
    s=sm(.52,.66,fbm(r.X,r.Y,34,48,6,4));A=A*(1-s[...,None]*.42)+C('7a5212')*s[...,None]*.42;d=sm(.55,.68,fbm(r.X,r.Y,3.2,60,7,3))*sm(.40,.60,fbm(r.X,r.Y,40,90,8,2));A=A*(1-d[...,None]*.50)+C('5a3c10')*d[...,None]*.50;q=sm(HZ-70,HZ-14,r.Y+(fbm(r.X,r.Y,26,12,9,3)-.5)*60);A=A*(1-q[...,None]*.55)+C('4a5a34')*q[...,None]*.55
    pe=(fbm(r.X,r.Y,20,30,10,3)>.70);A=np.where(pe[...,None],C('c8bca0')*(.86+.2*fbm(r.X,r.Y,3,3,11,2))[...,None],A);eg=np.clip(fbm(r.X,r.Y,20,30,10,3)-.70,-.02,.02);N=((fbm(r.X,r.Y,40,60,12,2)-.5)*.35+np.gradient(eg,axis=1)*30,(fbm(r.X,r.Y,60,40,13,2)-.5)*.35+np.gradient(eg,axis=0)*30,1.);g.put(r,A,N,-60,1)
    # 천장 끝과 몰딩
    r=g.box(0,0,W,306);A=mixc('b8b09a','98907a',((np.floor(r.X/68)+np.floor(r.Y/36))%2)*.5);g.put(r,np.where(((r.X%68<1.6)|(r.Y%36<1.6))[...,None],A*.6,A),(0,.5,.8),-50,1);trim(g,0,306,W,316,-46,0,'a07a30',line=.7)
    # 나무 징두리벽
    for i in range(27):x=i*24;plank(g,(x,612),(0,HZ-612),(23,0),(0,0,1),-56,'a87434',500+i,line=.4,wear=.15,dark=.26,wet=HZ-6)
    trim(g,0,600,W,613,-50,0,'b8843c',line=.7);trim(g,0,HZ-15,W,HZ-6,-52,0,'8a5c2c',line=.6)
    # 창
    x0,y0,x1,y1=300,392,W,612;r=g.box(x0-14,y0-14,x1,y1+16);f=mixc('9aa8bc','6a788e',np.clip(fbm(r.X,r.Y,14,14,20,3)*1.4-.2,0,1));e=np.minimum(np.minimum(r.X-x0+14,r.Y-y0+14),y1+16-r.Y);g.put(r,f,((r.X<x0-9)*-.6+(np.abs(r.X-x0+2)<2)*.6,(r.Y<y0-9)*-.7+(r.Y>y1+11)*.6,.8),-40+np.minimum(e,5)*1.2,1,line=1.)
    v=seaview(g,r,t)
    for px,py,pw,ph in PANES:q=g.box(px,py,px+pw,py+ph);im=v[q.y0-r.y0:q.y1-r.y0,q.x0-r.x0:q.x1-r.x0];ed=np.minimum(np.minimum(q.X-px,q.Y-py),np.minimum(px+pw-q.X,py+ph-q.Y));g.put(q,im*.10,(0,0,1),-44,1,emis=im*(.62+.38*sm(0,6,ed))[...,None],zt=0)
    for a,b,c_,d_ in ((392,y0,400,y1),(494,y0,502,y1)):r=g.box(a,b,c_,d_);u=(r.X-(a+c_)/2)/4;g.put(r,'9aa8bc',(u*.9,0,.7),-34+(1-u*u)*2,1,line=.7)
    r=g.box(x0,496,x1,504);u=(r.Y-500)/4;g.put(r,'9aa8bc',(0,u*.9,.7),-33+(1-u*u)*2,1,line=.7);[nail(g,a,500,-28,0,1.) for a in (396,498)]
    r=g.box(x0-3,y0-6,x1,426);k=((r.Y-y0+6)/4.6)%1;g.put(r,C('e8dfc0')*(.90+.12*fbm(r.X,r.Y,20,2,21,2))[...,None],(0,-.8+k*1.5,.7),-28+k*2,1-.5*(k>.84),line=.9);[(g.put(g.box(a-.75,426,a+.75,b),'d8d0b0',(0,0,1),-26,1),g.put(g.box(a-1.8,b-.5,a+1.8,b+4.),'b89a5c',(.2,-.1,1),-25.5,1,line=.8)) for a,b in ((342,450),(447,460),(560,452))]
    g.put(g.poly([(x0-11,y1+10),(W,y1+10),(W,y1+22),(x0-13,y1+22)]),'c0c8d4',(0,-.65,.75),-24,1,line=.9);g.put(g.box(x0-11,y1+21,W,y1+27),'7a8698',(0,.3,.9),-26,.85,line=.7);[g.put(g.poly([(q,y1+26),(q+6,y1+26),(q+4,y1+36),(q+2,y1+36)]),'8a94a6',(.2,0,1),-25,1,line=.8) for q in range(320,W,74)]
    leak and leaking(g,R_)
    # 창턱의 화분과 물고기 트로피
    pot(g,584,y1+12,8,12,-14,23,'c86a3c','zig',True,None);pot(g,330,y1+12,6,9,-14,24,'e8e0d0','wave',True,'ff8ab0')
    # 문
    plankx=lambda:[plank(g,(224+i*14,482),(0,210),(13.6,0),(0,0,1),-38,'a8622c',540+i,line=.4,dark=.26,wear=.2,wet=HZ-8) for i in range(4)];plankx();r=g.box(218,474,286,HZ);m=(r.X<224)|(r.X>280)|(r.Y<482);g.put(r.sub(m),mixc('c08a44','9a6a30',np.clip(grain(r.Y,r.X*1.,25)*1.3-.2,0,1)),((r.X<221)*-.6+(r.X>283)*.6,(r.Y<477)*-.6,.8),-34,1,line=.9)
    r=g.box(234,498,272,548);m=(r.X>238)&(r.X<268)&(r.Y>502)&(r.Y<544);g.put(r.sub(~m),'c08a44',(0,-.2,.9),-33,1,line=.8);A=mixc('b8d8d4','8ab4b8',(fbm(r.X,r.Y,3,3,26,2)>.5)*1.);g.put(r.sub(m),A*.8,(0,0,1),-39,1,zt=0,emis=A*(.12,.20,.14,.05)[t]);[g.put(q_:=g.box(238,502+k*14,268,503+k*14),'9ac0c0',(0,0,1),-38.5,1,zt=0) for k in (1,2)]
    for a,b,c_,d_ in ((234,562,270,610),(234,624,270,672)):r=g.box(a,b,c_,d_);e=np.minimum(np.minimum(r.X-a,c_-r.X),np.minimum(r.Y-b,d_-r.Y));g.put(r.sub(e<2.6),'7a4420',((r.X<a+2.6)*.6-(r.X>c_-2.6)*.6,(r.Y<b+2.6)*.6-(r.Y>d_-2.6)*.6,.8),-37.4,.8)
    q=g.box(268,588,278,600);d=np.hypot(q.X-273,q.Y-592)/3.2;g.put(q.sub(d<1),'f0c050',((q.X-273)/4,(q.Y-592)/4-.2,.7),-30,1,line=1.)
    # 비상구 등
    r=g.box(230,444,276,465);g.put(r,'2a5a44',(0,-.1,1),-32,1,line=1.);r=g.box(233,447,273,462);u,v_=r.X-233,r.Y-447;man=((np.hypot(u-9,v_-3)<1.7)|((np.abs((u-9)*.8+(v_-7)*.5)<1.3)&(v_>4)&(v_<10))|((np.abs((u-6)-(12-v_)*.8)<1.)&(v_>9)&(v_<14))|((np.abs((u-11)+(v_-10)*-.7)<1.)&(v_>8)&(v_<13)));ar=((np.abs(v_-7.5)<1.2)&(u>18)&(u<31))|((u>28)&(u<36)&(np.abs(v_-7.5)<(36-u)*.62));w_=man|ar;A=np.where(w_[...,None],C('f0fff4'),C('1c9a5c'));g.put(r,A,(0,0,1),-31,1,emis=A*(.35,.20,.42,.80)[t]);g.lit.append((253,466,-20,C('40ffa0')*(.25,.05,.35,.75)[t],46))
    # 시계
    c=(250,398);r=g.box(226,374,274,422);d=np.hypot(r.X-c[0],r.Y-c[1]);an=np.arctan2(r.Y-c[1],r.X-c[0]);tk=(np.abs(((an/(math.pi/6))+.5)%1-.5)<.13)&(d>14.5)&(d<18);A=np.where(tk[...,None],C('4a3a34'),C('f4ecd4')*(.92+.1*fbm(r.X,r.Y,9,9,27,2))[...,None]);g.put(r.sub(d<19),A,(0,0,1),-40,np.where(d>16.5,.82,1));m=(d>=19)&(d<23);g.put(r.sub(m),'8a4a34',((d-21)*.4*np.cos(an),(d-21)*.4*np.sin(an)-.1,.8),-34,1,line=1.)
    hh=(5.8,12.,18.2,0.)[t];[g.put(tt[0],col,(0,0,1),-37,1) for tt,col in ((tube(g,[c+(1.2,),(c[0]+9*math.sin(a),c[1]-9*math.cos(a),.8)],1),'2a2028') for a in [hh/12*2*math.pi])];a=(hh%1)*2*math.pi;tt=tube(g,[c+(.8,),(c[0]+14*math.sin(a),c[1]-14*math.cos(a),.6)],1);g.put(tt[0],'2a2028',(0,0,1),-36.5,1)
    # 게시판
    r=g.box(96,384,206,476);e=np.minimum(np.minimum(r.X-96,206-r.X),np.minimum(r.Y-384,476-r.Y));A=np.where((e<4)[...,None],C('9a6430'),mixc('b88a50','9a6e3c',(fbm(r.X,r.Y,1.6,1.6,28,2)>.55)*1.));g.put(r,A,((r.X<100)*-.5,(r.Y<388)*-.6+(r.Y>472)*.5,.9),-40+(e<4)*2,1-.25*((e>4)&(e<6)),line=1.)
    for i,(x,y,w,h,c1,tl) in enumerate(((104,394,26,34,'f0ece0',.04),(134,392,22,18,'ffe08a',-.05),(160,396,20,28,'c8e0f0',.03),(184,392,16,20,'f4b8a8',-.04),(106,434,20,30,'d8f0c8',-.05),(130,416,26,20,'f4f0e4',.02),(132,442,30,26,'e8c8f0',.04),(166,430,16,22,'fff4c0',-.03),(184,418,17,26,'f0ece0',.05),(168,456,28,14,'c8e0f0',.02))):
        p=[(x,y),(x+w,y+w*tl),(x+w-h*tl,y+h+w*tl),(x-h*tl,y+h)];r=g.poly(p);ln=(((r.Y-y-(r.X-x)*tl)%3.6)<.9)&(r.X>x+3)&(r.X<x+w-3-((r.Y*7.3)%5))&(r.Y>y+6);A=np.where(ln[...,None],C(c1)*.55,C(c1)*(.94+.1*fbm(r.X,r.Y,8,8,i,2))[...,None])
        if i==5:A=np.where(((r.Y>y+4)&(r.Y<y+16)&(r.X>x+3)&(r.X<x+22))[...,None],mixc('4a8ac0','e8d8a0',(r.Y>y+11+np.sin(r.X*.6))*1.),C(c1))
        g.put(r,A,(0,-.06,1),-36.5+i*.05,1,line=.55);nail(g,x+w/2,y+2.4,-35,0,1.);g.tint(g.box(x+w/2-1.6,y+.8,x+w/2+1.8,y+4.2),('e04a3a','3a7ae0','e0a03a')[i%3],.8)
    # 벽시계 아래 배관
    for x,w in ((208,3.4),):t_=tube(g,[(x,306,w),(x,560,w),(x-3,580,w),(x-3,HZ,w)],6);g.put(t_[0],C('8a7a5a')*(.86+.2*fbm(t_[0].X,t_[0].Y,3,14,30,3))[...,None],round_n(t_[2],t_[3],t_[4]),-42,1,line=.8);[ring(g,x if y<570 else x-3,y,w+1.8,5,-40,0,'a08a5c',.8) for y in (350,470,640)]
    # 형광등
    on,col=((.55,'d8f4ec'),(1.,'fff8d8'),(1.,'ffd8a0'),(1.,'fff0c0'))[t]
    for x,y,w in LAMPS:
        tube_lamp(g,x,y,w,on,col)
        for i in range(3):g.lit.append((x+w*(i+.5)/3,y+30,None,C(('b0dcd4','fff2c4','ffb870','ffe4a0')[t])*(.19,.27,.29,.24)[t],420))
    vw=('88b8d8','70dcec','e880a0','2c5cac')[t];g.lit.append((450,540,None,C(vw)*(.30,.26,.32,.32)[t],290))
def cubicles(g,t):
    R_=np.random.default_rng(5);gz=(.8,.55,.9,1.1)[t]
    for x,w,yb in ((308,128,718),(472,140,710)):
        h=56;z=40 if x<400 else 34;r=g.box(x,yb-h,x+w,yb+3);cl=((r.X+r.Y)%2.4<.8);A=mixc('7a90aa','66809c',cl*1.)*(.92+.14*fbm(r.X,r.Y,16,12,x,3))[...,None];wt=sm(yb-14,yb-4,r.Y+(fbm(r.X,r.Y,6,3,x+1,2)-.5)*6);A=A*(1-.45*wt)[...,None];g.put(r,A,(0,0,1),z,1,line=.9)
        for q in (x,x+w/2-2,x+w-4):trim_v(g,q,yb-h,4,h+3,z+2)
        trim(g,x-2,yb-h-4,x+w+2,yb-h+2,z+3,0,'c0c8d4',line=.9)
        for i,q in enumerate((x+14,x+w-58)):
            yy=yb-h-4;g.put(g.poly([(q+10,yy),(q+30,yy),(q+26,yy-7),(q+14,yy-7)]),'a89c80',(0,-.3,.9),z+2,.9,line=.8);r=g.box(q,yy-36,q+40,yy-6);e=np.minimum(np.minimum(r.X-q,q+40-r.X),np.minimum(r.Y-yy+36,yy-6-r.Y));g.put(r,C('d8ccaa')*(.92+.1*fbm(r.X,r.Y,9,9,i,2))[...,None],((r.X<q+3)*-.6+(r.X>q+37)*.6,(r.Y<yy-33)*-.7+(r.Y>yy-9)*.5,.8),z+4+np.minimum(e,3)*.8,1,line=1.);s=g.box(q+4,yy-32,q+30,yy-11);u=np.hypot((s.X-q-17)/13,(s.Y-yy+21.5)/10.5);ln=((s.Y-yy)%3.5<1.3)&(s.X>q+7)&(s.X<q+10+((np.floor((s.Y-yy)/3.5)*7.7+x)%17));A=np.where(ln[...,None],C('7affc0'),C('0c3a34'));A=np.where((((s.X-q)*.9+(s.Y-yy)*.7)%60<6)[...,None],A*.8+.12,A);g.put(s.sub(u<1.32),A*.5,(0,0,1),z+3,1,zt=z+9,emis=A*gz*.85);g.put(s.sub(u>=1.32),'8a8068',(0,0,1),z+3.4,.8,zt=z+9);g.lit.append((q+17,yy-20,z+22,C('50ffb0')*.35*gz,40))
            for k in range(2):g.put(g.box(q+33,yy-30+k*5,q+37,yy-28+k*5),('d86a4a','5a5448')[k],(0,0,1),z+7.5,1)
        for i in range(3):   # 서류 더미, 전화
            a=x+58+i*3+(12 if w>130 else 0)*(i==2);r=g.box(a,yb-h-4-R_.uniform(5,13),a+R_.uniform(8,12),yb-h-4);g.put(r,np.where(((r.Y%1.9)<.7)[...,None],C('b8b098'),C(('f4f0e4','e8dcc0','d8e8f0')[i])),(0,-.1,1),z+2+i*.3,1,line=.8)
    pot(g,454,712,11,20,60,41,'d4602c','zig',True,None);q=masses([(454,676,15,17,0)],42,(4,7));crown(g,q,43,64,('1c4f3a','3a8040','8cb850'),(3.4,1.4),1.,0.,.6)
def trim_v(g,x,y,w,h,z,alb='b0b8c6'):r=g.box(x,y,x+w,y+h);u=(r.X-x)/w*2-1;g.put(r,alb,(u*.8,0,.7),z+(1-u*u),1,line=.7)
def chair(g):
    """물에 반쯤 잠긴 사무실 의자"""
    x,y=555,794;t_=tube(g,[(x,y,2.6),(x,y-16,2.6)],1);g.put(t_[0],'5a6478',round_n(t_[2],t_[3],t_[4]),350,1,line=1.);r=g.box(x-22,y-26,x+22,y-14);d=((r.X-x)/20)**2+((r.Y-y+20)/5.4)**2;g.put(r.sub(d<1),mixc('3e5478','2c3e5c',(fbm(r.X,r.Y,3,3,45,2)>.55)*1.),((r.X-x)/26,(r.Y-y+20)/7-.4,.7),354,1,line=1.1);r=g.box(x-17,y-60,x+17,y-26);u,v=(r.X-x)/15.5,(r.Y-y+44)/16;m=np.abs(u)**4+np.abs(v)**4<1;g.put(r.sub(m),mixc('46608a','34486a',(fbm(r.X,r.Y,3,3,46,2)>.55)*1.),(u*.6,v*.4,.8),352+(1-u*u)*2,1,line=1.1);t_=tube(g,[(x,y-31,2.6),(x+1,y-20,2.6)],1);g.put(t_[0],'6a7488',round_n(t_[2],t_[3],t_[4]),353,1,line=.8)
    q=g.box(x-16,y-7,x+16,y+7);u,v=(q.X-x)/12.5,(q.Y-y)/4.4;d=np.hypot(u,v);g.put(q.sub((np.abs(d-1)<.17)&(np.abs(u+v*.35)>.22)),'86c4c2',(0,-.9,.4),349,1,emis=C('5a9c9c')*.25)   # 기둥이 물에 잠기는 자리의 물결
def afloat(g,loose=False):
    """물에 떠다니는 것들. loose=True면 게임이 따로 출렁이게 그리는 것(moments.py가 떼어 낸다), 아니면 바닥에 선 의자"""
    if not loose:return chair(g)
    # 종이
    for i,(x,y,w,s_) in enumerate(((344,744,18,.2),(398,770,13,-.3),(456,748,15,.4),(300,800,16,-.2),(486,836,14,.3))):r=g.poly([(x-w,y),(x-w*.4,y-w*.42),(x+w,y-w*.30),(x+w*.5,y+w*.18)]);ln=((r.Y-(r.X-x)*s_*.4)%2.6<.8);g.put(r,np.where(ln[...,None],C('a8a494'),C('ece6d4')),(.05,-.85,.5),300+y*.1,1,line=.9)
    # 고무 오리
    x,y=500,778;r=g.box(x-22,y-32,x+22,y+2);bd=((r.X-x-2)/16)**2+((r.Y-y+8)/10)**2;tl=(np.abs(r.X-x-15)<6)&(r.Y>y-19+(18-(r.X-x))*.9)&(r.Y<y-6);m=((bd<1)|tl)&(r.Y<y);u,v=(r.X-x-2)/16,(r.Y-y+8)/10;g.put(r.sub(m),mixc('ffd22e','f0a818',sm(.2,1.,v)),(u*.9,v*.9-.15,.6),380+np.sqrt(np.clip(1-bd,0,1))*8,1,line=1.1);hd=np.hypot(r.X-x+9,r.Y-y+22)/8.6;g.put(r.sub(hd<1),'ffd22e',((r.X-x+9)/9,(r.Y-y+22)/9-.1,.6),390+np.sqrt(np.clip(1-hd*hd,0,1))*6,1,line=1.1);g.put(g.poly([(x-17,y-23),(x-25,y-20.5),(x-23,y-17.5),(x-16,y-18)]),'f07a28',(-.4,-.3,.8),398,1,line=1.);q=g.box(x-15,y-28,x-8,y-21);d=np.hypot(q.X-x+12,q.Y-y+24.6);g.put(q.sub(d<1.9),'1a1420',(0,0,1),400,1);g.put(q.sub(np.hypot(q.X-x+12.6,q.Y-y+25.4)<.8),'ffffff',(0,0,1),401,1,emis=C('ffffff')*.4);w_=((r.X-x-5)/8)**2+((r.Y-y+9)/4.6)**2;g.put(r.sub(w_<1),'f8bc20',((r.X-x-5)/9,(r.Y-y+9)/5,.7),396,np.where(w_>.7,.8,1),line=.9)
    # 골판지 상자
    x,y=404,822;crate(g,x,y,40,12,20,330,44,alb='c89458',rows=1,lid=False);g.tint(g.box(x+15,y-20,x+24,y),'ecd8a8',.7);r=g.box(x+27,y-9,x+36,y-4);g.tint(r,'7a4a28',.8)
    # 구명 튜브
    x,y=332,842;r=g.box(x-20,y-9,x+20,y+7);u,v=(r.X-x)/17,(r.Y-y)/6.4;d=np.hypot(u,v);an=np.arctan2(v,u);m=(d<1)&(d>.42);k=(np.floor((an+.4)/(math.pi/2)*1.)%2==0);g.put(r.sub(m),np.where(k[...,None],C('e8583c'),C('f4ece0')),((d-.7)*3*np.cos(an),(d-.7)*3*np.sin(an)*.6-.5,.6),340,1,line=1.1)
def front(g,t):
    R_=np.random.default_rng(6)
    # 책장
    for y0,y1 in ((392,DECK),):r=g.box(-4,y0,90,y1);g.put(r,'3a2014',(0,0,1),ZF-34,.7)
    cols=['2c4468','8a3028','c08a38','2f6a58','d8ccb0','5c3a74','b05a30','3c6a94','7a2c44','4a6a34','d8a848','384858']
    for j,y in enumerate((464,538,612,686)):
        x=2.;i=0;h0=62
        while x<84:
            w=R_.uniform(6,12.5);h=R_.uniform(40,58);lean=0. if R_.random()<.86 else R_.uniform(4,9);w=min(w,86-x);
            if w<4:break
            if R_.random()<.09 and x<66:x+=R_.uniform(6,12);continue
            book(g,x,y,w-.6,h,ZF-26,cols[int(R_.integers(len(cols)))],int(x*7+j*131),lean);x+=w+lean*.6;i+=1
        plank(g,(-4,y),(98,0),(0,9),(0,-.05,1),ZF-20,'b8702e',560+j,line=1.);g.put(g.box(-4,y+9,92,y+13),'2a140c',(0,.2,1),ZF-27,.45)
    plank(g,(86,384),(0,DECK-384),(9,0),(.15,0,1),ZF-18,'a8622a',570,line=1.);plank(g,(-4,382),(104,0),(0,11),(0,-.1,1),ZF-17,'c07a34',571,line=1.)
    crate(g,6,383,42,10,22,ZF-24,47,alb='a88a58',rows=2);r=g.box(56,360,86,383);ln=(r.Y%2.2<.7);g.put(r,np.where(ln[...,None],C('b0a890'),C('ece6d4')),(0,-.1,1),ZF-22,1,line=.9);drape(g,[(62,392),(92,394)],ZF-12,48,(3,5.5),.8,('2a5a38','4c8a38','90b84c'),(2.2,1.4),0.,.5,2.2)
    # 책상
    T=DECK;g.put(quad(g,(-6,T+8),(278,0),(8,-13)),'c07a38',(0,-.94,.34),ZF-1,1,line=.9)
    for i in range(3):plank(g,(-6-i*0+i*2.7,T+8-i*4.3),(278,0),(2.7,-4.4),(0,-.94,.34),ZF,('c88444','bc7838','c4803e')[i],580+i,line=.5,wear=.15,dark=.24)
    plank(g,(-6,T+8),(278,0),(0,9),(0,-.05,1),ZF+2,'a8602a',584,line=1.);g.put(g.poly([(272,T+8),(280,T-5),(280,T+4),(272,T+17)]),'8a4c20',(.9,0,.4),ZF+1,1,line=.9);trim(g,-6,T+17,266,T+22,ZF-1,0,'7a4420',line=.8)
    yb=T+138
    for x in (4,184):
        r=g.box(x,T+22,x+76,yb);g.put(r,C('8a4c24')*(.84+.2*(grain(r.Y,r.X*1.2,x)<.55))[...,None],(0,0,1),ZF-6,1,line=1.)
        for j in range(3):
            y0=T+27+j*37;plank(g,(x+5,y0),(66,0),(0,32),(0,0,1),ZF-3,'b8682e',590+x+j,line=1.,wear=.5,edge=1.6);r=g.box(x+10,y0+5,x+66,y0+27);e=np.minimum(np.minimum(r.X-x-10,x+66-r.X),np.minimum(r.Y-y0-5,y0+27-r.Y));g.put(r.sub(e<1.6),'7a4018',((r.X<x+12)*.6-(r.X>x+64)*.6,(r.Y<y0+7)*.6-(r.Y>y0+25)*.6,.8),ZF-2.4,.8);t_=tube(g,[(x+27,y0+14,1.4),(x+29,y0+18.5,1.7),(x+47,y0+18.5,1.7),(x+49,y0+14,1.4)],5);g.put(t_[0],'e0b048',round_n(t_[2],t_[3],t_[4]),ZF+2,1,line=1.);[nail(g,x+a,y0+13,ZF+1,0,1.3) for a in (27,49)]
    r=g.box(80,T+22,184,yb);g.put(r,mixc('3a2018','1c0f0e',sm(T+30,yb,r.Y)),(0,0,1),ZF-30,.6,line=.8);r=g.box(104,T+82,162,T+98);d=((r.X-133)/28)**4+((r.Y-T-90)/7)**4;g.put(r.sub(d<1),'3a4e70',((r.X-133)/40,(r.Y-T-90)/9-.3,.7),ZF-20,1,line=1.);t_=tube(g,[(133,T+97,3),(133,T+126,3)],1);g.put(t_[0],'5a6478',round_n(t_[2],t_[3],t_[4]),ZF-21,1,line=1.);[g.put(tt[0],'5a6478',round_n(tt[2],tt[3],tt[4]),ZF-20,1,line=.9) for tt in (tube(g,[(133,T+124,2.4),(a,T+132,2.)],1) for a in (112,133,154))]
    # 책상 위
    x,y=236,T+2;r=g.box(x-9,y-18,x+15,y+1);u=(r.X-x)/7.6;hd=np.abs(np.hypot((r.X-x-8.4)/4.6,(r.Y-y+9)/5.)-1)<.28;g.put(r.sub(hd&(r.X>x+6)),'ece6da',(.5,-.2,.8),ZF+7,1,line=1.);A=np.where(((np.abs(u+.1)<.42)&(np.abs(r.Y-y+9)<4))[...,None],C('e0563e'),C('f4eee2'));g.put(r.sub((np.abs(u)<1)&(r.Y>y-16)),A,(u*.95,0,np.sqrt(np.clip(1-u*u,0,1))+.1),ZF+8+np.sqrt(np.clip(1-u*u,0,1))*3,1,line=1.1);d=np.hypot((r.X-x)/7.6,(r.Y-y+16)/2.);g.put(r.sub(d<1),mixc('5a3018','f4eee2',(d>.78)*1.),(0,-.8,.6),ZF+12,1,line=1.)
    for i,(x,y,w) in enumerate(((104,T+3,20),(96,T-1,18))):r=g.poly([(x-w,y+2),(x-w+5,y-5),(x+w+3,y-5),(x+w-2,y+2)]);ln=((r.Y-y)%2.4<.8)&(np.abs(r.X-x)<w-4);g.put(r,np.where(ln[...,None],C('a8a494'),C('f0eada')),(0,-.94,.34),ZF+2+i*.3,1,line=.8)
    # 초록 갓 스탠드
    x,y=256,T+1;g.put(g.poly([(x-10,y+2),(x+10,y+2),(x+7,y-2),(x-7,y-2)]),'d8a840',(0,-.6,.8),ZF+7,1,line=1.1);t_=tube(g,[(x,y-1,1.6),(x+1,y-30,1.5),(x-4,y-40,1.4)],5);g.put(t_[0],'e8b84c',round_n(t_[2],t_[3],t_[4]),ZF+7,1,line=1.);on=t in (0,2,3);r=g.poly([(x-22,y-36),(x+14,y-36),(x+9,y-47),(x+2,y-50),(x-10,y-50),(x-17,y-47)]);v=(r.Y-y+50)/14;A=mixc('2f9a64','1c6a48',v);g.put(r,A,((r.X-x+4)/22,-.6+v*.6,.7),ZF+10,1,line=1.1,emis=A*(.5 if on else 0));r=g.box(x-20,y-36,x+12,y-33);g.put(r,'fff0b8',(0,.6,.7),ZF+9.5,1,emis=C('ffe8a0')*(1. if on else 0),line=.8)
    if on:g.lit+= [(x-4,y-26,ZF+26,C('ffcc70')*(1.1,0,1.7,2.2)[t],120)]
    # 받침: 떨어져 나온 바닥판(노란 카펫, 콘크리트, 철근)
    yb=T+138;cliff(g,[(-10,yb+4),(284,yb+4),(300,yb+13),(298,WL+6),(-10,WL+6)],ZF-10,61,(30.,18.),alb='b8b0a0',dark='6a645c',warm='c8b48c',moss=.30,mossc=('4a7a3a','90a848'),rough=2.);r=g.poly([(-10,yb-6),(280,yb-6),(300,yb+13),(280,yb+15),(-10,yb+10)]);wobble(r,62,1.6);cp=fbm(r.X,r.Y,1.3,1.1,63,1);A=mixc('d8a824','a87c18',(cp>.55)*1.)*(.84+.3*fbm(r.X,r.Y,20,9,64,3))[...,None];g.put(r,A,(.1,-.9,.4),ZF-8,1,line=1.);[g.put(tt[0],'8a5434',round_n(tt[2],tt[3],tt[4]),ZF-4,1,line=.8) for tt in (tube(g,[(288,yb+q,1.5),(e-9,yb+q+j*.3,1.5),(e,yb+q+j,1.4)],4) for q,e,j in ((10,306,-2.),(15.5,300,1.5),(20,309,2.6)))]
    drape(g,[(200,yb+10),(262,yb+13)],ZF-2,65,(3,5),.6,('3a6a34','5c9038','a0b850'),(2.2,1.4),0.,.5,1.2);x,y=22,yb+4;crate(g,-4,yb+5,30,10,24,ZF+4,48,alb='9a7a50',cross=True)
def under(s,t):
    g=s.u;f=lambda r,a=.30,b=330.:np.clip(a+(r.Y-WL)/b,0,.96)
    r=g.poly([(-10,WL-6),(299,WL-6),(297,WL+12),(282,WL+30),(262,WL+36),(248,WL+58),(214,WL+62),(196,WL+84),(150,WL+80),(128,WL+104),(88,WL+98),(62,WL+124),(28,WL+120),(-10,WL+140)]);wobble(r,71,5.);A,n,k,h,th=stone_tex(r.X,r.Y,72,(30.,24.),alb='8a9890',dark='46585c',warm=None,moss=.2,mossc=('2f6a58','6a9a68'));g.put(r,A,n,h,1-.8*k,f(r),line=1.,thin=th)
    R_=np.random.default_rng(9)
    for i,(x,L) in enumerate(((40,250),(96,170),(150,300),(206,200),(262,240))):
        y0=WL+np.interp(x,[0,62,128,196,262,300],[98,92,72,52,14,0]);p=[(x+math.sin(j*.9+i)*7,y0+L*j/8,1.7-.6*j/8) for j in range(9)];tt=tube(g,p,5);g.put(tt[0],'3a5048' if i%2 else '7a5a40',round_n(tt[2],tt[3],tt[4]),-6,1,f(tt[0],.34,320.),line=.8)
    # 가라앉은 사무실
    yf=1464
    for k,(z,fo,sc,y0) in enumerate(((-60,.90,.7,1420),(-30,.80,.9,1446),(0,.62,1.2,1488))):
        r=g.box(-1,y0-6,W+1,H);d=r.Y-y0-5*(fbm(r.X,r.X*0,60,1,80+k,3)-.5)*2;g.put(r.sub(d>0),'7a8a80',(0,-.6,.8),z,1,fo)
        for j in range(5 if k<2 else 4):
            x=(-20+j*150+k*47)%640;w=44*sc;h=(92 if (j+k)%3 else 58)*sc;c=('7a8a94','8a8468','6a7a88')[j%3];r=g.box(x,y0-h,x+w,y0+4);dr=((r.Y-y0+h)/(h/4))%1;g.put(r,C(c)*(.9+.15*fbm(r.X,r.Y,9,9,90+j+k*9,2))[...,None],((r.X<x+2)*-.6,(dr<.08)*-.5,.9),z+4,1-.4*(dr>.94),fo-.04,line=.8);[g.put(g.box(x+w*.36,y0-h+h/4*(q+.40),x+w*.64,y0-h+h/4*(q+.52)),'c8c0a0',(0,-.3,.9),z+6,1,fo-.04) for q in range(4)]
    for x,y in ((120,1480),(420,1486),(520,1478)):   # 넘어진 의자와 모니터
        r=g.box(x-22,y-30,x+22,y+2);g.put(r.sub(np.abs((r.X-x)/20)**4+np.abs((r.Y-y+14)/14)**4<1),'a89c80',((r.X-x)/26,(r.Y-y+14)/18-.2,.7),12,1,.52,line=1.);g.put(r.sub(np.abs((r.X-x+3)/13)**4+np.abs((r.Y-y+15)/9)**4<1),'10403c',(0,0,1),13,1,.40)
D_=dict
ENV=[
 D_(env=Env((-.30,-.62,.72),(.38,.44,.46),(.46,.54,.64),(.32,.32,.32),'405868',steps=(.10,.36,.64,.88),rim='d0f0e8',rim_a=.35),water=D_(stops=[(0,'5a7c80'),(.3,'3a6470'),(1,'244c5a')],refl=(.62,.22),spark='c8ece4'),deep=[(WL,'34707c'),(920,'275864'),(1080,'183e4c'),(1300,'0e2a38'),(H,'0a2230')],uenv=Env((-.1,-.9,.35),(.42,.54,.56),(.24,.34,.40),(.14,.2,.24),'183e4c'),line='c8ece4'),
 D_(env=Env((.20,-.62,.74),(.50,.47,.36),(.66,.66,.60),(.50,.45,.32),'4a6a68',rim='fff0b0',rim_a=.45),water=D_(stops=[(0,'3a7c68'),(.3,'146458'),(1,'0a4e50')],refl=(.60,.20),spark='e0f4c8'),deep=[(WL,'0e6a64'),(920,'0a5454'),(1080,'073e42'),(1300,'042a30'),(H,'032228')],uenv=Env((.1,-.9,.35),(.44,.62,.56),(.22,.36,.36),(.14,.2,.2),'073e42'),line='d8f8e0'),
 D_(env=Env((.55,-.50,.66),(.52,.32,.20),(.46,.34,.36),(.36,.24,.20),'5a3444',rim='ffc880',rim_a=.45),water=D_(stops=[(0,'8a5844'),(.3,'5c3a44'),(1,'3a283c')],refl=(.66,.24),spark='ffd0a0'),deep=[(WL,'5c3c54'),(920,'46304a'),(1080,'2e2038'),(1300,'1e1528'),(H,'181122')],uenv=Env((.2,-.9,.35),(.56,.38,.42),(.28,.22,.36),(.16,.12,.2),'2e2038'),line='ffd8b0'),
 D_(env=Env((.30,-.62,.72),(.18,.22,.34),(.20,.24,.36),(.14,.14,.18),'101e34',rim='a0c8ff',rim_a=.25),water=D_(stops=[(0,'243c54'),(.3,'142c42'),(1,'0c1e30')],refl=(.72,.26),spark='a8d0f0'),deep=[(WL,'12304a'),(920,'0d243c'),(1080,'08182c'),(1300,'050f20'),(H,'040c1a')],uenv=Env((.1,-.9,.35),(.24,.34,.48),(.12,.18,.30),(.06,.1,.18),'08182c'),line='a8d8e8'),
]
TIMES=[dict(e,sky=[(0,'5a4a20'),(862,'5a4a20')],fog2=e['env'].fog,star=0.,stand=[(288,306,HZ,58,.75,(-18.5,-10)),(306,438,721,56,.62,(20,80)),(470,W,713,56,.62,(20,80)),(440,470,712,40,.5,(50,90)),(532,579,795,60,.5,(345,360)),(-2,300,WL-14,14,.5,(980,1010))]) for e in ENV]
def pages(times=(0,1,2,3),k=190):
    o=[]
    for t in times:
        s=Scene(HZ,WL,W,H);room(s.g,t);cubicles(s.g,t);afloat(s.g);front(s.g,t);under(s,t);tidy(s.g);tidy(s.u);f=Scene(HZ,WL,W,H);room(f.g,t,False);sky,full,cov=render(s,f,TIMES[t]);cov[:]=1.;globals()['WATER']=water_mask(s);o.append((dither(down(sky.astype(np.float32))),finish(full,cov,k)))
    return o
def sprites(out,lands=None):
    """형광등이 물에 비친 자리(빨강=세기, 초록=물). 게임의 LampGlow가 일렁이게 그린다"""
    import common
    s=Scene(HZ,WL,W,H);cubicles(s.g,1);afloat(s.g);front(s.g,1);free=(s.g.Z<-9e5);yy,xx=np.mgrid[0:437,0:414];x,y=(xx+390)*W/804.,(yy+680)*H/1956.;wt=free[np.clip((y*S).astype(int),0,free.shape[0]-1),np.clip((x*S).astype(int),0,free.shape[1]-1)]&(y>=HZ)&(y<WL);v=sum(np.exp(-((x-a-w/2)/(w*.31))**2) for a,_,w in LAMPS[:2]);g=np.zeros((437,414,3),np.float32);g[...,0]=np.clip(v,0,1)*(.45+.55*sm(HZ,WL,y))*wt;g[...,1]=wt;common.png(g,out+'/4_glow.png')
    # 문 앞과 책상 뒤에 선 그림자: 앞에 놓인 책상·스탠드·화분에 가려지는 곳을 미리 지운다. at=연출 칸(왼쪽 위), z=그림자가 선 깊이
    s=Scene(HZ,WL,W,H);room(s.g,1);cubicles(s.g,1);front(s.g,1);Z=np.maximum(s.g.Z,np.where(s.g.Y>HZ+6,1e6,-1e9));a=np.asarray(common.Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'figure.png')).convert('RGBA'))
    for key,at,z in (('door',(110.25,270.),100.),('room',(206.25,271.5),18.)):
        j,i=np.mgrid[0:104,0:43];o=a[np.minimum(((j+.5)*.75).astype(int),77),np.minimum(((i+.5)*.75).astype(int),31)].copy();o[Z[((at[1]*2+(j+.5)*1.5)*S).astype(int),((at[0]*2+(i+.5)*1.5)*S).astype(int)]>z]=0;common.png(o,'%s/fx_figure_%s.png'%(out,key))
