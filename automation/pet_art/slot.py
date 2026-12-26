"""2.40 펫 뽑기 기계: 몸통, 손잡이, 등, 조개 왕관, 무대 배경, 큰 물방울, 등급 글자.
낚시터 배경과 같은 붓으로 그린다. 도트 한 칸 = 폰 3픽셀(기계는 폰 해상도 층에 그린다). 좌표 u = 폰 2픽셀이라 게임 화면 칸의 두 배다.
사용: python3 automation/pet_art/slot.py [이름…]   → game/art/pet_hut/slot2/*.png
"""
import os,sys,pathlib
os.environ['DOT']='3'
HERE=pathlib.Path(__file__).resolve();sys.path.insert(0,str(HERE.parents[1]/'spot_art'));sys.path.insert(0,str(HERE.parent))
from scene import *
from crag import *
from common import png
from PIL import ImageFont,ImageDraw,Image
OUT=HERE.parents[2]/'game/art/pet_hut/slot2';OUT.mkdir(parents=True,exist_ok=True)
CX=271.5                                   # 기계 가운데
WX0,WX1,WY0,WY1=133.5,409.5,256.,496.      # 릴 창(slot_machine.gd의 WINDOW_POS, CELL과 같다)
hue=lambda c,k:np.clip(C(c)*k,0,1)
def gold(g,r,n,z,seed=1,line=1.,occ=1.,k=1.):
    """누런 쇠: 위는 밝고 아래는 붉다"""
    if r is None or not r.m.any():return
    y0,y1=r.Y[r.m].min(),r.Y[r.m].max();t=(r.Y-y0)/max(2.,y1-y0);A=mixc('ffd65c','b0641c',np.clip(.18+t*.62+(fbm(r.X,r.Y,7,3,seed,2)-.5)*.5,0,1))*k;g.put(r,A,n,z,occ,0,line=line)
def rrect(g,x0,y0,x1,y1,q):
    """모서리가 둥근 네모와, 가장자리까지의 거리"""
    r=g.box(x0,y0,x1,y1);cx,cy=(x0+x1)/2,(y0+y1)/2;dx,dy=np.abs(r.X-cx)-(x1-x0)/2+q,np.abs(r.Y-cy)-(y1-y0)/2+q;d=np.hypot(np.maximum(dx,0),np.maximum(dy,0))+np.minimum(np.maximum(dx,dy),0)-q;r.m=d<0;return r,-d
def bevel(g,x0,y0,x1,y1,q,w,z,seed=1,h=7.):
    """둥근 네모 금테: 바깥에서 안으로 볼록하게"""
    r,d=rrect(g,x0,y0,x1,y1,q);cx,cy=(x0+x1)/2,(y0+y1)/2;m=d<w;t=np.clip(d/w,0,1);s=np.cos(t*math.pi);dx,dy=np.gradient(d,axis=1)*S,np.gradient(d,axis=0)*S;r2=r.sub(m);A=mixc('ffd65c','b0641c',np.clip(.45-s*.05+dy*s*.42+(fbm(r.X,r.Y,9,5,seed,2)-.5)*.4,0,1));g.put(r2,A,(-dx*s*.9,-dy*s*.9,.75),z+np.sin(t*math.pi)*h,1,0,line=1.)
def lacquer(g,p,z,seed,a='d23a44',b='7c1230',n=(0,-.05,1),gloss=.5,line=1.,holes=()):
    """옻칠한 나무"""
    r=g.poly(p,holes);y0,y1=r.Y.min(),r.Y.max();t=(r.Y-y0)/(y1-y0);gr=grain(r.Y,r.X,seed,1.6);A=mixc(a,b,np.clip(.10+t*.62+(fbm(r.X,r.Y,60,40,seed+1,2)-.5)*.6,0,1));A=A*(1-.10*sm(.60,.68,gr))[...,None];u=(r.X-CX)/190;g.put(r,A,(n[0]+u*.45,n[1]-.12+t*.25,n[2]),z,1,0,line=line);return r
