# 여러 낚시터가 함께 쓰는 달과 구름, 파일로 내보내기
from scene import *
from PIL import Image
def moon_art(d=200,seed=3):
    """큰 달: 바다 무늬와 구덩이"""
    g=G(d+8,d+8);c=(d+8)/2;R=d/2;r=g.box(0,0,d+8,d+8);x,y=(r.X-c)/R,(r.Y-c)/R;q=np.hypot(x,y);wx,wy=x+(fbm(r.X,r.Y,16,16,seed,3)-.5)*.10,y+(fbm(r.X,r.Y,16,16,seed+1,3)-.5)*.10;z=np.sqrt(np.clip(1-q*q,0,1));k=1/(.55+.45*z);h=np.zeros(x.shape,np.float32);A=mixc('eef2fa','cfd8ea',fbm(r.X,r.Y,20,20,seed+2,3))
    sea=np.zeros(x.shape,np.float32)
    for a,b,s in ((-.34,-.38,.34),(.10,-.48,.24),(.34,-.20,.26),(-.52,.06,.30),(-.18,.10,.22),(.46,.16,.17),(-.36,.44,.20),(.06,.30,.12)):sea=np.maximum(sea,sm(1.,.72,np.hypot(wx-a,(wy-b)*1.1)/s+(fbm(r.X,r.Y,9,9,seed+5,3)-.5)*.9))
    A=A*(1-sea[...,None]*.62)+C('8b9cc4')*sea[...,None]*.62;A=A*(1-.10*(fbm(r.X,r.Y,5,4,seed+6,3)>.60))[...,None];ra=np.random.default_rng(seed);H=np.zeros(x.shape,np.float32)
    for i in range(70):
        s=ra.choice([.024,.036,.055,.085,.12],p=[.38,.30,.18,.10,.04])*ra.uniform(.8,1.2);an=ra.uniform(0,6.28);rr=math.sqrt(ra.random())*.93;a,b=math.cos(an)*rr,math.sin(an)*rr;zz=math.sqrt(1-rr*rr)*.8+.2;ca,sa=math.cos(an),math.sin(an);u=((x-a)*ca+(y-b)*sa)/zz;v=-(x-a)*sa+(y-b)*ca;e=np.hypot(u,v)/s;H+=s*(np.exp(-((e-1)/.20)**2)*.55-np.clip(1-e*e,0,1)*.70)
        if s>.07:
            for w in range(9):t=an+w*.698+ra.uniform(-.2,.2);L=s*ra.uniform(3,6);px,py=x-a,y-b;u2=px*math.cos(t)+py*math.sin(t);v2=np.abs(-px*math.sin(t)+py*math.cos(t));m=(u2>s)&(u2<L)&(v2<.012*(1-u2/L)+.004);A=np.where(m[...,None],A*.6+C('ffffff')*.4,A)
    gy,gx=np.gradient(H);f=S*R/ (1.);N=(x*.8-gx*f*1.0,y*.8-gy*f*1.0,z+.45);g.put(r.sub(q<1),A,N,z*20,1);return g
def cloud_art(w,h,seed,n):
    g=G(w+24,int(h*1.7)+14);cumulus(g,(w+24)/2,h*1.32+8,w,h,seed,0,n);return g
