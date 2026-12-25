# 폭풍 타이틀의 새 그림. 1u = 화면 도트 한 칸(타이틀은 가로 270칸). python3 paint.py → game/art/title_sea
# reef 바다 밑 바위와 반쯤 묻힌 노란 문, weed_l·weed_r 물풀(게임이 흔든다), moon 컷신과 같은 달
import sys,pathlib
HERE=pathlib.Path(__file__).resolve().parent;REPO=HERE.parents[2]
sys.path.insert(0,str(REPO/'docs/design/intro-cutscene-v2/paint'))
from base import *
from nature import rock
from lake import moon_big,MR
DST=REPO/'game/art/title_sea';DST.mkdir(parents=True,exist_ok=True)
def save(im,f):Image.fromarray(im).save(DST/f,compress_level=9);print(f,im.shape[1],im.shape[0])
W,H=270,220
SEA=Env((-.30,-.93,.22),(.26,.52,.66),(.05,.13,.20),(.02,.05,.08),'04101c',steps=(.10,.34,.60,.86),tones=(0.,.30,.62,.92,1.15),rim='7ae0f0',rim_a=.40)
def rot(p,o,a):c,s=math.cos(a),math.sin(a);return [(o[0]+(x-o[0])*c-(y-o[1])*s,o[1]+(x-o[0])*s+(y-o[1])*c) for x,y in p]
def door(g,x,y,a):
    """컷신 복도의 노란 문. 바닥에 비스듬히 박혀 살짝 열려 있다"""
    f=lambda p:rot(p,(x,y),a);w,h=21,39
    g.put(g.poly(f([(x-3,y-h-3),(x+w+3,y-h-3),(x+w+3,y+6),(x-3,y+6)])),'6a5426',(0,-.1,1),20,1,line=1.)      # 문틀
    g.put(g.poly(f([(x,y-h),(x+w,y-h),(x+w,y+6),(x,y+6)])),'100c06',(0,0,1),20.5,1)
    r=g.poly(f([(x+w-6,y-h),(x+w,y-h),(x+w,y+6),(x+w-6,y+6)]));g.put(r,'ffe9a0',(0,0,1),21,1,emis=C('ffd870')*.55)      # 틈으로 새는 빛
    lf=f([(x,y-h),(x+w-6,y-h+2.4),(x+w-6,y+6),(x,y+6)]);r=g.poly(lf);n=fbm(r.X,r.Y,2.2,14,4,3);g.put(r,mixc('b89838','d8bc58',n),(-.35,-.15,1),22,1,line=.9)
    for y0,y1 in ((.90,.56),(.46,.08)):
        r=g.poly(f([(x+3,y-h*y0),(x+w-9.5,y-h*y0+1.4),(x+w-9.5,y-h*y1),(x+3,y-h*y1)]));g.put(r,'94782a',(-.35,.35,1),22.3,1,line=.6)
    k=f([(x+w-9.2,y-h*.50)])[0];r=g.box(k[0]-1.6,k[1]-1.6,k[0]+1.6,k[1]+1.6);g.put(r.sub(np.hypot(r.X-k[0],r.Y-k[1])<1.3),'f6e6a8',(0,-.4,1),23,1)
    return f([(x+w-3,y-h*.45)])[0]
def reef():
    g=G(W,H);c=dict(alb='3f7484',dark='17384a',warm='5c94a0');R=np.random.default_rng(7)
    r=g.box(0,120,W,H);floor=196-30*np.abs((r.X-135)/135)**2.2+3*(fbm(r.X,r.Y,30,8,5,3)-.5);n=fbm(r.X,r.Y*2.4,9,5,8,3);g.put(r.sub(r.Y>floor),mixc('16384c','2c5c70',n),(0,-.8,.6),4,1)
    L=door(g,10,92,.13)
    for x,y,rx,ry,z,s in ((4,146,30,56,24,3),(34,158,20,34,28,5),(52,190,24,24,34,9),(8,206,40,30,40,11),(284,132,34,92,8,4),(256,176,26,42,26,6),(228,202,24,20,34,8),(262,214,40,30,40,12),(98,217,22,9,30,15),(178,217,24,10,30,16)):rock(g,x,y,rx,ry,s,z=z,cell=(.55,.8),line=.8,**c)
    for x,y,s in ((40,126,.7),(66,172,1.),(214,186,.9),(240,140,1.1),(247,146,.7)):      # 산호 가지
        for k in range(5):b=-1.57+(k-2)*.42+R.uniform(-.1,.1);l=R.uniform(7,12)*s;log(g,x,y,x+math.cos(b)*l,y+math.sin(b)*l,1.3*s,46+k*.1,k+int(x),'a8566a' if x>100 else '4f98a0',line=.6,cap=False)
    g.lit+=[(L[0]+3,L[1],60,C('ffcf60')*.95,40),(L[0]+1,L[1]+10,60,C('ffcf60')*.45,24)]
    im=shade(g,SEA,jitter=.05,shadow_len=7,ka=.85);im=im*(1-.42*sm(90,215,g.Y))[...,None]
    save(out(im,g.Z>-9e5,72,Z=g.Z,step=5,a=.55,dk=.40),'reef.png');print('문틈',L)