def jewel(g,x,y,R,col,z,on=1.,ring=True):
    """둥근 등"""
    if ring:c=g.box(x-R-5,y-R-5,x+R+5,y+R+5);d=np.hypot(c.X-x,c.Y-y);q=c.sub((d<R+3.6)&(d>R-1));gold(g,q,((c.X-x)/(R+4)*.8,(c.Y-y)/(R+4)*.8,.6),z,3)
    c=g.box(x-R-1,y-R-1,x+R+1,y+R+1);u,v=(c.X-x)/R,(c.Y-y)/R;q=u*u+v*v;A=mixc(hue(col,1.25),hue(col,.45),np.clip(.2+q*.8,0,1));A=np.where((np.hypot(u+.36,v+.40)<.26)[...,None],1.,A);g.put(c.sub(q<1),A if on else A*.42,(u,v,np.sqrt(np.clip(1-q,0,1))+.2),z+3,1,0,emis=(hue(col,1.)*np.clip(1.1-q*.7,0,1)[...,None]*.75) if on else None,line=.8)
def pillar_(g,x,y0,y1,R,z,a='fff2e0',b='e8505c'):
    """사탕무늬 기둥"""
    r=g.box(x-R,y0,x+R,y1);u=(r.X-x)/R;an=np.arcsin(np.clip(u,-1,1));k=((r.Y/30.+an*.62)%1)<.5;A=np.where(k[...,None],C(a),C(b));ed=np.abs((((r.Y/30.+an*.62)%.5)/.5)-.0)<.07;A=np.where(ed[...,None],C('f0b83c'),A);g.put(r,A,(u*.95,-.05,np.sqrt(np.clip(1-u*u,0,1))+.1),z+(1-u*u)*R*.6,1,0,line=1.)
    for y,h,w in ((y0,16,6),(y1,16,6),((y0+y1)/2,10,4)):r,d=rrect(g,x-R-w,y-h/2,x+R+w,y+h/2,4);v=(r.Y-y)/(h/2);u=(r.X-x)/(R+w);gold(g,r,(u*.85,v*.7-.1,.6),z+R*.7+(1-v*v)*3,int(y))
def scallop(g,x,y,R0,R1,n,z,a,b,rib,a0=-1.35,a1=1.35,seed=1,lip=5.,shadow=0.):
    """부채 조개 무늬 판(기계 머리)"""
    r=g.box(x-R1-8,y-R1-8,x+R1+8,y+4);dx,dy=r.X-x,y-r.Y;an=np.arctan2(dx,np.maximum(dy,1e-3));d=np.hypot(dx,dy);k=(an-a0)/(a1-a0)*n;fr=np.abs((k%1)-.5)*2;R_=R1-lip*2*fr**2.2;m=(an>a0)&(an<a1)&(d<R_)&(d>R0);dome=np.cos((k%1-.5)*math.pi);nx=np.sin((k%1-.5)*math.pi);t=np.clip((d-R0)/(R1-R0),0,1)
    A=mixc(b,a,np.clip(.15+.55*dome+.35*t+(fbm(r.X,r.Y,9,9,seed,2)-.5)*.4,0,1));A=np.where((fr>.90)[...,None],C(rib),A);g.put(r.sub(m),A,(nx*np.cos(an)*.75+np.sin(an)*.2,nx*np.sin(an)*.75-np.cos(an)*.35,.65),z+dome*5,1-.4*(fr>.93),0,line=1.);e=m&(d>R_-7);gold(g,r.sub(e),(np.sin(an)*.6,-np.cos(an)*.6,.6),z+8,seed+1)
