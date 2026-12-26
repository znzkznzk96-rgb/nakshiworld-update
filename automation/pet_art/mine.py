"""2.40 펫 오두막의 진주밭: 바닷속 풍경, 앞쪽 산호, 대왕조개, 진주 상자.
낚시터 배경과 같은 붓(automation/spot_art)으로 그린다. 도트 한 칸 = 화면 1칸(폰 4픽셀), 펫 그림과 같은 크기.
사용: python3 automation/pet_art/mine.py   → game/art/pet_hut/mine/*.png
"""
import os,sys,pathlib
os.environ['DOT']='4'
HERE=pathlib.Path(__file__).resolve();sys.path.insert(0,str(HERE.parents[1]/'spot_art'))
from scene import *
from crag import *
from common import png
OUT=HERE.parents[2]/'game/art/pet_hut/mine';OUT.mkdir(parents=True,exist_ok=True)
W,H=238,178          # 풍경 크기(도트)
FLOOR=102            # 모래가 시작하는 높이
fz=lambda y:(y-FLOOR*2)*.55-70      # 바닥의 앞뒤 자리(좌표는 도트의 두 배)
def hue(c,k):return np.clip(C(c)*k,0,1)
def branch(g,x,y,h,seed,z,col,tip,rad=4.2,spread=.9,fog=0.,deep=4):
    """가지 산호"""
    R=np.random.default_rng(seed);todo=[(x,y,-math.pi/2+R.normal(0,.08),h*.36,rad,0)]
    while todo:
        a,b,t,l,r0,d=todo.pop(0);e=(a+math.cos(t)*l,b+math.sin(t)*l);m=(a+math.cos(t+R.normal(0,.25))*l*.5,b+math.sin(t+R.normal(0,.25))*l*.5);r1=r0*.74;q=tube(g,[(a,b,r0),(*m,(r0+r1)/2),(*e,r1)],5);k=min(1,(d+.6)/deep);n=round_n(q[2],q[3],q[4])
        g.put(q[0],mixc(col,tip,np.clip(k*.75+(fbm(q[0].X,q[0].Y,2.6,2.6,seed+d,2)-.5)*.7,0,1)),n,z+(1-q[2]**2)*r0*.7+d*.3,1,fog,line=1.)
        if d<deep-1:
            for i in range(2 if R.random()<.72 else 3):todo.append((*e,t+(i-(.5 if d else .5))*spread*R.uniform(.7,1.2)+R.normal(0,.16),l*R.uniform(.70,.92),r1,d+1))
        else:
            c=g.box(e[0]-r1-1,e[1]-r1-1,e[0]+r1+1,e[1]+r1+1);dd=np.hypot(c.X-e[0],c.Y-e[1])/(r1*1.15);g.put(c.sub(dd<1),tip,((c.X-e[0])/r1*.8,(c.Y-e[1])/r1*.8,.6),z+3,1,fog,line=1.)
def sponge(g,x,y,rad,h,z,col,rim,seed=1,fog=0.,lean=0.):
    """대롱 해면"""
    top=(x+lean*h,y-h);q=tube(g,[(x,y,rad*.72),(x+lean*h*.4,y-h*.5,rad*.95),(*top,rad)],6);r,L,Q,tx,ty,ra=q;rib=.5+.5*np.sin(np.arcsin(np.clip(Q,-1,1))*7+fbm(r.X,r.Y,5,9,seed,2)*5);g.put(r,C(col)*(.78+.34*rib)[...,None],round_n(Q,tx,ty),z+(1-Q*Q)*rad*.7,1-.25*(rib<.25),fog,line=1.)
    c=g.box(top[0]-rad-2,top[1]-rad*.6-2,top[0]+rad+2,top[1]+rad*.6+2);d=np.hypot((c.X-top[0])/rad,(c.Y-top[1])/(rad*.46));g.put(c.sub(d<1.12),rim,((c.X-top[0])/rad*.4,-.7,.5),z+rad*.8,1,fog,line=1.);g.put(c.sub(d<.72),hue(col,.52),(0,.2,.9),z+rad*.85,.8,fog)
