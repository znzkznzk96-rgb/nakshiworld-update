# 이스터에그 생물 도트. 외곽 점으로 모양을 잡고 자세마다 새로 도트로 찍는다(회전해도 뭉개지지 않는다).
import sys
from spot import *
from PIL import ImageDraw
SS=6
def curve(p,n=10):
    """닫힌 부드러운 곡선"""
    p=np.array(p,float);k=len(p);o=[]
    for i in range(k):
        a,b,c,d=p[i-1],p[i],p[(i+1)%k],p[(i+2)%k]
        for t in np.linspace(0,1,n,endpoint=False):o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return np.array(o)
def tube(P,R):
    """중심선과 굵기로 만든 몸"""
    P=np.array(P,float);T=np.gradient(P,axis=0);T/=np.maximum(1e-6,np.hypot(T[:,0],T[:,1]))[:,None];N=np.c_[-T[:,1],T[:,0]];R=np.array(R)[:,None];return np.r_[P+N*R,(P-N*R)[::-1]]
def raster(parts,W,H,pal,ang=0.,scale=1.,org=None,bend=None,line='0b1026',light=(-.45,-1.),marks=(),thin=()):
    """parts=[(색 이름, 점들)] 뒤에서 앞으로. pal[색]=[그늘,바탕,밝음,빛]"""
    org=org or (W/2,H/2);ca,sa=np.cos(ang),np.sin(ang);names=list(pal)
    def tf(p):
        p=np.array(p,float)
        if bend is not None:p=bend(p)
        p=p*scale;return np.c_[p[:,0]*ca-p[:,1]*sa+org[0],p[:,0]*sa+p[:,1]*ca+org[1]]
    im=Image.new('L',(W*SS,H*SS),0);d=ImageDraw.Draw(im)
    for n,p in parts:d.polygon([tuple(q) for q in tf(p)*SS],fill=names.index(n)+1)
    a=np.asarray(im).reshape(H,SS,W,SS).transpose(0,2,1,3).reshape(H,W,-1);cnt=np.stack([(a==i).sum(2) for i in range(len(names)+1)],2);on=cnt[...,0]<SS*SS*.5;idx=np.where(on,cnt[...,1:].argmax(2)+1,0)
    def run(dx,dy,mx=26):   # 그 방향으로 몇 칸 가야 몸 밖인지
        n=np.full((H,W),mx);Y,X=np.mgrid[0:H,0:W]
        for k in range(mx,0,-1):
            y=np.round(Y+dy*k).astype(int);x=np.round(X+dx*k).astype(int);ok=(y>=0)&(y<H)&(x>=0)&(x<W);o=np.zeros((H,W),bool);o[ok]=on[y[ok],x[ok]];n[~o]=k
        return n
    L=np.hypot(*light);lx,ly=light[0]/L,light[1]/L;up=run(lx,ly);dn=run(-lx,-ly);thick=up+dn;u=up/np.maximum(thick,1);bay=bayer(H,W);rgb=np.zeros((H,W,3))
    lev=np.select([up<=1,u+bay*.14<.36,u+bay*.14<.80],[3,2,1],0);lev=np.where((thick<6)&(lev==0),1,lev)
    for i,n in enumerate(names):
        c=np.array([hx(k) for k in pal[n]]);m=idx==i+1;rgb[m]=c[lev[m]]
    for n,p in thin:   # 한 칸 굵기 선
        q=tf(p);
        for j in range(len(q)-1):
            for t in np.linspace(0,1,int(np.hypot(*(q[j+1]-q[j]))*2)+2):
                x,y=np.floor(q[j]+(q[j+1]-q[j])*t).astype(int)
                if 0<=x<W and 0<=y<H and on[y,x]:rgb[y,x]=hx(n)
    ed=on&~(np.roll(on,1,0)&np.roll(on,-1,0)&np.roll(on,1,1)&np.roll(on,-1,1))
    if line:rgb[ed]=hx(line)
    for n,p,r in marks:
        q=tf([p])[0];x,y=np.floor(q).astype(int)
        for dy in range(r):
            for dx in range(r):
                if 0<=x+dx<W and 0<=y+dy<H:rgb[y+dy,x+dx]=hx(n);on[y+dy,x+dx]=True
    return np.dstack([np.clip(rgb,0,255),on*255.]).astype('uint8')