CL=Env((.45,-.78,.44),(.66,.66,.66),(.50,.50,.50),(.16,.16,.16),'000000',steps=(-.02,.10,.26,.48))
CLB=Env((.30,-.80,.50),(.74,.74,.74),(.34,.34,.34),(.10,.10,.10),'000000',steps=(.02,.18,.38,.62))
def tone(g,e=CL,levels=7,gain=1.):
    """밝기 단계만 남긴 그림(게임에서 시간대 색을 입힌다)"""
    v=down(shade(g,e,jitter=.16).astype(np.float32)).mean(-1)*gain;a=down((g.Z>-9e5).astype(np.float32));v=v/np.maximum(a,.5);h,w=v.shape;b=np.tile(B4,(h//4+1,w//4+1))[:h,:w];q=np.clip(np.round(np.clip(v,0,1)*levels+b*.35)/levels,0,1);k=(q*255+.5).astype(np.uint8);return np.dstack([k,k,k,((a>.5)*255).astype(np.uint8)])
def crop(im):a=im[...,3]>0;y=np.nonzero(a.any(1))[0];x=np.nonzero(a.any(0))[0];return im[y[0]:y[-1]+1,x[0]:x[-1]+1]
def solid(im,n=60):
    k,l,st,_=cv2.connectedComponentsWithStats((im[...,3]>0).astype(np.uint8),connectivity=8);im=im.copy();im[np.isin(l,[i for i in range(1,k) if st[i,4]<n])]=0;return im
def png(im,f):Image.fromarray(im if im.dtype==np.uint8 else (np.clip(im,0,1)*255+.5).astype(np.uint8)).save(f,compress_level=9)
def sway(mod,no,out,name,box,draw,under=True):
    """흔들리는 풀·덩굴 한 겹. 배경과 같은 붓과 빛으로 시간대마다 한 장씩 그리고, 게임(spot_time.gdshader)이 도트 단위로 흔든다. box=잘라 낼 자리(u, 3의 배수. 게임 코드의 도트 자리 = u*2/3)"""
    q=(slice(box[1]*S//DOT,box[3]*S//DOT),slice(box[0]*S//DOT,box[2]*S//DOT))
    for i,t in enumerate(mod.TIMES):
        s=Scene(mod.HZ,mod.WL);g=s.u if under else s.g;draw(g);tidy(g)
        if under:im=shade(g,t['uenv'],fogmap=s.under_bg(t['deep']),ka=.75,shadow_len=7)
        else:im=shade(g,t['env'],fogmap=gaze(g.Y,mod.HZ-150,mod.HZ,t['env'].fog,t['fog2']),lights=t.get('lights',()))
        c,m=shrink(im,g.Z>-9e5);c,m=c[q],m[q];png(np.dstack([(quant(np.where(m[...,None],c,c[m].mean(0)),48)*255+.5).astype(np.uint8),m.astype(np.uint8)*255]),'%s/%d_%s_%d.png'%(out,no,name,i))
def spot_files(mod,no,out,times=(0,1,2,3),k=190):
    lands=[]
    for i,(sk,la) in zip(times,mod.pages(times,k) if hasattr(mod,'pages') else export(mod,times,k)):
        h,w=la.shape[:2];lands.append(la);png(la,'%s/%d_land_%d.png'%(out,no,i))
        if hasattr(mod,'pages'):continue   # 방 안이라 하늘이 없다
        s=np.zeros((h,w,3),np.float32);s[:sk.shape[0]]=sk;s[sk.shape[0]:]=sk[-1:];png(np.dstack([(np.clip(s,0,1)*255+.5).astype(np.uint8),np.full((h,w),255,np.uint8)]),'%s/%d_sky_%d.png'%(out,no,i))
    png(mod.WATER,'%s/%d_water.png'%(out,no))
    if hasattr(mod,'sprites'):mod.sprites(out,lands)
def shared(out):
    m=moon_art();e=Env((.42,-.55,.72),(.46,.46,.46),(.66,.69,.80),(.46,.50,.64),'000000');v=down(np.dstack([shade(m,e,jitter=.12),(m.Z>-9e5).astype(np.float32)]).astype(np.float32));a=v[...,3]>.5;c=np.clip(v[...,:3]/np.maximum(v[...,3:],.5),0,1);png(crop(np.dstack([(quant(np.where(a[...,None],c,.8),22)*255).astype(np.uint8),(a*255).astype(np.uint8)])),out+'/moon.png')
    for i,(w,h,s,n) in enumerate(((150,34,11,30),(206,52,12,44),(176,38,13,36),(116,26,14,24))):png(crop(solid(tone(cloud_art(w,h,s,n)))),'%s/cloud_%d.png'%(out,i))
if __name__=='__main__':
    import sys,importlib
    out=sys.argv[1];shared(out)
    for a in sys.argv[2:]:no,name=a.split(':');spot_files(importlib.import_module(name),int(no),out)