def brain(g,x,y,rx,ry,z,col,groove,seed,fog=0.):
    """뇌산호"""
    r=g.box(x-rx-2,y-ry-2,x+rx+2,y+ry*.4);u,v=(r.X-x)/rx,(r.Y-y)/ry;q=u*u+v*v;wx=fbm(r.X,r.Y,9,8,seed,2)*16;wv=np.sin((r.X*.62+wx)*1.0+np.sin(r.Y*.5+wx*.6)*1.4);nz=np.sqrt(np.clip(1-q,0,1));gx=np.cos((r.X*.62+wx)+np.sin(r.Y*.5+wx*.6)*1.4)
    g.put(r.sub((q<1)&(v<.34)),mixc(col,groove,np.clip((-.15-wv)*1.7,0,1)),(u*.95+gx*.35,v*.95-.05,nz+.15),z+nz*rx*.5,1-.55*(wv<-.45),fog,line=1.)
def fan(g,x,y,h,w,seed,z,col,tip,fog=0.):
    """부채산호: 그물처럼 성긴 잎"""
    r=g.box(x-w,y-h-2,x+w,y+2);dx,dy=(r.X-x)/w,(y-r.Y)/h;a=np.arctan2(dx,np.maximum(dy,1e-3)*1.05);d=np.hypot(dx,dy)*(1+.10*np.sin(a*5+seed)+.06*np.sin(a*11));vein=np.abs(((a*5.2+np.sin(d*9+seed)*.22+20)%1)-.5)<.17;net=np.abs(((d*9.+np.sin(a*14)*.25)%1)-.5)<.20;m=(d<1)&(np.abs(a)<1.25)&(vein|net|(d<.12)|(d>.93))
    g.put(r.sub(m),mixc(col,tip,np.clip(d*1.1-.15,0,1)),(dx*.7,-.35,.7),z+1,1,fog,line=.7,thin=.35);t=tube(g,[(x,y+1,2.6),(x,y-h*.2,1.6)],1);g.put(t[0],col,round_n(t[2],t[3],t[4]),z+2,1,fog,line=1.)
def weed(g,x,y,h,seed,z,cols=('0f5a4a','3f9a4c','a4d45c'),fog=0.,sw=5.):
    """다시마: 굽이치는 넓은 잎"""
    R=np.random.default_rng(seed);p0=R.uniform(0,6.28);n=int(h/7)+2;P=[(x+math.sin(p0+i*.75)*sw*(i/n)**.6,y-h*i/(n-1)) for i in range(n)];t=tube(g,[(a,b,1.3) for a,b in P],4);g.put(t[0],cols[0],round_n(t[2],t[3],t[4]),z,1,fog,line=.7);D=[]
    for i in range(1,n):
        for s in (-1,1):
            k=R.random();c=C(cols[1])*(1-k)+C(cols[2])*k if s>0 else C(cols[1])*(1-k*.6)+C(cols[0])*k*.6;an=-math.pi/2+s*R.uniform(.55,.95);l=R.uniform(5.,8.)*(1-.35*i/n);a,b=P[i];D.append([a+math.cos(an)*l*.9,b+math.sin(an)*l*.9,l,2.3,an,s*.5,-.4,.7,*c,z+.5+.2*s,1,fog,.7,.35,.5])
    dabs(g,D)
def star(g,x,y,s,z,col='f0803c'):
    for i in range(5):a=i*1.2566-1.57;dabs(g,[[x+math.cos(a)*4*s,y+math.sin(a)*2.7*s,5.2*s,2.1*s,math.atan2(math.sin(a)*.68,math.cos(a)),math.cos(a)*.3,-.5,.8,*C(col),z,1,0,1.,0,.7]])
def shell(g,x,y,s,z,col='f8d8c0',flip=1):
    r=g.box(x-6*s,y-5*s,x+6*s,y+3*s);u,v=(r.X-x)/(5*s)*flip,(y+2*s-r.Y)/(6*s);a=np.arctan2(u,np.maximum(v,1e-3));d=np.hypot(u,v);rib=np.cos(a*13);g.put(r.sub((d<1+.05*rib)&(v>0)&(np.abs(a)<1.25)),C(col)*(.80+.24*rib)[...,None],(u*.8,-v*.6,.7),z,1,line=1.)
def sand(g):
    r=g.box(-1,FLOOR*2-10,W*2+1,H*2+1);ed=FLOOR*2+5*np.sin(r.X*.021+1.)+3*np.sin(r.X*.06);t=np.clip((r.Y-ed)/(H*2-FLOOR*2),0,1);sc=.35+1.0*t;wv=np.sin((r.Y-FLOOR*2)/(3.2+9*t)*2.2+fbm(r.X,r.Y,60,16,5,2)*9+np.sin(r.X*.03)*1.2);sp=fbm(r.X,r.Y,1.2,1.,6,1)
    A=mixc('b07c50','f0bc80',np.clip(.46+.26*wv+(fbm(r.X,r.Y,46,22,7,3)-.5)*1.7,0,1));A=A*(1-(sp>.82)*.18+(sp<.16)*.12)[...,None]*(1.06-.22*t)[...,None]
    g.put(r.sub(r.Y>ed),A,(.10*np.cos(r.X*.05),-.86-.18*wv,.55),fz(r.Y),1,.34*(1-t)**2.2);return