def body():
    """몸통. 가운데 (CX), 위에서부터 왕관 받침, 간판, 릴 창, 단추판, 진주 받침, 굽"""
    g=G(540,720)
    # 굽
    lacquer(g,[(74,628),(469,628),(484,694),(59,694)],0,11,'b02c3c','5a0c24',(0,-.1,1));gold(g,g.poly([(52,684),(491,684),(496,702),(47,702)]),(0,-.3,.9),6,12);gold(g,g.poly([(70,622),(473,622),(477,634),(66,634)]),(0,-.4,.8),8,13)
    for x in (78,465):gold(g,g.poly([(x-20,700),(x+20,700),(x+14,713),(x-14,713)]),(0,.1,1),2,14)
    # 몸
    lacquer(g,[(96,214),(447,214),(455,628),(88,628)],10,21)
    for x in (92,451):pillar_(g,x,232,618,14,30)
    # 간판 머리: 부채꼴 + 네모 판
    scallop(g,CX,236,40,190,13,14,'ff7a7a','a01838','ffd65c',-1.22,1.22,31,4.)
    r,d=rrect(g,128,150,415,226,26);A=mixc('1c2c6c','0c1238',np.clip((r.Y-150)/76+(fbm(r.X,r.Y,30,20,33,2)-.5)*.5,0,1));st=(fbm(r.X,r.Y,2.2,2.2,34,1)>.93);A=np.where(st[...,None],C('8ab0ff')*.8,A);g.put(r,A,(0,0,1),30,1,0,line=1.);bevel(g,120,142,423,234,32,14,34,35)
    # 릴 창: 상아색 릴과 금테
    r=g.box(WX0-4,WY0-4,WX1+4,WY1+4);v=(r.Y-(WY0+WY1)/2)/((WY1-WY0)/2);cu=np.clip(1-v*v,0,1)**.5;col=((r.X-WX0)/92.)%1;A=mixc('6a5048','fff4dc',np.clip(cu*1.25-.10,0,1));A=A*(1-.10*(np.abs(col-.5)>.44))[...,None];PAPER=r;g.put(r,A,(0,0,1),12,1,0)
    bevel(g,WX0-16,WY0-16,WX1+16,WY1+16,16,17,40,41,9.)
    for x in (WX0-7,WX1+7):
        for y in (WY0-7,WY1+7):jewel(g,x,y,5.4,'5ad8e8',54,1.)
    # 단추판: 앞으로 기운 판
    lacquer(g,[(112,514),(431,514),(446,552),(97,552)],44,51,'2f9ea4','0f4c60',(0,-.6,.7));gold(g,g.poly([(94,550),(449,550),(451,561),(92,561)]),(0,.1,1),50,52);gold(g,g.poly([(110,510),(433,510),(434,516),(109,516)]),(0,-.7,.6),48,53)
    # 아래판과 진주 나오는 곳
    r,d=rrect(g,164,570,379,618,18);A=mixc('3a0c1e','12040c',np.clip((r.Y-570)/48,0,1));g.put(r,A,(0,.2,.9),24,.8,0);bevel(g,156,562,387,624,24,11,30,61,5.)
    R=np.random.default_rng(6)
    for i in range(34):
        x=CX+R.uniform(-1,1)*92;y=613-abs(R.normal(0,1))*7*(1-abs(x-CX)/130);q=R.uniform(6.5,8.5);c=g.box(x-q-1,y-q-1,x+q+1,y+q+1);u,v=(c.X-x)/q,(c.Y-y)/q;e=u*u+v*v;A=mixc('fffaf4','bcaad0',np.clip(.4+u*.45+v*.55,0,1));A=np.where((np.hypot(u+.36,v+.4)<.25)[...,None],1.,A);cl=c.Y<612.5;g.put(c.sub((e<1)&cl),A,(u,v,np.sqrt(np.clip(1-e,0,1))+.1),26+i*.05,1,0,line=.9)
    for x in (128,415):      # 발자국 금장식
        for a,b,p,q in ((0,6,9,7.4),(-11,-5,4.2,5),(-4,-11,4.2,5.2),(4,-11,4.2,5.2),(11,-5,4.2,5)):c=g.box(x+a-p-1,592+b-q-1,x+a+p+1,592+b+q+1);u,v=(c.X-x-a)/p,(c.Y-592-b)/q;gold(g,c.sub(u*u+v*v<1),(u*.7,v*.7-.2,.6),20+(1-u*u-v*v)*3,62)
    for x,y in BULB:jewel(g,x,y,5.6,'ffe9a0',60,0.)
    return g
# 전구 자리(u): 부채 끝마다 하나씩, 간판 둘레, 창 양옆
def bulbs():
    o=[]
    for i in range(13):an=-1.22+2.44*(i+.5)/13;o.append((CX+math.sin(an)*181,236-math.cos(an)*181))
    for i in range(9):o.append((148+i*30.9,143));o.append((148+i*30.9,233)) if 0 else None
    for i in range(7):o.append((126,268+i*36));o.append((417,268+i*36))
    return [q for q in o if q]