def kelp(g,x,y,h,seed,z,w=5.,c=('12504c','3f9c6c')):
    """바닥에서 자란 넓은 물풀 한 잎. 물결치듯 접히고 가운데 줄기가 있다"""
    q=np.random.default_rng(seed);k,ph,ln=q.uniform(1.1,1.7),q.uniform(0,6.28),q.uniform(-.10,.10);A=q.uniform(4,7);r=g.box(x-30,y-h,x+30,y);t=np.clip((y-r.Y)/h,0,1);f=2*np.pi*k*t+ph
    xc=x+A*np.sin(f)*t**.7+ln*h*t;wd=w*(.55+.45*np.sin(np.pi*np.clip(t*1.15,0,1)))*np.clip((1-t)*7,0,1)**.7+.6*np.sin(t*h/3.3+ph);d=(r.X-xc)/np.maximum(wd,.3);m=(np.abs(d)<1)&(t<.995);v=.5+.5*np.cos(f)*np.sign(d)
    col=mixc(c[0],c[1],np.clip(.12+.62*t+.30*v-.22*(np.abs(d)<.16)+.18*(fbm(r.X,r.Y,3.,9,seed,2)-.5),0,1));g.put(r.sub(m),col,(d*.55+np.cos(f)*.35,-.35,.8),z,1,line=.8)
def weed(name,box,items):
    x0,x1=box;g=GO(x1-x0,250,x0,0);[kelp(g,x,248,h,s,10+i,w=w,c=c) for i,(x,h,s,w,c) in enumerate(items)];im=shade(g,SEA,jitter=.05,shadow_len=5,ka=.8);im=im*(1-.35*sm(90,250,g.Y))[...,None];save(out(im,g.Z>-9e5,40,Z=g.Z,step=4,a=.5,dk=.42),name)
def moon(r=72):
    """컷신과 같은 달. 둘레의 달무리는 도트를 성기게 찍어 번지게 한다"""
    n=2*r+132;Y,X=np.mgrid[0:n,0:n].astype(np.float32);x,y=(X-n/2+.5)/r,(Y-n/2+.5)/r;m=x*x+y*y<1;b=np.tile(B4,(n//4+1,n//4+1))[:n,:n];v=np.clip((moon_big(x,y)-.46)*1.5+.2,0,1);i=np.clip(np.floor(v*(len(MR)-1)+.5+b*.62),2,len(MR)-1).astype(int)
    d=np.hypot(X-n/2+.5,Y-n/2+.5)-r;g=.62*np.exp(-np.clip(d,0,999)/10.)+.27*np.exp(-np.clip(d,0,999)/24.)-.024;h=np.clip(np.floor(np.clip(g,0,1)*18+b+.5),0,18)/18;c=np.where(m[...,None],MR[i],C('5f8ae6'));save(np.dstack([(np.clip(c,0,1)*255+.5).astype(np.uint8),(np.where(m,1,np.where(d<64,h*.62,0))*255).astype(np.uint8)]),'moon.png')
FISH=[("""
t...bbbbbb..
ttbbccccccbe
t..wwwwwwww.""",4,('3c6f8c','7fb4c8','e8f6f4','16283c','6aa2b8')),("""
......bbb......
tt..bbbbbbbb...
.ttbbccccccccb.
..tbccccccccceb
.ttbcccccccwwww
tt..wwwwwwwww..
......www......""",4,('31586e','5fa0a0','f0e2a8','142434','4f8c92')),("""
t....bbbbbbbbb...
tt.bbbccccccccbb.
.ttbccccccccccceb
tt.bccccwwwwwwww.
t....wwwwwwww....""",4,('4a4a78','8a80b4','d8d0ec','1c1a34','6e6698'))]
def minnow():
    """작은 물고기 세 가지 x 꼬리 흔드는 네 장면. 오른쪽을 본다(한 칸 18x10). t 꼬리 b 등 c 옆구리 w 배 e 눈"""
    a=np.zeros((30,72,4),np.uint8)
    for k,(art,cut,col) in enumerate(FISH):
        rows=art.strip('\n').split('\n');w,h=len(rows[0]),len(rows);C_=dict(zip('bcwet',col))
        for f,sh in enumerate((0,-1,0,1)):
            for y,r in enumerate(rows):
                for x,q in enumerate(r):
                    if q!='.':c=C_[q];yy=k*10+(10-h)//2+y+(sh if x<cut-1 else 0);a[yy,f*18+(18-w)//2+x]=[int(c[i:i+2],16) for i in (0,2,4)]+[255]
    save(a,'minnow.png')
if __name__=='__main__':
    A=('0f4a4e','3a9470');B_=('123f5c','3f88a4');P=('3a2a5c','8a62a4')
    reef();weed('weed_l.png',(0,72),[(2,244,16,5.4,B_),(16,232,3,6.,A),(30,204,5,5.4,B_),(41,166,8,4.8,A),(52,120,21,4.2,P),(62,84,12,3.8,A)]);weed('weed_r.png',(202,270),[(266,246,2,5.6,B_),(256,236,4,6.2,A),(243,196,7,5.4,B_),(232,150,9,4.8,A),(222,106,22,4.2,P),(212,70,13,3.6,A)]);moon();minnow()
    im=Image.new('RGBA',(270,300),(3,18,38,255))
    for f,x,y in (('weed_l.png',0,48),('weed_r.png',202,48),('reef.png',0,80)):im.alpha_composite(Image.open(DST/f),(x,y))
    im.resize((810,900),Image.NEAREST).save('/tmp/reef.png');q=Image.new('RGBA',(72,30),(8,40,64,255));q.alpha_composite(Image.open(DST/'minnow.png'));q.resize((1080,450),Image.NEAREST).save('/tmp/minnow.png')