def timber(g,x0,y0,x1,y1,rad,z,seed):log(g,x0,y0,x1,y1,rad,z,seed,'9a5e34',line=1.,cap=False)
def back(g):
    """멀리 흐린 바위 봉우리들"""
    for x,y,rx,ry,f,s in ((40,150,34,70,.80,1),(108,140,26,52,.84,2),(178,128,30,64,.82,3),(300,132,32,60,.83,4),(368,146,30,74,.80,5),(440,150,40,78,.78,6),(238,176,120,38,.76,7)):rock(g,x,y+38,rx,ry,40+s,-400+s,'4a86a8','2c6488',None,fog=min(.93,f+.08),line=0.,cell=(.8,.8),crack=0.,bump=.4)
def cave(g):
    """가운데 진주 굴: 바위 언덕, 나무 틀, 안쪽 어둠"""
    for i,(x,y,rx,ry) in enumerate(((238,160,78,62),(172,186,38,32),(306,186,40,34),(202,130,36,34),(276,130,38,36),(238,100,38,28))):rock(g,x,y,rx,ry,60+i,-170+i*2,'7c8fae','40557e','c49a90',fog=.22,moss=.42,mossc=('2c7a6a','7ccaa0'),line=.9)
    r=g.box(190,106,286,222);u,v=(r.X-238)/39,(r.Y-216)/100;m=(np.abs(u)**2.6+np.clip(-v,0,2)**2.6<1);dep=np.clip(1-np.hypot(u,v*.9+.35)*1.0,0,1);g.put(r.sub(m),mixc('0a2038','164a66',dep),(0,0,1),-120,1)
    for x,s in ((200,1),(276,2)):timber(g,x,116,x+(1 if s==2 else -1),218,5.2,-112,s)
    timber(g,188,116,288,114,5.6,-104,3)
    for x in (200,276):nail(g,x,115,-96,0,1.3)
    for x,s in ((178,14),(298,14)):timber(g,x+(8 if x<200 else -8),124,x-(5 if x<200 else -5),122,2.6,-100,7);lantern(g,x,124,s,-92,on='ffc860')
    # 발자국 간판
    for x in (222,254):rope(g,[(x,119),(x,126)],1.,-100,line=.5)
    plank(g,(211,125),(54,0),(0,20),(0,-.1,1),-96,'d08a48',5,line=1.);d=[(238,138.6,5.,3.9),(229.4,133.4,2.2,2.5),(235,130.2,2.2,2.6),(241,130.2,2.2,2.6),(246.6,133.4,2.2,2.5)]
    for a,b,p,q in d:c=g.box(a-p-1,b-q-1,a+p+1,b+q+1);g.put(c.sub(np.hypot((c.X-a)/p,(c.Y-b)/q)<1),'fff0c8',(0,0,1),-94,1)
def sides(g):
    """양옆 바위벽과 산호"""
    for i,(x,y,rx,ry) in enumerate(((-6,120,34,70),(14,186,38,40),(-8,40,30,54),(470,112,36,76),(458,186,42,42),(484,36,32,56),(60,206,20,14),(410,206,24,15))):rock(g,x,y,rx,ry,80+i,-90+i*2,'6f7fa8','37477a','b88a96',fog=.10,moss=.36,mossc=('246a62','6cc094'),line=1.)
    sponge(g,46,204,9,54,-60,'9450c4','c890e8',1,.04,-.06);sponge(g,66,210,8,36,-55,'7c42b8','b880e0',2,.02,.10);sponge(g,30,212,8,34,-52,'a45cd0','d8a0f0',3,0,-.10)
    branch(g,92,212,62,11,-56,'c8324c','ff9a8c',4.6,.92,.04);brain(g,20,232,26,24,-34,'f0b040','a8602a',21)
    fan(g,398,206,66,44,31,-60,'a82c7c','f088c0',.04);branch(g,438,214,70,13,-54,'e8762c','ffd08a',5.,.88,.02);sponge(g,372,214,7,30,-50,'2c9ca8','80dcd8',5,.03,.05);brain(g,456,236,24,22,-32,'6cc46a','2a7a50',22)