def strip(fr,path):
    o=np.concatenate(fr,1);Image.fromarray(o,'RGBA').save(path);print(path.split('/')[-1],len(fr),fr[0].shape[1],'x',fr[0].shape[0])
# ── 혹등고래
WPAL={'fluke':['0f1f3e','1d3560','325786','5e8cba'],'fin':['8fa6bc','c4d6e2','e9f4f8','ffffff'],'body':['10223f','1f3b66','34608f','78a8cc'],'belly':['7f97b0','b7cbd9','e2eef4','ffffff']}
BODY=curve([(-46,0),(-32,-4),(-14,-10),(8,-14),(28,-13),(43,-9),(52,-1),(47,7),(31,14),(10,15),(-10,10),(-30,4)]);BELLY=curve([(53,0),(40,4),(22,6),(4,8),(-14,9),(-22,7),(-10,11),(10,16),(31,15),(47,8)],8)
def whale(ang,W,H,scale=.72,ph=0.,amp=0.,pal=WPAL,line='0a1428',flip=False,pect=0.):
    def bend(p):
        k=np.clip((20-p[:,0])/66,0,1.3);q=p.copy();q[:,1]+=amp*np.sin(ph-k*1.5)*k**1.5*13;return q
    fin=np.array([(26,8),(20,17),(11,27),(1,34),(-2,31),(4,22),(11,13),(16,7)],float);c,s=np.cos(pect),np.sin(pect);o=np.array((22,8.));fin=(fin-o)@np.array([[c,s],[-s,c]])+o
    fl=[(-42,-1),(-51,-7),(-63,-15),(-66,-13),(-60,-4),(-56,1),(-60,6),(-65,14),(-61,16),(-50,8),(-42,2)]
    parts=[('fluke',curve(fl,6)),('body',curve([(-10,-10),(-17,-17),(-21,-16),(-22,-6)],6)),('body',BODY),('belly',BELLY),('fin',curve(fin,6))]
    lines=[('5b7690',[(48-i*2.4,6.4+i*1.5),(30-i*4,8+i*1.55),(6-i*4,9.6+i*1.2)]) for i in range(4)]+[('0a1428',[(53,0),(42,4),(33,5)])]
    a=raster(parts,W,H,pal,ang,scale,bend=bend,line=line,thin=lines if scale>.5 else (),marks=[('f4f8ff',(31,1.6),1),('8fb4cc',(47,-5),1),('8fb4cc',(43,-7.5),1),('8fb4cc',(38,-9.5),1)] if scale>.5 else ())
    return a[:,::-1] if flip else a
# ── 저수지 괴물(목 긴 녀석)
MPAL={'back':['12333a','1d5250','2f7a68','62b48a'],'head':['143a40','215c56','358a70','78c896'],'belly':['5f8a6a','8fbc84','c0dea0','e8f4c4']}
def monster(k):
    sw=np.sin(k/8*2*np.pi);t=np.linspace(0,1,24);P=np.c_[14-6*np.sin(t*2.6)+sw*2.2*t**2+t*9,44-44*t+3*np.sin(t*3.1)];R=6.6-3.3*t**.8
    hd=P[-1];blink=k==6
    parts=[('back',curve([(28,60),(30,41),(38,35),(47,42),(50,60)],8)),('back',curve([(50,62),(53,47),(59,43),(66,49),(68,62)],8)),('back',tube(P,R)),('belly',tube(P+np.array([2.4,0])*np.linspace(1,.6,24)[:,None],R*.40)),('head',curve(np.array([(-5,-4),(1,-7),(8,-5),(15,-1),(16,3),(8,5),(-3,5)])+hd,8))]
    spikes=[('back',[(P[i][0]-R[i]+.6,P[i][1]-2),(P[i][0]-R[i]-2.8,P[i][1]-1),(P[i][0]-R[i]+.8,P[i][1]+2)]) for i in (4,8,12,16,20)]
    return raster(spikes+parts,76,58,MPAL,org=(4,8),line='081a22',marks=[('0a1a1e' if blink else 'ffe45c',(hd[0]+4,hd[1]-3),1 if blink else 2),('0c2024',(hd[0]+14,hd[1]-1),1)]+([] if blink else [('1a0c04',(hd[0]+5,hd[1]-2),1)]))
