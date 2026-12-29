#!/usr/bin/env python3
"""5번 낚시터 두 구역의 물고기 40종. 있던 심해 사무실 물고기 20종의 그림(움직임까지)에서 만든다.
 야광(정전 구역): 몸은 어둠에 잠기고 무늬와 지느러미 살만 빛난다. 색은 H2에 종마다 두 가지로 적어 두었다.
 거대(해구): 세 배로 키우며 살갗·흉터·타는 눈을 새로 그린다. 겨룰 때 쓰는 큰 그림(b)과 도감·수족관에 쓰는 작은 그림(s)을 같이 만든다.
사용: python3 automation/deep_art/fish.py <art/office가 든 game 폴더> [번호…]   → game/art/deep/{g,b,s}01~20.png, fish.json"""
import colorsys,json,os,sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scars import scars
HERE=os.path.dirname(os.path.abspath(__file__));SRC=os.path.join(sys.argv[1] if len(sys.argv)>1 else os.path.join(HERE,'..','..','game'),'art','office');OUT=os.path.join(HERE,'..','..','game','art','deep');os.makedirs(OUT,exist_ok=True)
C=json.load(open(os.path.join(SRC,'catalog.json')))['species'];BIG=8      # 거대 그림의 장면 수
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16+1/32
tile=lambda h,w:np.tile(B4,(h//4+1,w//4+1))[:h,:w]
def frames(k):
    i=np.array(Image.open(os.path.join(SRC,'%02d.png'%(k+1))).convert('RGBA'));e=C[k];w,h=e['canvas'];return [i[(f//4)*h:(f//4)*h+h,(f%4)*w:(f%4)*w+w] for f in range(e['frames'])]
# ── 야광
H2=[(.60,.13),(.09,.55),(.80,.14),(.50,.95),(.97,.40),(.045,.60),(.42,.30),(.12,.50),(.52,.08),(.93,.75),(.17,.48),(.58,.07),(.90,.42),(.145,.02),(.70,.46),(.56,.13),(.92,.50),(.99,.12),(.63,.40),(.115,.47)]
def ramp(h):return [tuple(int(255*c) for c in colorsys.hsv_to_rgb((h+dh)%1,s,v)) for dh,s,v in((.03,.95,.34),(.015,.95,.62),(0,.88,.92),(-.01,.55,1.),(-.02,.15,1.))]
DARK=np.array([(4,7,16),(7,13,27),(11,21,40),(17,32,56),(25,46,74)])
def glow(a,h1,h2):
    al=a[...,3]>127;rgb=a[...,:3].astype(float);L=rgb@np.array([.3,.59,.11]);w=al.astype(float);bl=nd.gaussian_filter(L*w,3.2)/np.maximum(nd.gaussian_filter(w,3.2),.01);d=L-bl
    hsv=np.array([[colorsys.rgb_to_hsv(*(q/255)) for q in r] for r in rgb]);H,S,V=hsv[...,0],hsv[...,1],hsv[...,2]
    out=np.zeros(a.shape,np.uint8);k=np.clip((bl/255*2.6+d/255*1.4).round(),0,4).astype(int);out[...,:3]=DARK[k]
    hd=lambda x:np.minimum(np.abs(H-x),1-np.abs(H-x))
    near2=(hd(h2)<hd(h1))&(S>.35);R1,R2=np.array(ramp(h1)),np.array(ramp(h2));e=np.full(L.shape,-1);e[d>9]=0;e[d>20]=1;e[d>36]=2;e[d>62]=3
    inner=nd.binary_erosion(al,iterations=1);edge=al&~inner;e[edge]=2;e[edge&(np.roll(~al,1,0))]=3      # 등을 따라 한 줄 더 밝게
    m=(e>=0)&al
    for R,q in((R1,~near2),(R2,near2)):
        s=m&q;out[s,:3]=R[e[s]]
    out[...,3]=al*255;em=np.where(al,np.maximum(e,0),0);return out,em
def bloom(o,em,r=10):
    h,w=em.shape;p=np.zeros((h+2*r,w+2*r,3));k=(em>=2)[...,None];p[r:-r,r:-r]=o[...,:3]*k*(em[...,None]-1);b=sum(nd.gaussian_filter(p,(s,s,0))*g for s,g in((1.6,.55),(4,.9),(8,1.1)));return b
def glowing(k):
    R=[]
    for a in frames(k):
        a=np.pad(a,((14,14),(14,14),(0,0)));h,w=a.shape[:2];o,em=glow(a,*H2[k]);b=bloom(o,em,2)[2:-2,2:-2];al=o[...,3]>0;t=np.floor(np.clip(b.max(-1)/255*1.5,0,.92)*8+(tile(h,w)-1/32)*.9)/8
        r=np.zeros(a.shape,np.uint8);r[...,:3]=b/np.maximum(b.max(-1,keepdims=True),1)*255//51*51;r[...,3]=t*255;v=np.clip(o[...,:3]+b*.30,0,255);r[al,:3]=v[al];r[al,3]=255;r[r[...,3]==0]=0;R.append(r)
    return R
# ── 거대
def s3(a):
    k=a.astype(np.uint32);v=(k[...,0]<<24)|(k[...,1]<<16)|(k[...,2]<<8)|k[...,3];p=np.pad(v,1,mode='edge');A,B,C_,D,E,F,G_,H,I=[p[1+j:p.shape[0]-1+j or None,1+i:p.shape[1]-1+i or None] for j in(-1,0,1) for i in(-1,0,1)];o=np.repeat(np.repeat(v,3,0),3,1);x=(B!=H)&(D!=F)
    o[0::3,0::3]=np.where(x&(D==B),D,E);o[0::3,1::3]=np.where(x&(((D==B)&(E!=C_))|((B==F)&(E!=A))),B,E);o[0::3,2::3]=np.where(x&(B==F),F,E);o[1::3,0::3]=np.where(x&(((D==B)&(E!=G_))|((D==H)&(E!=A))),D,E);o[1::3,2::3]=np.where(x&(((B==F)&(E!=I))|((H==F)&(E!=C_))),F,E);o[2::3,0::3]=np.where(x&(D==H),D,E);o[2::3,1::3]=np.where(x&(((D==H)&(E!=I))|((H==F)&(E!=G_))),H,E);o[2::3,2::3]=np.where(x&(H==F),F,E)
    return np.dstack([(o>>24)&255,(o>>16)&255,(o>>8)&255,o&255]).astype(np.uint8)
def noise(h,w,s,seed):
    r=np.random.default_rng(seed).random((int(h/s)+3,int(w/s)+3));return nd.zoom(r,(h/(r.shape[0]-1),w/(r.shape[1]-1)),order=3)[:h,:w]
EYE=[(38.0, 49.0, 4), (21.0, 43.0, 3.6), (24.0, 44.0, 5.5), (28.5, 45.0, 3.6), (25.5, 38.5, 4.4), (34.0, 46.0, 6), (25.0, 34.0, 4), (26.5, 37.5, 4.6), (34.5, 46.0, 6.5), (38.5, 30.5, 3.8), (26.5, 43.0, 4), (25.0, 42.0, 4.6), (37.5, 31.5, 3.6), (54.5, 39.5, 4.2), (31.0, 45.0, 3), (69.0, 42.0, 4.6), (19.5, 46.0, 2.6), (30.0, 27.5, 2.8), (55.5, 64.0, 3.6), (35.0, 58.0, 3)]      # 원본 칸에서 잰 눈: x, y, 반지름
IRIS=((150,66,16),(224,128,24),(255,206,70),(255,242,170))
SCAR={}
def giant(a,seed,k,first=None):
    a=np.pad(a,((4,4),(4,4),(0,0)));b=s3(a);al=b[...,3]>127
    al=nd.gaussian_filter(al.astype(float),1.6)>.5;h,w=al.shape
    src=b[...,:3].astype(float);m=(b[...,3]>127).astype(float)[...,None]
    # 큰 면은 부드럽게 이어 칠하고, 원래 선은 따로 살린다
    sm=nd.gaussian_filter(src*m,(1.8,1.8,0))/np.maximum(nd.gaussian_filter(m,(1.8,1.8,0)),.02);md=nd.median_filter(src,size=(4,4,1));lum=src@np.array([.3,.59,.11]);line=np.clip((nd.gaussian_filter(lum,3.4)-lum)/60,0,1)
    base=sm*.45+md*.55
    yy,xx=np.mgrid[0:h,0:w].astype(float);raw=al
    # 몸이 물결칠 때 살갗 무늬도 같이 움직이게 첫 장면과의 어긋남을 잰다
    def mid(q):
        c=q.sum(0);y=(q*np.arange(h)[:,None]).sum(0)/np.maximum(c,1);x=np.arange(w);g=c>12;return np.interp(x,x[g],y[g])
    sh=nd.gaussian_filter1d(mid(al)-mid(first),14) if first is not None else np.zeros(w);yy0=yy-sh[None,:]
    # 상처는 첫 장면에서 한 번 만들어 살갗과 같이 움직인다(scars.py). 뜯긴 자리는 몸을 다듬기 전에 도려낸다
    if first is None or k not in SCAR:SCAR[k]=scars(al,seed,((EYE[k][0]+4)*3,(EYE[k][1]+4)*3,max(EYE[k][2],3)*3))
    groove,lip,skin,torn=(nd.map_coordinates(q.astype(float),[np.clip(yy0,0,h-1),xx],order=1) for q in SCAR[k]);al=al&(torn<.5);core,cnt=nd.label(nd.binary_opening(al,np.ones((3,3))));ii=nd.distance_transform_edt(core==0,return_indices=True)[1];lab=core[ii[0],ii[1]]*al;ar=nd.sum(al,lab,range(cnt+1));near=nd.maximum(nd.binary_dilation(torn>=.5,iterations=9),lab,range(cnt+1));al=al&((ar[lab]>900)|~near[lab].astype(bool))      # 떨어져 나온 부스러기는 지운다
    # 몸의 부피: 등에서 빛을 받고 배로 갈수록 어둡다
    dist=nd.distance_transform_edt(al);bump=np.sqrt(np.clip(dist,0,54)/54)*36
    def ns(sz,sd):return nd.map_coordinates(noise(h,w,sz,sd),[np.clip(yy0,0,h-1),xx],order=1)
    n1,n2,n3=ns(21,seed),ns(9,seed+1),ns(4,seed+2)
    # 비늘 살갗: 엇갈린 반달, 자리마다 크기가 흔들린다
    q=8.0;wx,wy=xx+6*(n1-.5)*4,yy0+6*(n2-.5)*3;row=np.floor(wy/(q*.62));cx=(np.floor(wx/q+.5*(row%2))+.5-.5*(row%2))*q;cy=(row+.5)*q*.62;rr=np.hypot(wx-cx,(wy-cy)*1.25);sc=np.clip(1-rr/(q*.62),0,1);edge=(rr>q*.50)
    bodyk=np.clip((dist-9)/14,0,1)
    height=bump+bodyk*((sc*2.6+n3*1.2)*(1-skin)+(n2*3.2+n1*9)*(1-.7*skin))+lip*5.5-groove*9;gx,gy=nd.sobel(nd.gaussian_filter(height,.8),1)/8,nd.sobel(nd.gaussian_filter(height,.8),0)/8;nz=1/np.sqrt(1+gx**2+gy**2);li=np.clip((-gx*-.35+gy*.0+0)+(-gy*-1.0)*-1*-.0,-1,1)
    shade=nz*(.62)+(-gx*(-.45)-gy*(-.80))*nz*-.0
    lx,ly,lz=-.42,-.72,.55;shade=np.clip((gx*-1*lx+gy*-1*ly+lz)*nz,0,1.2)
    out=base*(.34+.92*shade)[...,None]*(1-.30*bodyk*edge*(n1>.35)*(1-skin))[...,None];out*=(1-.75*line)[...,None]
    out*= (1-.38*np.clip((yy-h*.62)/(h*.3),0,1))[...,None]
    out=out*np.array([.90,.94,1.02])+np.array([1,6,12])
    # 아문 살은 옅고 불그스름하고 골 안은 검붉다. 살의 높낮이대로 빛을 받는다
    gray=np.clip(out@np.array([.3,.59,.11]),0,200);tone=(gray[...,None]*.50+np.array([104,70,68]))*(.42+.86*shade)[...,None]*(1-.30*np.clip((yy-h*.62)/(h*.3),0,1))[...,None];k_=(np.clip(skin*.92,0,1))[...,None];out=out*(1-k_)+tone*k_
    deepc=np.array([70,12,18])*(.55+.75*shade)[...,None];k_=np.clip(groove*1.25-.12,0,1)[...,None];out=out*(1-k_)+deepc*k_
    # 스스로 빛나는 자리(미끼 등불, 눈, 무늬의 가장 밝은 곳)는 어두워지지 않는다
    mx,mn=src.max(-1),src.min(-1);sat=(mx-mn)/np.maximum(mx,1);lit=((mx>225)&(sat>.42)&(lum>95)).astype(float)*(m[...,0]);lab,cnt=nd.label(lit>0);ar=nd.sum(lit>0,lab,range(cnt+1));lit=lit*(ar[lab]<760);hot=nd.gaussian_filter(lit,1.2);hot=np.clip(hot*1.3,0,1);out=out*(1-hot[...,None])+np.clip(sm*1.18+18,0,255)*hot[...,None]
    if EYE[k][2]>0:      # 등불처럼 타는 눈
        ex,ey,er=(EYE[k][0]+4)*3+1,(EYE[k][1]+4)*3+1,EYE[k][2]*3;ey+=sh[int(ex)];d=np.hypot(xx-ex,(yy-ey)*1.05);t=d<er+4;out[t]=(10,8,14);
        for rr_,cc in zip((er,er*.86,er*.66,er*.44),IRIS):out[d<rr_]=cc
        out[(np.abs(xx-ex)<er*.20)&(np.abs(yy-ey)<er*.80)]=(16,6,8);out[np.hypot(xx-ex+er*.42,yy-ey+er*.42)<er*.20]=(255,255,250)
    rim=al&(np.roll(~al,3,0));out[rim]=out[rim]*.45+np.array([70,130,170])*.62      # 위에서 스미는 물빛
    ol=al&~nd.binary_erosion(al,iterations=2);low=ol&~rim;out[low]*=.25
    return out,al,raw
def giants(k):
    F=frames(k);F=[F[int(i*len(F)/BIG)] for i in range(BIG)];R=[];first=P=None
    for f in F:
        o,al,raw=giant(f,k+1,k,first)
        if first is None:first=raw
        if P is None:pal=Image.fromarray(np.clip(o,0,255).astype(np.uint8)).quantize(44,method=Image.MEDIANCUT,dither=0,kmeans=2);P=np.vstack([np.array(pal.getpalette()[:132]).reshape(-1,3),IRIS]).astype(float)
        h,w=al.shape;i=((((o+(tile(h,w)-.5)[...,None]*9)[:,:,None]-P)**2)*np.array([.3,.59,.11])).sum(-1).argmin(-1);r=np.dstack([P[i],al*255]).astype(np.uint8);r[~al]=0;lab,cnt=nd.label(al,np.ones((3,3)));r[(nd.sum(al,lab,range(cnt+1))<60)[lab]]=0;R.append(r)
    return R
def small(R):
    """작은 그림: 세 칸을 하나로 모으고 테두리를 다시 두른다"""
    out=[]
    for r in R:
        h,w=r.shape[0]//3,r.shape[1]//3;q=r[:h*3,:w*3].reshape(h,3,w,3,4).astype(float);a=(q[...,3]>0).sum((1,3));c=(q[...,:3]*(q[...,3:]>0)).sum((1,3))/np.maximum(a,1)[...,None];al=a>=4;c=np.clip((c-110)*1.12+116,0,255);e=al&~nd.binary_erosion(al);c[e]*=.45;s=np.dstack([np.round(c/12)*12,al*255]).clip(0,255).astype(np.uint8);s[~al]=0;out.append(s)
    return out
def pack(R,name,fps):
    h,w=R[0].shape[:2];n=len(R);A=np.zeros((h*((n+3)//4),w*4,4),np.uint8);u=[w,h,0,0]
    for f,r in enumerate(R):
        A[(f//4)*h:(f//4)*h+h,(f%4)*w:(f%4)*w+w]=r;ys,xs=np.where(r[...,3]>0);u=[min(u[0],int(xs.min())),min(u[1],int(ys.min())),max(u[2],int(xs.max())+1),max(u[3],int(ys.max())+1)]
    Image.fromarray(A).save(os.path.join(OUT,name+'.png'),optimize=True);return dict(canvas=[w,h],used_union=u,frames=n,fps=round(fps,2))
if __name__=='__main__':
    p=os.path.join(OUT,'fish.json');J=json.load(open(p)) if os.path.exists(p) else {'glow':[0]*20,'small':[0]*20,'big':[0]*20}
    for k in [int(x)-1 for x in sys.argv[2:]] or range(20):
        f=C[k]['fps'];n=C[k]['frames'];J['glow'][k]=pack(glowing(k),'g%02d'%(k+1),f);R=giants(k);slow=f*BIG/n*.62;J['big'][k]=pack(R,'b%02d'%(k+1),slow);J['small'][k]=pack(small(R),'s%02d'%(k+1),slow);print(k+1,C[k]['name'],J['big'][k],flush=True)
    json.dump(J,open(p,'w'))