def garden(g):
    """바위 둘레의 작은 산호들"""
    branch(g,166,214,34,31,-70,'d84c8c','ffb4d8',3.2,.95,.10,3);sponge(g,182,214,5,20,-66,'d8a030','ffe090',32,.08);brain(g,322,214,13,12,-72,'d8648c','8a2c58',33,.10);branch(g,306,216,30,34,-66,'40a8b8','b8f8f0',3.,.95,.08,3)
    fan(g,150,206,26,18,35,-84,'c86a2c','f8b868',.18);sponge(g,340,212,5,24,-74,'c04c5c','f09c90',36,.12,.08);sponge(g,349,214,4.4,16,-72,'a83c50','e88880',37,.10,.16)
    for x,y,s,c in ((108,226,1.,'f0a0c8'),(376,232,1.1,'b8a0f0')):   # 말미잘
        for i in range(11):
            a=-math.pi/2+(i-5)*.17;l=22*s*(1-.012*(i-5)**2);t=tube(g,[(x+(i-5)*.9*s,y,1.7*s),(x+(i-5)*1.4*s+math.cos(a)*l*.4+math.sin(i*2.1),y-l*.55,1.7*s),(x+(i-5)*1.6*s+math.cos(a)*l*.8+math.sin(i*1.3+1)*1.6,y-l,1.5*s)],4);g.put(t[0],mixc(hue(c,.62),c,np.clip(t[1]/t[1].max(),0,1)),round_n(t[2],t[3],t[4]),fz(y)+6-abs(i-5)*.4,1,.03,line=.8)
def bits(g):
    """모래 위 잔것들"""
    R=np.random.default_rng(4)
    for x,y,rx,ry in ((150,218,8,5),(322,222,9,5),(60,250,7,4),(424,262,8,5),(20,330,14,9),(462,336,16,10),(226,344,7,4),(330,262,6,3.5),(140,262,6,3.5)):rock(g,x,y,rx,ry,int(x),fz(y)+2,'8a98b4','4c5c86','c8a090',line=1.)
    star(g,92,252,1.25,fz(260),'f0803c');star(g,392,326,1.5,fz(334),'f06a8c');shell(g,146,328,1.5,fz(330));shell(g,306,344,1.2,fz(346),'ffc8d8',-1);shell(g,414,238,1.,fz(240),'f8e8b8')
    for x,y,n in ((118,234,9),(356,240,10),(44,300,12),(436,300,12),(196,330,7)):xs=x+R.normal(0,5,n);ys=y+R.uniform(-2,2,n);grass(g,xs,ys,fz(ys)+2,int(x),(9,20),('1f7a5c','9ad468'),2.4,0,.4,.6)
ENV=Env((-.42,-.80,.56),(.80,.84,.76),(.30,.58,.74),(.40,.38,.32),'2c9cc0',steps=(.06,.30,.58,.84),rim='d8fff0',rim_a=.34)
def rays(g):
    """물 위에서 비스듬히 내려오는 빛줄기"""
    x=g.X+g.Y*.46;a=np.zeros(g.X.shape,np.float32)
    for c,w,k in ((96,15,.9),(150,8,.6),(206,22,1.),(276,11,.7),(330,18,.85),(414,13,.7),(486,20,.6)):a=np.maximum(a,k*np.exp(-((x-c)/w)**4))
    return a*sm(300,40,g.Y)
def scene_bg():
    g=G(W*2,H*2);back(g);sand(g);cave(g);sides(g);garden(g);bits(g)
    bg=np.repeat(grad_y(g.h,[(0,'a4f4ec'),(36,'5cdce0'),(90,'2cb0cc'),(150,'1c86b4'),(210,'186c9c'),(H*2,'186c9c')])[:,None],g.w,1);n=fbm(g.X,g.Y,70,26,9,3)-.5;bg=bg*(1+n*.16)[...,None];sf=np.exp(-g.Y/9.)*(fbm(g.X,g.Y,26,4,10,2)>.5);bg=bg+(sf*.35)[...,None]
    lamp=[(238,196,-60,C('ffd890')*1.3,70),(238,176,-90,C('9affea')*.6,46)]
    im=shade(g,ENV,fogmap=bg,ka=.80,shadow_len=26,lights=lamp);m=g.Z>-9e5;im=np.where(m[...,None],im,bg);ry=rays(g)[...,None];im=im+(1-im)*ry*np.where(m,.10,.26)[...,None]*C('e8fff0');vg=1-.20*np.clip(np.hypot((g.X-238)/300,(g.Y-190)/260)-.55,0,1);return finish(im*vg[...,None],np.ones(m.shape,bool),112)