# ── 대왕 메기
CPAL={'fin':['1a1a24','2c2c3a','44465a','6c7088'],'body':['1c1f2a','2f3442','4a5164','7c869a'],'belly':['6d6f70','a3a498','cfccb4','eeeacc']}
def catfish(k,W=132,H=52):
    ph=k/8*2*np.pi
    def bend(p):
        u=np.clip((24-p[:,0])/80,0,1.2);q=p.copy();q[:,1]+=np.sin(ph-u*2.6)*u**1.4*9;return q
    parts=[('fin',curve([(-47,-3),(-58,-10),(-65,-7),(-67,1),(-65,8),(-58,10),(-47,4)],6)),('fin',curve([(16,-11),(9,-18),(4,-17),(4,-10)],6)),('fin',curve([(-2,9),(-16,14),(-34,12),(-46,7),(-44,2),(-10,4)],6)),('body',curve([(-50,0),(-30,-6),(-6,-10),(18,-13),(38,-11),(52,-5),(56,1),(48,8),(28,12),(4,10),(-24,5)],10)),('belly',curve([(54,3),(46,5),(26,7),(2,8),(-16,7),(4,11),(28,13),(47,9)],8)),('fin',curve([(26,8),(18,19),(10,18),(14,8)],6))]
    w=np.sin(ph)*3;a=raster(parts,W,H,CPAL,0,1.,bend=bend,line='0a0c14',thin=[('12141c',[(54,2),(46,3),(38,2)])],marks=[('ffe08a',(42,-6),2),('0a0a10',(43,-5),1)])
    for sx,sy,ex,ey in((52,1,63,12+w),(50,4,58,20+w),(52,0,64,4+w*.6)):   # 수염
        for t in np.linspace(0,1,26):x=int(W/2+sx+(ex-sx)*t);y=int(H/2+sy+(ey-sy)*t**1.7);a[min(H-1,y),min(W-1,x)]=(*hx('4a5164').astype(int),255)
    return a
# ── 균열의 촉수
TPAL={'skin':['2c0f4e','4e1c7c','7a34ae','b468e0'],'in':['7a2a72','b44a92','e080b4','ffc0d8']}
def tentacle(k,W=46,H=74,seed=0):
    ph=k/10*2*np.pi+seed;t=np.linspace(0,1,34);x=W*.42+7*np.sin(t*2.4+ph)*t+9*np.sin(t*4.2+ph*1.+1.)*t**1.6;y=H+4-(H-3)*t+6*np.maximum(0,t-.72)**1*np.cos(ph)*3;P=np.c_[x,y];R=6.2*(1-t)**.72+.9
    a=raster([('skin',tube(P,R)),('in',tube(P+np.c_[R*.52,np.zeros(34)],R*.36))],W,H,TPAL,org=(0,0),line='14062a')
    for i in range(3,30,3):
        px,py=int(P[i][0]+R[i]*.55),int(P[i][1])
        if 0<py<H-1 and 0<px<W-1 and a[py,px,3] and R[i]>2.4:a[py,px,:3]=hx('ffe6f0')
    return a
# ── 균열 속 거대한 눈
def eye(o,look=0.,W=74,H=34,rot=0.,glow='ff9ae8',iris=('fffbe0','5cf0e0','2a78d8','241a78'),pad=(0,0)):
    CW,CH=W+pad[0],H+pad[1];Y,X=np.mgrid[0:CH,0:CW].astype(float);X-=CW/2-.5;Y-=CH/2-.5;c,s=np.cos(rot),np.sin(rot);X,Y=X*c+Y*s,-X*s+Y*c
    u=X/(W/2-2);lid=np.sqrt(np.clip(1-np.abs(u)**1.7,0,1))*(H/2-3)*o;d=np.abs(Y);on=(d<=lid)&(np.abs(u)<1)&(lid>.6);bay=bayer(CH,CW)
    rgb=bands([(0,'fff3c8'),(.45,'ffd070'),(.8,'e8683c'),(1,'7a1c4a')],np.clip(np.hypot(u,Y/(H/2)),0,1),6,.5);ix=look*W*.16;r=np.hypot(X-ix,Y*1.02);R=H*.40
    ir=r<R;ang=np.arctan2(Y,X-ix);ray=(np.sin(ang*13)+np.sin(ang*21+1))*.12;cc=bands([(0,iris[0]),(.3,iris[1]),(.65,iris[2]),(1,iris[3])],np.clip(r/R+ray,0,1),6,.5);rgb[ir]=cc[ir]
    sl=np.abs(X-ix)<H*.077*np.sqrt(np.clip(1-(Y/(R*.92))**2,0,1));rgb[sl]=hx('08041c');hl=np.hypot(X-ix+H*.12,Y+H*.15)<max(.8,H*.053);rgb[hl]=255
    top=on&(Y<0)&(lid-d<H*.076);rgb[top]=rgb[top]*.45;gl=(d<=lid+max(1.,H*.06))&(np.abs(u)<1)&~on&(lid>.6);rgb[gl]=hx(glow);return np.dstack([rgb,(on|gl)*255.]).astype('uint8')