BULB=bulbs()
def reel_paper(im):
    """릴 종이: 둥글게 말린 상아색(빛 얼룩이 없게 따로 칠한다)"""
    k=S/DOT;x0,x1,y0,y1=[int(round(v*k)) for v in (WX0-4,WX1+4,WY0-4,WY1+4)];h=y1-y0;w=x1-x0;v=(np.arange(h)+.5)/h*2-1;cu=np.sqrt(np.clip(1-(v*.97)**2,0,1));b=np.tile(B4,(h//4+1,w//4+1))[:h,:w];lv=np.clip(np.round(cu[:,None]*9+b*.9)/9,0,1);A=mixc('5a3c40','fff3da',np.clip(lv*1.12-.12,0,1))
    c=((np.arange(w)+x0)/k-WX0)/92.;f=np.abs((c%1)-0.);e=np.minimum(f,1-f)*92;A=A*(1-.28*(e<3.4)[None,:,None])
    reg=im[y0:y1,x0:x1];keep=(reg[...,0]>250)&(reg[...,1]<6)&(reg[...,2]>250);reg[keep,:3]=(A[keep]*255).astype(np.uint8);return im
WARM=Env((-.42,-.62,.72),(.92,.86,.80),(.44,.42,.60),(.46,.34,.30),'0c1238',steps=(.06,.30,.56,.82),rim='fff4d0',rim_a=.45)
def cut(g,e=WARM,k=90,**kw):im=shade(g,e,ka=.72,shadow_len=18,**kw);return finish(im,g.Z>-9e5,k)
def outline(im,c='160a18'):
    a=im[...,3]>0;k=np.zeros((3,3),np.uint8);k[1]=1;k[:,1]=1;e=cv2.dilate(np.pad(a,1).astype(np.uint8),k)[1:-1,1:-1].astype(bool)&~a;im=im.copy();im[e]=(*[int(v*255) for v in C(c)],255);return im
def body_png():
    g=body();im=cut(g,k=120);k=S/DOT;x0,x1,y0,y1=[int(round(v*k)) for v in (WX0-4,WX1+4,WY0-4,WY1+4)];z=cv2.resize(g.Z,(im.shape[1],im.shape[0]),interpolation=cv2.INTER_NEAREST);m=np.zeros(im.shape[:2],bool);m[y0:y1,x0:x1]=np.abs(z[y0:y1,x0:x1]-12)<.6;im[m,:3]=(255,0,255);return outline(reel_paper(im))
def lever(i,n=7):
    """옆 손잡이: 0=올림 … 6=끝까지 내림. 가운데로 올수록 앞으로 나와 커 보인다"""
    g=G(96,320);x,y=30.,170.;th=math.radians(72-142*i/(n-1));L=118.;b=(x+22+8*math.cos(th),y-L*math.sin(th));k=1+.22*math.cos(th)
    gold(g,g.poly([(8,y-30),(22,y-36),(22,y+36),(8,y+30)]),(-.3,0,.8),2,1);c=g.box(x-22,y-22,x+26,y+22);d=np.hypot((c.X-x-2)/20,(c.Y-y)/20);gold(g,c.sub(d<1),((c.X-x)/22,(c.Y-y)/22,.7),8+(1-d)*8,2);c=g.box(x-12,y-12,x+16,y+12);d=np.hypot((c.X-x-2)/10,(c.Y-y)/10);g.put(c.sub(d<1),mixc('8a4a18','4a200c',d),((c.X-x)/16,(c.Y-y)/16,.7),17,1,0,line=1.)
    t=tube(g,[(x+4,y,6.2),((x+4+b[0])/2,(y+b[1])/2,5.4*k),(b[0],b[1],5.*k)],5);r,l,Q,tx,ty,ra=t;g.put(r,mixc('fff0b0','a86a24',np.clip(.5+Q*.55,0,1)),round_n(Q,tx,ty),20+10*math.cos(th),1,0,line=1.);R=15.5*k;c=g.box(b[0]-R-2,b[1]-R-2,b[0]+R+2,b[1]+R+2);u,v=(c.X-b[0])/R,(c.Y-b[1])/R;q=u*u+v*v;A=mixc('ff5a50','8c0c24',np.clip(.12+q*.6+v*.3,0,1));A=np.where((np.hypot(u+.36,v+.42)<.27)[...,None],1.,A);g.put(c.sub(q<1),A,(u,v,np.sqrt(np.clip(1-q,0,1))+.15),40+20*math.cos(th),1,0,line=1.);return g
LAMP=('4a9cff','4ce07a','ffb03c','f4f0ff','ff4c50')
def lamps():
    F=[]
    for on in (0,1):
        for c in LAMP:g=G(48,36);x,y=24,20;e=g.box(x-19,y-11,x+19,y+12);d=np.hypot((e.X-x)/17.5,(e.Y-y-2)/9.5);gold(g,e.sub(d<1),((e.X-x)/20,(e.Y-y)/14,.6),0,1);e=g.box(x-14,y-13,x+14,y+7);u,v=(e.X-x)/12.5,(e.Y-y+3)/8.8;q=u*u+v*v;A=mixc(hue(c,1.2),hue(c,.42),np.clip(.15+q*.7+v*.2,0,1));A=np.where((np.hypot((u+.35)*1.,(v+.40)*1.2)<.24)[...,None],1.,A);g.put(e.sub(q<1),A if on else A*.36,(u,v,np.sqrt(np.clip(1-q,0,1))+.2),6,1,0,emis=(hue(c,1.)*.75) if on else None,line=1.);F.append(outline(cut(g,k=22)))
    return np.concatenate(F,1)
def bulb():
    F=[]
    for on in (0,1):g=G(18,18);jewel(g,9,9,5.6,'ffe27a',0,on);F.append(cut(g,k=14))
    return np.concatenate(F,1)
def halo(R,col,n,w,p=1.6,top=200):
    """도트로 번지는 빛 무리(등 뒤에 깐다)"""
    y,x=np.mgrid[0:w,0:w]-(w-1)/2.;d=np.hypot(x,y)/R;v=np.clip(1-d,0,1)**p*n;b=np.tile(B4,(w//4+1,w//4+1))[:w,:w]+.47;a=np.clip(np.floor(v+b)/n,0,1);o=np.zeros((w,w,4),np.uint8);o[...,:3]=[int(255*q) for q in C(col)];o[...,3]=(a*top).astype(np.uint8);return o
# ── 무대: 뒤에 선 큰 조개, 막, 바닥
DEEP=Env((-.20,-.62,.76),(.66,.70,.86),(.34,.44,.78),(.30,.26,.40),'10245c',steps=(.06,.30,.56,.82),rim='c8e0ff',rim_a=.35)
def shell_back():
    """기계 뒤에 펼쳐진 큰 조개. 가운데 아래가 (300, 470)u"""
    g=G(840,440);scallop(g,420,436,60,404,19,0,'6a6ad8','1c1e6c','9a9cf0',-1.50,1.50,81,8.)
    return cut(g,DEEP,40)
def drape(flip=False):
    """옆 막: 굽은 주름과 금술, 가운데를 끈으로 묶었다"""
    W_,H_=170,1500;g=G(W_,H_);r=g.box(0,0,W_,H_);t=r.Y;tie=820.;w=np.where(t<tie,150-78*np.exp(-((t-tie)/230)**2),72+62*(1-np.exp(-((t-tie)/200)**2)))+6*np.sin(t*.011);u=np.clip(r.X/w,0,1.2);sw=np.sin(t*.006+1)*.25;f=np.sin((u*4.6+sw)*math.pi*2);m=r.X<w+3*f*(u>.8);A=mixc('5c0c2c','c42c4c',np.clip(.48+.44*f+(fbm(r.X,r.Y,9,70,91,3)-.5)*.5,0,1));g.put(r.sub(m),A,(np.cos((u*4.6+sw)*math.pi*2)*.75,-.10,.65),f*7,1-.35*(f<-.55),0,line=1.)
    e=r.sub(m&(r.X>w-9+3*f));gold(g,e,(.5,0,.8),9,92);rope(g,[(-4,tie-14),(30,tie+4),(62,tie+2),(80,tie-8)],5.4,30,'f0b83c');c=g.box(56,tie-8,92,tie+60);d=np.hypot((c.X-74)/9,(c.Y-tie-6)/9);gold(g,c.sub(d<1),((c.X-74)/12,(c.Y-tie-6)/12,.7),34,93);k=(np.abs(c.X-74)<4+(c.Y-tie)*.13)&(c.Y>tie+12)&(c.Y<tie+56);gold(g,c.sub(k),(np.sin(c.X*1.6)*.6,0,.8),33,94)
    return cut(g,DEEP,44)
def valance():
    """위 막: 늘어진 주름 여섯과 금술"""
    W_,H_=720,150;g=G(W_,H_);r=g.box(0,0,W_,H_);k=r.X/120.;c=np.abs((k%1)-.5)*2;sag=92-46*c**2;f=np.sin((r.Y+26*c**2)*.20)*np.clip(1-c*.7,0,1);A=mixc('6c1030','d0344e',np.clip(.42+.40*f+(1-c)*.12+(fbm(r.X,r.Y,20,12,95,2)-.5)*.4,0,1));g.put(r.sub(r.Y<sag),A,((((k%1)-.5))*1.2,.25-.55*np.cos((r.Y+26*c**2)*.20),.7),f*5,1,0,line=1.);e=(r.Y>=sag-3)&(r.Y<sag+15);A2=np.sin(r.X*1.5);gold(g,r.sub(e),(A2*.6,.1,.8),12,96)
    for i in range(7):x=i*120.;c=g.box(x-14,30,x+14,96);d=np.hypot((c.X-x)/12,(c.Y-50)/13);gold(g,c.sub(d<1),((c.X-x)/15,(c.Y-50)/15,.7),24,97+i);gold(g,c.sub((np.abs(c.X-x)<5+(c.Y-60)*.10)&(c.Y>60)&(c.Y<92)),(np.sin(c.X*1.6)*.6,0,.8),22,98)
    gold(g,g.box(-2,-2,W_+2,12),(0,.2,.9),30,99);return cut(g,DEEP,44)
def coin(g,x,y,R,z,tilt=.42):
    c=g.box(x-R-1,y-R-3,x+R+1,y+R+4);d=np.hypot((c.X-x)/R,(c.Y-y-2.4)/(R*tilt));g.put(c.sub(d<1),'8a4a14',(0,.6,.6),z,1,0,line=1.);d=np.hypot((c.X-x)/R,(c.Y-y)/(R*tilt));g.put(c.sub(d<1),mixc('ffe07a','e09a2c',np.clip(d*.9+(c.X-x)/R*.3,0,1)),(0,-.8,.6),z+1,1,0,line=.8);g.put(c.sub((d<.66)&(d>.52)),'a8641c',(0,-.8,.6),z+1.2,1,0)
def stage():
    """무대 바닥. 기계 발이 놓이는 줄이 y=70u, 가운데 x=360u"""
    from mine import branch,sponge,brain,weed,pearl_,star,fan
    W_,H_=720,420;g=G(W_,H_);r=g.box(-1,24,W_+1,H_+1);v=(r.Y-24)/396.;k=(r.X-360)/(1+v*1.6);pl=np.floor(k/34.);gr=grain(r.Y*.6+pl*77,k,101,1.4);A=mixc('5a4488','2a1c54',np.clip(.12+v*.9+(h01(pl+40,2)-.5)*.35,0,1));A=A*(1-.22*sm(.60,.68,gr))[...,None];sm_=np.abs((k/34.)%1-.5)>.46;g.put(r,A,(0,-.85,.55),(r.Y-24)*.4-60,1-.6*sm_,0)
    R=np.random.default_rng(12)      # 둥근 단
    for i,(y,w,h) in enumerate(((58,268,22),(80,306,24))):
        c=g.box(360-w,y-34,360+w,y+h+36);e=((c.X-360)/w)**2+((c.Y-y)/30.)**2;top=e<1;side=(((c.X-360)/w)**2+((c.Y-y-h)/30.)**2<1)&(c.Y>y)|((np.abs(c.X-360)<w)&(c.Y>y)&(c.Y<y+h)&(((c.X-360)/w)**2<1));u=(c.X-360)/w;z=10-i*6;g.put(c.sub(side&~top),mixc('b8304c','5c0e2c',np.clip((c.Y-y)/(h+24),0,1)),(u*.7,.0,.8),z,1,0,line=1.);ed=side&~top&(c.Y>y+h-7+30*np.sqrt(np.clip(1-u*u,0,1)));gold(g,c.sub(ed),(u*.6,.1,.8),z+1,102);g.put(c.sub(top),mixc('e8546a','8c1c40',np.clip(np.sqrt(e)*.9+(fbm(c.X,c.Y,30,8,103+i,3)-.5)*.6,0,1)),(0,-.9,.5),z+2,1-.25*np.exp(-((e-.0)/.35)**2)*(i==0),0,line=1.);gold(g,c.sub(top&(e>.90)),(u*.5,-.5,.7),z+3,104)
    for sx in (-1,1):
        X=lambda a:360+sx*a
        branch(g,X(238),214,84,111+sx,60,'e0486c','ffc0a8',5.2,.92);brain(g,X(262),262,34,28,96,'e8a840','9a5824',114)
        for i in range(34):      # 진주와 금화 더미
            a=R.normal(0,1);x=X(176)+a*26;y=228+abs(R.normal(0,1))*11+abs(a)*4
            if i%3:pearl_(g,x,y,R.uniform(5.5,8.),60+y*.3,('ffffff','ffeade','ece0ff')[i%3])
            else:coin(g,x,y,R.uniform(9,11.5),60+y*.3)
        for x,h,sd in ((268,110,115),(252,74,116)):weed(g,X(x),206,h,sd+sx,40)
    star(g,262,268,2.2,200,'f0803c');star(g,470,284,1.8,200,'f06a8c')
    return cut(g,Env((-.30,-.72,.62),(.78,.76,.84),(.34,.38,.66),(.30,.24,.36),'10245c',steps=(.06,.30,.56,.82),rim='e0e8ff',rim_a=.35),110)
def capsule():
    """펫이 든 큰 진주: 멀쩡한 것, 금 간 것 셋, 그리고 조각 여섯"""
    F=[];n=136;x=y=68.;R=58.
    for i in range(4):
        g=G(n,n);r=g.box(0,0,n,n);u,v=(r.X-x)/R,(r.Y-y)/R;q=u*u+v*v;z=np.sqrt(np.clip(1-q,0,1));irid=fbm(r.X,r.Y,34,26,121,3);A=mixc('fff8f4','b9a4dc',np.clip(.30+u*.42+v*.60,0,1)**1.3);A=A*(1-.20*irid)[...,None]+C('8ae0f0')*(.16*irid*(u+v>.2))[...,None]+C('ffb0d8')*(.12*(1-irid)*(u<.2))[...,None];hl=np.hypot(u+.38,(v+.44)*1.15)<.20;A=np.where(hl[...,None],1.,A);hl2=np.hypot(u+.12,v+.62)<.06;A=np.where(hl2[...,None],1.,A);E=None
        if i:
            w1=fbm(r.X,r.Y,9,9,122,2)*9;cr=np.full(u.shape,9.)
            for a in range((0,3,6,9)[i]):
                an=a*2.4+.5;c0,s0=math.cos(an),math.sin(an);al=(r.X-x)*c0+(r.Y-y)*s0;ac=np.abs(-(r.X-x)*s0+(r.Y-y)*c0+np.sin(al*.35+a)*3.4+w1-4.5);L=(26,40,56)[i-1];cr=np.where((al>-2)&(al<L),np.minimum(cr,ac/(1.15-al/L*.75).clip(.3)),cr)
            k=np.clip(1.5-cr*(.62,.50,.36)[i-1],0,1)*(q<.97);A=A*(1-k[...,None])+C('fff0a0')*k[...,None];E=C('ffd850')*k[...,None]*(.5,.8,1.)[i-1];A=np.where(((cr>1.6)&(cr<3.4)&(q<.95))[...,None],A*.62,A)
        g.put(r.sub(q<1),np.clip(A,0,1.),(u,v,z+.1),z*R*.4,1,0,emis=E,line=1.);F.append(outline(cut(g,k=44)))
    png(np.concatenate(F,1),str(OUT/'capsule.png'));F=[]
    for i in range(6):
        g=G(44,44);R_=np.random.default_rng(130+i);a=np.sort(R_.uniform(0,6.28,5));p=[(22+math.cos(q)*R_.uniform(11,18),22+math.sin(q)*R_.uniform(11,18)) for q in a];r=g.poly(p);u,v=(r.X-22)/18,(r.Y-22)/18;g.put(r,mixc('ffffff','b8a4d8',np.clip(.4+u*.4+v*.5,0,1)),(u*.8,v*.8,.7),1,1,0,line=1.);F.append(outline(cut(g,k=12)))
    png(np.concatenate(F,1),str(OUT/'shard.png'))
def plate():
    """이름판"""
    g=G(424,100);r,d=rrect(g,14,14,410,86,30);A=mixc('24367c','0c1238',np.clip((r.Y-14)/72+(fbm(r.X,r.Y,30,20,141,2)-.5)*.5,0,1));st=fbm(r.X,r.Y,2.2,2.2,142,1)>.94;A=np.where(st[...,None],C('8ab0ff')*.7,A);g.put(r,A,(0,0,1),0,1,0,line=1.);bevel(g,6,6,418,94,36,13,4,143)
    for x in (12,412):jewel(g,x,50,9,'ff6a7a',20,1.)
    return outline(cut(g,k=56))
MET=[('f4f6fa','8a94a4','3a4252'),('d8ffd8','4cb870','14502c'),('d4f0ff','3c8cf0','10307c'),('f8dcff','a458e8','3c1070'),('fff6c0','f8a828','8a3c08'),('ffe4d4','f04c44','6c0c1c'),('ffffff','ff7ad0','5c1070')]
def grade():
    """등급 글자: 쇠붙이처럼 빛나는 큰 글자"""
    f=ImageFont.truetype(str(HERE.parents[2]/'game/font/neodgm.ttf') if (HERE.parents[2]/'game/font/neodgm.ttf').exists() else '/home/claude/p238/font/neodgm.ttf',16);K=4
    for i,n in enumerate(('D','C','B','A','S','SS','SSS')):
        m=Image.new('L',(8*len(n)+2,18),0);ImageDraw.Draw(m).text((1,1),n,font=f,fill=255);a=np.array(m)>127;ys,xs=np.nonzero(a);a=a[ys.min():ys.max()+1,xs.min():xs.max()+1];a=np.pad(a,1);a=np.kron(a,np.ones((K,K),bool));k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(3,3));sm3=cv2.GaussianBlur(a.astype(np.float32),(0,0),1.5)>.5;a=sm3;h,w=a.shape;o=np.zeros((h+12,w+12,4),np.uint8);A=np.zeros((h+12,w+12),bool);A[5:5+h,5:5+w]=a;fat=cv2.dilate(A.astype(np.uint8),np.ones((3,3),np.uint8),iterations=2)>0;fat2=cv2.dilate(fat.astype(np.uint8),np.ones((3,3),np.uint8))>0;c0,c1,c2=map(C,MET[i]);yy,xx=np.mgrid[0:h+12,0:w+12];t=(yy-6)/h
        o[fat2]=(*[int(255*v) for v in C('140818')],255);o[np.roll(fat2,2,0)&~fat2]=(*[int(255*v) for v in C('140818')],255);o[fat]=(*[int(255*v) for v in c2],255);up=A&~np.roll(A,1,0);lf=A&~np.roll(A,1,1);dn=A&~np.roll(A,-1,0);b=np.tile(B4,(h//4+4,w//4+4))[:h+12,:w+12];v=np.clip(1.15-t*1.25+b*.16,0,1);col=np.where((t<.46)[...,None],c0*(1-(1-v)[...,None]*.6)+c1*((1-v)[...,None]*.6),c1*(v[...,None]*1.+.35).clip(0,1)+c2*(1-(v[...,None]*1.+.35).clip(0,1)))
        if i==6:hu=(xx/ (w/3.)+t)%1;R3=np.stack([np.interp(hu,[0,.25,.5,.75,1],[C(q)[j] for q in ('ffe27a','ff8ac8','a88aff','6ae4ff','ffe27a')]) for j in range(3)],-1);col=col*.45+R3*.62
        o[A,:3]=(np.clip(col[A],0,1)*255).astype(np.uint8);o[up|(lf&(t<.7)),:3]=(np.clip(c0*1.05,0,1)*255).astype(np.uint8);o[dn,:3]=(c2*.6*255+c1*.4*255).astype(np.uint8);png(o,str(OUT/('grade_%d.png'%i)))
def sym_blur(R=7):
    """도는 동안 쓰는, 세로로 번진 릴 그림 일곱"""
    F=[]
    for n in ('D','C','B','A','S','SS','SSS'):
        a=np.array(Image.open(HERE.parents[2]/('game/art/pet_hut/slot/sym_%s.png'%n)).convert('RGBA')).astype(np.float32)/255;p=np.pad(a,((R,R),(0,0),(0,0)),'edge');al=p[...,3:];s_=sum((p*np.concatenate([al]*3+[np.ones_like(al)],-1))[i:i+a.shape[0]] for i in range(2*R+1));w_=np.maximum(s_[...,3:],1e-3);F.append(np.concatenate([s_[...,:3]/w_,s_[...,3:]/(2*R+1)],-1))
    return np.concatenate(F,1)
if __name__=='__main__':
    w=sys.argv[1:]
    if not w or 'body' in w:png(body_png(),str(OUT/'body.png'));print('BULB',[(round(x/2,2),round(y/2,2)) for x,y in BULB])
    if not w or 'lever' in w:
        gs=[lever(i) for i in range(7)];ims=[cut(g,k=40) for g in gs];png(np.concatenate([outline(i) for i in ims],1),str(OUT/'lever.png'))
    if not w or 'lamp' in w:png(lamps(),str(OUT/'lamp.png'));png(bulb(),str(OUT/'bulb.png'));png(halo(13,'fff0a0',5,29),str(OUT/'halo.png'));png(halo(92,'ffffff',7,184,.9,255),str(OUT/'glow.png'))
    if not w or 'stage' in w:png(shell_back(),str(OUT/'shell.png'));png(drape(),str(OUT/'drape.png'));png(valance(),str(OUT/'valance.png'));png(stage(),str(OUT/'stage.png'))
    if not w or 'capsule' in w:capsule()
    if not w or 'plate' in w:png(plate(),str(OUT/'plate.png'))
    if not w or 'grade' in w:grade()
    if not w or 'blur' in w:png(sym_blur(),str(OUT/'sym_blur.png'))