# ── 대왕조개: 벌어지는 다섯 장면, 등급 색 일곱 가지
GRADE=[dict(a='a8aeb8',b='5a6070',nac='e6dcd8',nac2='8a7c8c',man='86c4c8',gem='dff4f4'),
 dict(a='74c890',b='28644c',nac='f0e6d4',nac2='7c8c78',man='38b88c',gem='c4ffd8'),
 dict(a='62a4ec',b='26489a',nac='e8ecf8',nac2='6c7cb0',man='3cb8e8',gem='c8f0ff'),
 dict(a='b084ec',b='5430a0',nac='f4e4f8',nac2='8c68b0',man='d868e0',gem='f4d0ff'),
 dict(a='f6b848',b='a04c14',nac='fff0dc',nac2='b88460',man='ff8a3c',gem='fff0a0'),
 dict(a='f0604c',b='8c1428',nac='ffe8e0',nac2='b06470',man='ff5c7c',gem='ffd0c0'),
 dict(a='5c3c9c',b='1a0c3c',nac='ffeef8',nac2='9a64b8',man='ff70d8',gem='fff4c0',rib='ffd860')]
OPEN=(0.,.24,.52,.80,1.)
CW,CH=44,42          # 조개 칸(도트)
def clam(k,op):
    p=GRADE[k];g=G(CW*2,CH*2);x,yl=CW,56.;rx,ry=36.,20.
    def lip(X,a=1.):return np.cos((X-x)/rx*math.pi*2.5)*(4.6*a)*np.clip(1.15-np.abs(X-x)/rx,0,1)**.35      # 물결 입술
    def shellskin(r,cx,cy,sg,sq=1.):
        dx,dy=r.X-cx,(r.Y-cy)*sg/sq;an=np.arctan2(dx,np.maximum(dy,.5));d=np.hypot(dx,dy);rib=np.cos(an*8.6);grow=np.sin(d*.62+rib*1.1);A=mixc(p['b'],p['a'],np.clip(.55+.42*rib+.14*grow+(fbm(r.X,r.Y,4,3,9+k,2)-.5)*.6,0,1))
        if 'rib' in p:A=np.where((rib>.90)[...,None],C(p['rib']),A)
        return A,rib,np.sin(an)
    # 뒤쪽 위 껍데기: 벌어질수록 부채처럼 서고 안쪽 진주층이 보인다
    r=g.box(0,0,CW*2,CH*2);u=(r.X-x)/rx;ed=np.sqrt(np.clip(1-u*u,0,1));lp=lip(r.X);fanr=ed**.62;low=yl+lp-op*40*fanr;top=low-(19-13.5*op)*fanr-2.*(op>.1)
    A,rib,sn=shellskin(r,x,yl+4,-1,1.);m=(np.abs(u)<1)&(r.Y>=top)&(r.Y<=low+1)&(ed>.05);v=np.clip((r.Y-top)/np.maximum(low-top,1),0,1)
    g.put(r.sub(m),A,(u*.8,-.75+v*.9,.55),-6-4*v,1-.32*(rib<-.45),0,line=1.)
    if op>.12:
        m2=(np.abs(u)<.985)&(r.Y>low)&(r.Y<yl+6);v=np.clip((r.Y-low)/np.maximum(yl+4-low,1),0,1);dx=r.X-x;an=np.arctan2(dx,np.maximum(yl+10-r.Y,1.));rb=np.cos(an*8.6);A=mixc(p['nac'],p['nac2'],np.clip(v*1.05-.05+(1-ed)*.35-.26*rb,0,1));g.put(r.sub(m2),A,(-u*.6-np.sin(an*8.6)*.35,.10-.5*v,.8),-8,1-.45*v**2-.22*(rb<-.55),0)
        m3=(np.abs(u)<.99)&(r.Y>=low-1.2)&(r.Y<=low+1.6);g.put(r.sub(m3),hue(p['nac'],1.05),(0,-.6,.8),-5.,1,0)
        # 살
        my=yl+lip(r.X)*.9-5-3.5*op;q=(np.abs(u)<.93)&(r.Y>my-3.4-1.8*np.sin(u*15+k))&(r.Y<yl+8);t=np.clip((r.Y-my+5)/10,0,1);sp=fbm(r.X,r.Y,3,2.4,77+k,2)>.60;A=mixc(hue(p['man'],1.12),hue(p['man'],.50),t);A=np.where(sp[...,None],C(p['gem'])*.92,A);g.put(r.sub(q),A,(u*.4,-.75+t*.7,.6),-2.,1-.25*t,0,line=.8)
    # 앞쪽 아래 껍데기
    dn=yl+lip(r.X)+1.;bot=yl+2+ry*ed*1.08;m=(np.abs(u)<1)&(r.Y>=dn)&(r.Y<=bot);A,rib,sn=shellskin(r,x,yl-8,1,.86);v=np.clip((r.Y-dn)/np.maximum(bot-dn,1),0,1);g.put(r.sub(m),A,(u*.85+rib*0,-.42+v*1.1,.70),4+6*ed*(1-v),1-.34*(rib<-.45)-.25*v**3,0,line=1.)
    m=(np.abs(u)<.99)&(np.abs(r.Y-dn-.6)<1.5);g.put(r.sub(m),mixc(p['a'],'ffffff',.42+0*u),(0,-.8,.6),11,1,0)
    return g