# ── 복도 끝의 키 큰 것
def figure(h):
    w=max(8,int(h*.42));a=np.zeros((h,w,4),np.uint8);c=w/2-.5;Y,X=np.mgrid[0:h,0:w];v=Y/h;hw=np.select([v<.02,v<.13,v<.16,v<.22,v<.52,v<.56],[0,h*.036*np.sqrt(np.clip(1-((v-.075)/.06)**2,0,1))+.4,h*.012+.4,h*.070*np.clip((v-.15)/.05,0,1)+.5,h*.062-(v-.22)*h*.05,h*.045],h*.0)
    m=np.abs(X-c)<=hw;leg=(v>=.55)&((np.abs(X-c-h*.026)<h*.014+.35)|(np.abs(X-c+h*.026)<h*.014+.35));arm=(v>.17)&(v<.66)&((np.abs(X-c-(h*.078+(v-.17)*h*.07))<h*.011+.35)|(np.abs(X-c+(h*.078+(v-.17)*h*.07))<h*.011+.35));m|=leg|arm;a[m]=(8,9,14,255);ey=int(h*.075);g=max(1,round(h*.018))
    for s in(-1,1):x=int(round(c+s*g));a[ey:ey+max(1,h//60),x:x+max(1,h//70)]=(255,250,220,255)
    return a
# ── 심해 사무실의 거대 장어
EPAL={'fin':['0c2c34','14505a','2a8a8a','7ae0cc'],'body':['0a1c26','12333e','1f5560','4a9a96'],'belly':['3a6a66','6fa89a','a8d8bc','e0fbe0']}
def eel(k,W=196,H=56):
    ph=k/10*2*np.pi;t=np.linspace(0,1,60);x=8+170*t;y=H/2+np.sin(t*7.4+ph)*(13*(1-t)**.6+2.5);P=np.c_[x,y];R=np.interp(t,[0,.12,.5,.85,.95,1],[.8,3.2,6.2,7.2,6.4,5.]);F=P-np.c_[np.zeros(60),R+2.6];hd=P[-1]
    parts=[('fin',tube(np.c_[x,y-R*.8],np.interp(t,[0,.05,.9,1],[1,3.4,3.4,0]))),('body',tube(P,R)),('belly',tube(P+np.c_[np.zeros(60),R*.55],R*.34)),('body',curve(np.array([(-6,-7),(4,-7),(13,-2),(15,1),(9,2),(-4,4)])+hd,8)),('body',curve(np.array([(-4,4),(8,4),(13,6),(8,9),(-4,8)])+hd,8))]
    a=raster(parts,W,H,EPAL,org=(0,0),line='040c12',marks=[('f0ffd8',(hd[0]+3,hd[1]-4),2),('06100c',(hd[0]+4,hd[1]-3),1)])
    for i in range(5):   # 이빨
        xx,yy=int(hd[0]+2+i*2.3),int(hd[1]+3)
        if 0<=xx<W and 0<=yy<H:a[yy,xx]=(240,250,230,255)
    for i in range(6,54,6):xx,yy=int(P[i][0]),int(P[i][1]);a[yy,xx]=(130,255,220,255)
    return a
# ── 우주 고래(몸속에 별이 비친다), UFO, 황금 잉어
SPAL={'fluke':['1a1650','2c2a84','4a5cc8','9ad8ff'],'fin':['3a3aa0','6272dc','9cc4ff','e4fbff'],'body':['16124a','262478','3c44b0','8ac4ff'],'belly':['4a58c0','7ea0f0','b8e4ff','f0ffff']}
def space_whale(k):
    a=whale(-.10,150,72,1.05,k/10*2*np.pi,1.,SPAL,'8fe8ff',pect=.25*np.sin(k/10*2*np.pi));r=np.random.default_rng(5);B=(a[...,3]>0)&(a[...,2]<190)&(a[...,2]>60)
    for _ in range(70):
        x,y=int(r.integers(8,142)),int(r.integers(10,62))
        if B[y,x]:a[y,x,:3]=hx(r.choice(['ffffff','bfe8ff','ffd0f8','8ab0ff']))
    return a
def ufo(k):
    P={'hull':['3a4260','6b7696','aab6cc','eef6ff'],'dome':['2a7aa0','4cc0d8','9af0f0','f0ffff']}
    a=raster([('dome',curve([(-6,-2),(-5,-7),(0,-9),(5,-7),(6,-2)],6)),('hull',curve([(-15,0),(-7,-3),(7,-3),(15,0),(7,3.4),(-7,3.4)],6))],34,18,P,org=(17,11.5),line='12162a')
    for i,x in enumerate((-10,-5,0,5,10)):a[12,17+x,:3]=hx(('ffe25c','ff6a8a','6affc0')[(i+k)%3])
    return a
def carp(k):
    P={'fin':['b8541c','ee8a2c','ffc458','fff0a8'],'body':['c4501a','f28a1e','ffc83c','fff6b0'],'belly':['e8b060','ffe08c','fff4c8','ffffff']};ph=k/6*2*np.pi
    def bend(p):u=np.clip((8-p[:,0])/26,0,1.2);q=p.copy();q[:,1]+=np.sin(ph-u*2)*u**1.3*5;return q
    return raster([('fin',curve([(-13,0),(-22,-8),(-19,0),(-22,8)],6)),('fin',curve([(4,-5),(-2,-10),(-7,-4)],6)),('body',curve([(-15,0),(-4,-6),(8,-6),(15,-1),(14,3),(6,6),(-5,5)],8)),('belly',curve([(15,2),(6,3),(-5,4),(-3,6),(6,7),(13,4)],6)),('fin',curve([(5,4),(0,11),(-3,9),(0,4)],6))],52,52,P,-np.pi/2+.10*np.sin(ph),1.,bend=bend,line='5a1c10',marks=[('1a0a08',(10,-2),1)])
if __name__=='__main__':
    o=sys.argv[1]
    strip([whale(np.deg2rad(d),84,84,.68,p,.8,pect=q) for d,p,q in((-74,0,.5),(-66,.6,.3),(-56,1.2,.1),(-42,1.6,-.2),(-24,1.9,-.5),(-4,2.2,-.7),(18,2.6,-.9),(38,3,-1.),(56,3.4,-1.1),(68,3.8,-1.1))],o+'/fx_whale.png')
    strip([whale(0,176,92,1.28,k/10*2*np.pi,1.,pect=.22*np.sin(k/10*2*np.pi+1)) for k in range(10)],o+'/fx_whale_swim.png')
    strip([monster(k) for k in range(8)],o+'/fx_monster.png');strip([catfish(k) for k in range(8)],o+'/fx_catfish.png')
    strip([tentacle(k) for k in range(10)],o+'/fx_tentacle.png');L=((.12,0),(.35,0),(.65,0),(1,0),(1,-1),(1,1));strip([eye(v,l,rot=np.deg2rad(-29),pad=(0,34)) for v,l in L],o+'/fx_eye.png');strip([eye(v,l,34,17,glow='ff7a30',iris=('fffbe0','ffe27a','ff8a2a','8a1c10')) for v,l in L],o+'/fx_eye_fire.png')
    for i,h in enumerate((30,46,78)):strip([figure(h)],f'{o}/fx_figure_{i}.png')
    strip([eel(k) for k in range(10)],o+'/fx_eel.png');strip([space_whale(k) for k in range(10)],o+'/fx_space_whale.png');strip([ufo(k) for k in range(3)],o+'/fx_ufo.png');strip([carp(k) for k in range(6)],o+'/fx_carp.png')