def outline(im,c='1a1420'):
    """바깥에 짙은 테두리 한 칸(펫 그림과 같은 선)"""
    a=im[...,3]>0;k=np.zeros((3,3),np.uint8);k[1]=1;k[:,1]=1;e=cv2.dilate(np.pad(a,1).astype(np.uint8),k)[1:-1,1:-1].astype(bool)&~a;im=im.copy();im[e]=(*[int(v*255) for v in C(c)],255);return im
OBJ=Env((-.45,-.72,.62),(.86,.86,.80),(.42,.54,.66),(.40,.36,.36),'000000',steps=(.04,.28,.56,.82),rim='ffffff',rim_a=.30)
def row(gs,k=44,e=OBJ,lights=(),glow=None):
    """장면들을 같은 색 수로 한 줄에"""
    I=[];M=[]
    for g in gs:im=shade(g,e,ka=.78,jitter=.06,shadow_len=10,lights=lights);c,m=shrink(im,g.Z>-9e5);I.append(c);M.append(m)
    c=np.concatenate(I,1);m=np.concatenate(M,1);q=quant(np.where(m[...,None],c,c[m].mean(0)),k);o=np.dstack([(np.clip(q,0,1)*255+.5).astype(np.uint8),m.astype(np.uint8)*255]);n=len(gs);w=o.shape[1]//n;return np.concatenate([outline(o[:,i*w:(i+1)*w]) for i in range(n)],1)
def pearl_(g,x,y,R,z,tint='ffffff',seed=0):
    r=g.box(x-R-1,y-R-1,x+R+1,y+R+1);u,v=(r.X-x)/R,(r.Y-y)/R;q=u*u+v*v;n=np.sqrt(np.clip(1-q,0,1));k=np.clip(.5+u*.5+v*.5,0,1);A=mixc('fffaf4','c8b4d8',k**1.4)*C(tint);A=np.where((np.hypot(u+.36,v+.42)<.24)[...,None],1.,A);A=A+(np.hypot(u-.45,v-.45)<.32)[...,None]*C('60c0d8')*.22;g.put(r.sub(q<1),np.clip(A,0,1.),(u,v,n+.1),z+n*R,1,0,line=.9)
# ── 진주 상자: 빈 상자부터 넘치는 상자까지 여섯 장면
BW,BH=62,56
def chest(f):
    g=G(BW*2,BH*2);x=BW;yb=98.;w=42.;R=np.random.default_rng(5);wood='a0522c'
    # 젖혀진 뚜껑 안쪽
    P=curve_=[(x-w-1,58),(x-w-3,34),(x-w+6,18),(x-20,10),(x,8),(x+20,10),(x+w-6,18),(x+w+3,34),(x+w+1,58)];r=g.poly([tuple(q) for q in spline(P,6)]+[(x+w,60),(x-w,60)]);u,v=(r.X-x)/w,(r.Y-8)/50;rib=np.abs(((u*3.+.5)%1)-.5)<.07;A=mixc('8c2438','4a0f28',np.clip(np.abs(u)*.6+v*.45+(fbm(r.X,r.Y,7,6,3,2)-.5)*.5,0,1));A=np.where(rib[...,None],C('5c1428'),A);g.put(r,A,(-u*.5,.25-v*.3,.8),-20,1-.35*sm(.55,1.,v),0,line=1.)
    t=tube(g,[(a,b,3.4) for a,b in P],6);g.put(t[0],mixc('f8c84c','b87420',np.clip(.5+t[2]*.6,0,1)),round_n(t[2],t[3],t[4]),-14+(1-t[2]**2)*2,1,0,line=1.)
    for a,b in ((x-w-2,36),(x-20,10),(x+20,10),(x+w+2,36)):c=g.box(a-6,b-6,a+6,b+6);d=np.hypot(c.X-a,c.Y-b);g.put(c.sub(d<4.8),'ffe08a',((c.X-a)/6,(c.Y-b)/6,.7),-9,1,0,line=1.)
    r=g.box(x-w+1,48,x+w-1,66);g.put(r,'1c0c18',(0,.3,.8),-12,1)      # 안쪽 어둠
    # 진주 더미: 아래층부터 차곡차곡
    rows=(0,1,2,3,4,5)[f];k=0
    for j in range(rows-1,-1,-1):
        n=6-j if f<5 else 7-j
        for i in range(n):
            a=x+(i-(n-1)/2)*11.6+R.uniform(-1.3,1.3);b=60-j*8.6+R.uniform(-1.2,1.2)+abs(i-(n-1)/2)*.9;pearl_(g,a,b,R.uniform(6.0,6.8),-11+(rows-j)*.9+i*.03,('ffffff','ffeade','ece0ff','ffe0ea','e2f4ff')[k%5]);k+=1
    # 앞판
    for i in range(3):plank(g,(x-w,64+i*11.4),(2*w,0),(0,11.2),(0,-.04,1),6,wood,30+i,line=.9,dark=.36,wear=.3)
    gold=lambda q,n_,z,seed=1:(lambda r:g.put(r,mixc('f4c44c','9a5a18',np.clip(.25+(r.Y-q[0][1])/max(4.,q[2][1]-q[0][1])*.7+(fbm(r.X,r.Y,4,3,seed,2)-.5)*.5,0,1)),n_,z,1,0,line=1.))(g.poly(q))
    gold([(x-w-3,60),(x+w+3,60),(x+w+3,65.5),(x-w-3,65.5)],(0,-.5,.8),10);gold([(x-w-2,93.5),(x+w+2,93.5),(x+w+2,98),(x-w-2,98)],(0,-.1,1),9)
    for a in (x-w-2,x+w-5):gold([(a,60),(a+7,60),(a+7,98),(a,98)],(-.2 if a<x else .2,-.1,1),11)
    c=g.box(x-12,64,x+12,92);q=np.abs((c.X-x)/10.5)**3+np.abs((c.Y-77)/12.)**3;g.put(c.sub(q<1),mixc('ffe488','c07a24',np.clip((c.Y-66)/24,0,1)),((c.X-x)/14,(c.Y-77)/16-.2,.8),14,1,0,line=1.);pw=((x,79,4.2,3.4),(x-5.4,73.4,2.,2.4),(x-1.9,70.6,2.,2.4),(x+1.9,70.6,2.,2.4),(x+5.4,73.4,2.,2.4))
    for a,b,p_,q_ in pw:c=g.box(a-p_-1,b-q_-1,a+p_+1,b+q_+1);g.put(c.sub(np.hypot((c.X-a)/p_,(c.Y-b)/q_)<1),'5a2a10',(0,.3,.9),15,1,0)
    if f==5:
        for a,b,q in ((x-w-9,97,5.4),(x-w-1,101,5.),(x+w+8,98,5.6),(x+w+1,102,4.6),(x-24,103,4.8),(x+19,104,5.2)):pearl_(g,a,b,q,20)
    elif f==4:
        for a,b,q in ((x+w+7,99,5.2),(x-w-6,100,4.8)):pearl_(g,a,b,q,20)
    return g
def front():
    """앞쪽 아래 귀퉁이의 산호와 해초(펫 앞에 덮인다)"""
    g=G(W*2,H*2);Z0=60
    branch(g,10,366,64,51,Z0,'b8283c','ff8a7c',5.,.9);sponge(g,40,362,8,22,Z0+4,'7c42b8','b880e0',52,0,-.1);brain(g,466,362,30,24,Z0,'e0a038','9a5824',53);fan(g,440,360,30,20,54,Z0-6,'a82c7c','f088c0')
    im=shade(g,ENV,ka=.62,shadow_len=10);return finish(im*.86,g.Z>-9e5,40)
def pearls():
    """진주 한 알: 작은 것, 큰 것"""
    F=[]
    for q in (6.6,8.8):g=G(26,26);pearl_(g,13,13,q,0);F.append(g)
    return row(F,18)
def kelp():
    """흔들리는 해초 네 가지(긴 것 둘, 짧은 것, 앞쪽 것). 칸 28×72"""
    F=[]
    for h,sd,k,c in ((132,1,.92,('0f5a4a','3f9a4c','a4d45c')),(112,3,.92,('145a52','3a8f5a','90cc70')),(46,5,.92,('0f5a4a','3f9a4c','a4d45c')),(76,63,.74,('0c4a3c','2f8444','8cc450'))):
        g=G(56,144);weed(g,28,143,h,sd,0,c,0,4.5);im=shade(g,ENV,ka=.80,shadow_len=6)*k;F.append(finish(im,g.Z>-9e5,16))
    return np.concatenate(F,1)
def dotpic(f,w,h,n=1):
    """점마다 색을 정하는 작은 효과 그림: f(장면,x,y)→(색,진하기)"""
    o=np.zeros((h,w*n,4),np.uint8)
    for i in range(n):
        for y in range(h):
            for x in range(w):
                q=f(i,x-(w-1)/2,y-(h-1)/2)
                if q:o[y,i*w+x]=(*[int(v*255) for v in C(q[0])],int(255*q[1]))
    return o
def hit(i,x,y):
    """콕 찍을 때 튀는 별"""
    r=(4.2,7.6,8.6,8.8)[i];r0=(0,0,3.4,6.6)[i];d=math.hypot(x,y);a=math.atan2(y,x);k=abs(math.cos(a*2)) if i<2 else abs(math.cos(a*4+.4));w=(1-d/r)*(3.2 if i<2 else 1.5);t=min(abs(x),abs(y)) if i<2 else abs(math.sin(a*4))*d*.5
    if i<2:t=min(t,abs(abs(x)-abs(y))*.72+(.9 if d>r*.62 else 0))
    if d<r and d>=r0 and t<w:return ('ffffff' if d<r*.55 else ('fff2a0' if d<r*.8 else 'ffc040'),1)
def poof(i,x,y):
    """모래가 풀썩"""
    R=np.random.default_rng(3)
    for j in range(9):
        a=R.uniform(-1,1);sp=R.uniform(.5,1);cx=a*(2.5+i*2.3)*1.25;cy=5-abs(math.cos(a*1.4))*(1+i*1.7)*sp*1.3;r=(2.4,3.3,3.2,2.4,1.3)[i]*R.uniform(.6,1.1)
        d=math.hypot(x-cx,y-cy)
        if d<r:return ('f8e4b4' if (y-cy)<-.2*r else ('e0bc84' if d<r*.8 else 'b88c58'),(1,1,.9,.7,.5)[i])
def shine(i,x,y):
    """진주가 나올 때 도는 빛살"""
    d=math.hypot(x,y);a=math.atan2(y,x)+i*.131;k=math.cos(a*6);R=15.*(.80+.20*math.cos(a*12))
    if d>R or d<3.5:return None
    b=B4[int(y+15)%4,int(x+15)%4]+.47;v=(k-.25)*1.3*(1-d/R*.75)
    if v>b*.9:return ('fff8d0',.80)
    if v>b*.55:return ('ffe88a',.55)
def bub(i,x,y):
    r=(1.6,2.6,3.6,4.4)[i];d=math.hypot(x,y)
    if d<r and d>=r-1.15:return ('e8ffff' if x+y<0 else '9ad8ec',.95)
    if d<r:return ('ffffff',1) if (x+r*.42)**2+(y+r*.42)**2<(.55+.12*i)**2*1.3 else ('c8f4ff',.20)
def fx():
    png(dotpic(hit,19,19,4),str(OUT/'fx_hit.png'));png(dotpic(poof,25,15,5),str(OUT/'fx_poof.png'));png(dotpic(shine,31,31,4),str(OUT/'fx_shine.png'));png(dotpic(bub,9,9,4),str(OUT/'fx_bubble.png'))
if __name__=='__main__':
    w=sys.argv[1:]
    if not w or 'bg' in w:png(scene_bg(),str(OUT/'bg.png'))
    if not w or 'clam' in w:
        for k in range(7):png(row([clam(k,o) for o in OPEN]),str(OUT/('clam_%d.png'%k)))
    if not w or 'chest' in w:png(row([chest(f) for f in range(6)],56),str(OUT/'chest.png'))
    if not w or 'front' in w:png(front(),str(OUT/'front.png'))
    if not w or 'pearl' in w:png(pearls(),str(OUT/'pearl.png'))
    if not w or 'kelp' in w:png(kelp(),str(OUT/'kelp.png'))
    if not w or 'fx' in w:fx()
