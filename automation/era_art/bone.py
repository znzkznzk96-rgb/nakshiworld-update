from core import *
FARB=hx('2a1a22 3d2730 553a3c 6d4e48 82604f 957059 a07a60')
AMB=hx('5a1a08 9a3a08 d86a10 ffa028 ffd060 fff0a8 ffffff')
from spec import *
from swim import at
def fin(c,f,ramp=BONE,r=.95):
    if f.get('sail'):
        P=np.array(f['sail'],float);b0,b1=np.array(f['b0'],float),np.array(f['b1'],float);top=smooth(P[1:-1],60)
        for i in range(10):
            u=i/9;a=b0+(b1-b0)*(.02+.96*u);e=top[int(4+u*54)];d=e-a;c.stroke(smooth([a,a+d*.5+np.array([-1.5+u,0]),e],20),1.25,.6,ramp,bulge=.2)
        return
    if f.get('ridge'):
        b0,b1,t=[np.array(f[k],float) for k in('b0','b1','t')];n=f['n']
        for i in range(n):
            u=(i+.3)/n;a=b0+(b1-b0)*u;h=(t-(b0+b1)/2)[1];q=np.sin(np.pi*min(1,u*.9+.1))**.7
            a=a+np.array([0,(h*.0)]);c.stroke([(a[0],a[1]-np.sign(h)*(-1)*0),(a[0]+3,a[1]+h*(.35+.75*q))],1.25,.6,ramp,bulge=.2)
        return
    if f.get('wing'):
        b0,b1,t=[np.array(f[k],float) for k in('b0','b1','t')];n=f['n'];s=np.sign(t[1]-b0[1]);d=t-(b0+b1)/2;L=np.hypot(*d);nn=np.array([-d[1],d[0]])/L;nn=nn if nn[0]>0 else -nn
        for i in range(n-1,0,-1):
            u=i/(n-1);a=b0+(b1-b0)*u;e=t-d*(u**1.5)*.62+nn*L*.10*np.sin(np.pi*min(1,u*1.1));m=(a+e)/2+nn*L*.03;c.stroke(smooth([a,m,e],30),1.2,.5,ramp,bulge=.3)
        el=b0+(t-b0)*.36-nn*L*.05;wr=b0+(t-b0)*.68-nn*L*.035;c.stroke([b0,el],1.9,1.5,ramp,bulge=.7);c.stroke([el,wr],1.6,1.3,ramp,bulge=.6);c.stroke(smooth([wr,wr+(t-wr)*.5-nn*.4,t],14),1.3,.6,ramp,bulge=.4);return
    b0,b1,t=[np.array(f[k],float) for k in('b0','b1','t')]
    for i in range(f['n']):
        u=i/(f['n']-1);a=b0+(b1-b0)*u;e=t+(b1-t)*(u**1.25)*.62;d=e-a;nr=np.array([-d[1],d[0]])*.07*(-1 if d[1]<0 else 1);P=smooth([a,a+d*.5+nr,e],24);c.stroke(P,r*(1.25-.35*u),.38,ramp,bulge=.35)
def tail(c,T,ramp=BONE):
    b,u,n,l=[np.array(T[k],float) for k in('b','u','n','l')];n=n+np.array([6.,0])
    for e in(u,l):
        for q,r in((.8,1.),(.5,1.1),(.24,1.2),(0,1.5)):
            g=e+(n+np.array([1.5,0])-e)*q;a=b+np.array([.6,0])+(n-b)*q*.45;d=g-a;c.stroke(smooth([a,a+d*.5+np.array([1.6-q,-d[1]*.05]),g],26),r,.55,ramp,bulge=.3)
    c.blob([b+(-1.5,-2.2),b+(1.5,-3),b+(3.4,0),b+(1.5,3),b+(-1.5,2.2)],1.8,ramp)
def fan(c,T,ramp=BONE):
    b,u,n,l=[np.array(T[k],float) for k in('b','u','n','l')];E=smooth([u,(u+n)/2+np.array([3.2,0]),n,(l+n)/2+np.array([3.2,0]),l],60)
    for i in(0,8,1,7,2,6,3,5,4):e=E[int(i/8*59)];a=b+np.array([.8,(i-4)*.7]);c.stroke(smooth([a,a+(e-a)*.5,e],20),1.25,.75,ramp,bulge=.3)
def body(s,c,far=True):
    T,B=np.array(s['top'],float),np.array(s['bot'],float);ft,fb=PchipInterpolator(*T.T),PchipInterpolator(*B.T);h=s['head'];xe=T[-1,0];sp=lambda x:ft(x)+(fb(x)-ft(x))*(.40+.1*np.clip((x-h)/(xe-h),0,1))
    for P in s.get('whip',[]):
        P=smooth(P,60);c.stroke(P,1.35,.7,BONE)
        for i in range(3,60,5):c.stroke([P[i],P[i]+np.array([.3,.2])],1.7-.9*i/60,ramp=BONE,edge=False)
    for q,T_ in s.get('stems',[]):
        q=smooth(q,24);tail(c,T_);c.stroke(q,1.5,1.2,BONE)
        for i in range(1,24,3):c.stroke([q[i],q[i]+np.array([.2,.2])],2.,1.9,BONE,edge=False)
    if s.get('tail'):(fan if s.get('tfan') else tail)(c,s['tail'])
    for f in s.get('low',[]):fin(c,f)
    for f in s['fins']:fin(c,f)
    for a,b in s.get('spikes',[])+s.get('horn',[]):a,b=np.array(a,float),np.array(b,float);c.stroke(smooth([a+(a-b)*.12,(a+b)/2+np.array([-.7,0]),b],20),1.5,.5,BONE,bulge=.25)
    X=np.arange(h+1,xe-1,1.);step=6.2
    xs=np.arange(h+1.5,xe-2,step)
    def rib(x,o,ramp,r,cut=1.):
        y=sp(x);H=(fb(x)-y)*.95*cut;g=min(1,H/12);return c.stroke(smooth([(x+o,y+.5),(x+o-1.6*g,y+H*.38),(x+o+.6*g,y+H*.78),(x+o+4.2*g,y+H)],30),r*(.75+.3*g),.42,ramp,bulge=.25,edge=ramp is BONE)
    end=h+(xe-h)*.68
    for x in xs:
        if x<end:rib(x,3.1,FARB,1.15,.93)
    for x in xs:                                   # 등 쪽 가시뼈
        y=sp(x);H=(y-ft(x))*.92;c.stroke(smooth([(x,y),(x+1.2,y-H*.5),(x+3.6,y-H)],16),1.2,.5,BONE,bulge=.15)
    for x in xs:
        if x<end:rib(x,0,BONE,1.5)
        else:y=sp(x);H=(fb(x)-y)*.92;c.stroke(smooth([(x,y),(x+1.2,y+H*.5),(x+3.2,y+H)],16),.85,.4,BONE)
    for x in np.arange(h-1,xe+2,3.1)[::-1]:      # 등뼈 마디
        r=2.7-1.3*(x-h)/(xe-h);y=sp(min(x,xe));c.blob(np.array([(x-1.5,y-r),(x+1.3,y-r*.8),(x+1.3,y+r*.8),(x-1.5,y+r)]),1.6,BONE,sm=False)
    return c,ft,fb,sp
DK=np.array([26,13,20.]);
def socket(c,x,y,r,glow=AMB):
    xx,yy=c.cx,c.cy;d=np.hypot(xx-x,(yy-y)*1.08);m=(d<r)&c.a;c.rgb[m]=DK
    low=(d>=r)&(d<r+1)&(yy>y)&c.a;c.rgb[low]=BONE[5];up=(d>=r)&(d<r+1)&(yy<=y)&c.a;c.rgb[up]=BONE[1]
    X,Y=c.fwd(x,y);n=6 if c.f%8<5 else 5
    for (dx,dy),k in list(zip([(0,0),(-1,0),(0,-1),(1,0),(0,1),(-1,-1)],[6,4,4,3,2,3]))[:n]:c.px(X+dx,Y+dy,glow[k],em=glow[3])
def hole(c,P,col=DK):
    m=c.down(c.poly(smooth(P,60,True)).astype(float))>.5;m&=c.a;c.rgb[m]=col;r=nd.shift(m,(1,0),order=0)&~m&c.a;c.rgb[r]=BONE[5]
def crack(c,P):c.line(P,BONE[1])
def teeth(c,P,n,l,up=False,r=.9):
    P=smooth(P,60)
    for i in range(n):
        p=P[int((i+.5)/n*59)];g=l*(.7+.5*((i*7)%3)/2);c.stroke([p,(p[0]+.35,p[1]+(-g if up else g))],r,.3,BONE,bias=.22,thr=.35)
def shark(c):
    c,ft,fb,sp=body(SH,c)
    for i in range(4):x=39+i*2.6;c.stroke(smooth([(x+1,31.5),(x-1.2,39),(x+1.2,47)],20),.9,.5,BONE)   # 아가미 활
    j=c.blob([(18.5,45.5),(24,46.6),(31,45.8),(36.5,41.5),(39.5,42.5),(38,47.5),(31,51.6),(24,51),(20,49)],2.6)
    teeth(c,[(20.5,45.8),(26,46.6),(33,44.6)],5,2.6,True,1.05)
    c.blob([(6.8,37),(12,32),(20,28),(30,25),(39,24.8),(43,28),(42.5,34),(38.5,39.5),(33,41.6),(24,42),(16,41.4),(9.5,40.2)],5.5)
    teeth(c,[(15,41.2),(24,42.2),(33,41.4)],7,3.9,False,1.15);hole(c,[(31.5,34),(36,31.5),(39.4,33),(37,37.4),(32.6,38.6)]);hole(c,[(13,36.4),(16,35),(17.5,36.6),(14.6,38)]);socket(c,26,35.2,3.9)
    crack(c,[(30,25),(31,28),(29.6,30)]);crack(c,[(20,28.6),(19,31.4),(21,33)]);crack(c,[(36,26),(37.4,29)]);return c
def tuna(c):
    c,ft,fb,sp=body(TU,c)
    for b,t,r in TU['cry']:crystal(c,b,t,r)
    c.blob([(8,43.4),(14,44.8),(21,44.6),(28,43),(31.5,45),(28,50),(21,51.6),(14,48.4)],2.4)
    teeth(c,[(10.5,43.6),(16,44.4),(24,43.8)],6,1.9,True,.7)
    c.blob([(7,39.8),(14,35),(23,29.4),(31,26.4),(36,28.6),(36.4,35),(34,40.5),(28,42),(18,42.2),(10,41.8)],5)
    teeth(c,[(9,41.8),(16,42.6),(24,42.4)],6,1.9,False,.7)
    c.stroke(smooth([(34.6,29.5),(38.4,36),(37.6,44),(32.6,51)],30),1.5,1.1,BONE,bulge=.2);hole(c,[(28.4,36),(32,33.6),(33.8,36.4),(30.6,39.6)]);hole(c,[(12,38.4),(14.6,37),(15.6,38.6),(13,39.8)]);socket(c,22.4,36.6,3.7)
    crack(c,[(28,28),(27,30.6),(29,32)]);crack(c,[(33,28),(34.2,31)]);return c
def crystal(c,b,t,r,ramp=AMB,em=None):
    b,t=np.array(b,float),np.array(t,float);d=t-b;L=np.hypot(*d);d/=L;n=np.array([-d[1],d[0]]);n=n if n[0]<0 else -n
    P=[b+n*r*.55,b+d*L*.62+n*r,t,b+d*L*.7-n*r*.9,b-n*r*.55];m=c.poly(P);c.put(m,np.full(m.shape,.42),ramp)
    k=c.poly([P[0],P[1],t,b+d*L*.66+n*r*.05,b+n*.1]);c.put(k,np.full(m.shape,.68),ramp,edge=False);k=c.poly([P[1],t,b+d*L*.66+n*r*.05]);c.put(k,np.full(m.shape,.9),ramp,edge=False)
def puffer(c):
    cx,cy=PU['c'];rx,ry=PU['r'];tail(c,PU['tail'])
    an=np.deg2rad([-152,-128,-104,-80,-56,-32,150,126,102,78,54,30])
    for a in an:
        u=np.array([np.cos(a),np.sin(a)]);p=np.array([cx,cy])+u*[rx-.5,ry-.5];n=u/np.array([rx,ry]);n/=np.hypot(*n);crystal(c,p-n*1.5,p+n*12,3.2)
    E=lambda f,a0,a1,sx=0:[(cx+sx+f*rx*np.cos(t),cy+ry*.97*np.sin(t)) for t in np.linspace(a0,a1,40)]
    X=[.8,.5,.18,-.14,-.44]
    for f in X:c.stroke([(cx+2+f*rx*np.cos(0)*1+ (1-abs(np.sin(t)))*-3, cy+np.sqrt(1-f*f)*ry*.95*np.sin(t)) for t in np.linspace(-np.pi/2,np.pi/2,40)],.95,.95,FARB,edge=False)
    c.stroke([(x,cy-np.sqrt(max(0,1-((x-cx)/rx)**2))*ry+1.2) for x in np.linspace(cx-rx*.5,cx+rx*.97,40)],1.5,1.2)
    c.stroke([(x,cy+np.sqrt(max(0,1-((x-cx)/rx)**2))*ry-1.2) for x in np.linspace(cx-rx*.5,cx+rx*.97,40)],1.3,1.1)
    for f in X:
        H=np.sqrt(1-f*f)*ry*.95;c.stroke([(cx+f*rx+np.cos(t)*(4.5*(.5+f)),cy+H*np.sin(t)) for t in np.linspace(-np.pi/2,np.pi/2,40)],1.6,1.2,BONE,mid=.5)
    for x in np.arange(66,82,2.3)[::-1]:c.blob(np.array([(x-1.15,cy-2.2),(x+1.1,cy-1.8),(x+1.1,cy+1.8),(x-1.15,cy+2.2)]),1.6,BONE,sm=False)
    c.blob([(17,58),(23,59.4),(30,59),(36.5,55),(40,57),(38.5,64),(32,68.6),(24,66),(18,62)],3);teeth(c,[(21,59.4),(26,60),(33,58.4)],4,1.8,True,.9);c.blob([(12.6,58),(17,57.4),(20,60),(17,62.6),(13,61.4)],1.8,bias=.1)
    c.blob([(18,51),(20,42),(27,35),(35,32.5),(40,38),(41,48),(38.5,56),(31,59),(23,57.5),(18,55.6)],6);c.blob([(12.6,52),(17,50),(20.5,52.6),(19,56.4),(13.4,56.4)],2,bias=.1)
    hole(c,[(33.5,50),(37.4,47.4),(38.2,52),(34.4,55)]);socket(c,27,48,5);crack(c,[(33,33),(32,37),(34,40)]);crack(c,[(21,41),(23,43.4),(22,45)]);return c

def skull(c,s,ft,fb):
    """머리 선과 입 자리에서 머리뼈·턱·이·아가미뚜껑을 만든다"""
    h=s['head'];ex,ey,er=s['eye'];mx,my,cx_,cy_=s['mouth'];x0=s['top'][0][0];H=fb(h)-ft(h);big=cx_-mx>12
    X=np.linspace(x0+1,h-3,6);up=[(x,ft(x)-.3) for x in X];back=[(h-.4,ft(h)+H*.14),(h-.2,ft(h)+H*.36),(h-2.4,ft(h)+H*.56)];jy=lambda x:my+(cy_-my)*np.clip((x-mx)/(cx_-mx),0,1.25)
    low=[(x,jy(x)) for x in np.linspace(min(h-5,cx_+5),mx+1.2,4)]
    XJ=np.linspace(mx+1.2,h-5,5);jaw=[(mx+1.,jy(mx)+1.2)]+[(x,jy(x)+1.5) for x in np.linspace(mx+4,cx_+1,3)]+[(h-5,ft(h)+H*.56),(h-2.6,ft(h)+H*.66)]+[(x,min(fb(x),max(fb(x)-.3,jy(x)+3.4))) for x in XJ[::-1][:-1]]
    c.blob(jaw,2.4);n=max(3,int((cx_-mx)/2.3));teeth(c,[(mx+1.6,jy(mx)+1.6),((mx+cx_)/2,jy((mx+cx_)/2)+1.7),(cx_,jy(cx_)+1.6)],max(2,n-1),1.7+big*.6,True,.8)
    c.blob(up+back+low,max(3.4,min(5.5,H*.22)));teeth(c,[(mx+.9,jy(mx)),((mx+cx_)/2,jy((mx+cx_)/2)+.2),(cx_,jy(cx_))],n,1.9+big*.9,False,.85)
    ox=h-.6;c.stroke(smooth([(ox-.6,ft(h)+H*.10),(ox+2.4,ft(h)+H*.38),(ox+1.8,ft(h)+H*.68),(ox-2.6,ft(h)+H*.94)],30),1.45,1.05,BONE,bulge=.2)
    q=h-3.6-(ex+er+1.4)
    if q>2.2:a=ex+er+1.5+q/2;r=min(3,q/2+.5);hole(c,[(a-r,ey+.4),(a,ey-r*.9),(a+r,ey+.2),(a-.2,ey+r*1.1)])
    if ex-er-x0>4.5:a=x0+(ex-er-x0)*.55;hole(c,[(a-1.3,ey+.9),(a+.3,ey-.5),(a+1.3,ey+.7),(a,ey+1.6)])
    socket(c,ex,ey,er+.5);a=ex+1.5;crack(c,[(a,ft(a)+1),(a-1,ft(a)+3),(a+.4,ft(a)+4.4)]);a=h-5;crack(c,[(a,ft(a)+1),(a+1.2,ft(a)+3.6)])
def common(c,k):
    s=at(k,c.f);c,ft,fb,sp=body(s,c)
    for b,t_,r in s.get('cry',[]):crystal(c,b,t_,r)
    for (x,y),(a,b),sk in s.get('plate',[]):amber(c,x,y,a,b,sk)
    if s.get('bill'):
        b=np.array(s['bill'],float);a=np.array([s['mouth'][0]+6,s['mouth'][1]-2.4]);P=smooth([a,(a+b)/2+np.array([0,.6]),b],40);c.stroke(P,2.,.7,BONE)
        for i in range(4,38,6):crack(c,[P[i]+(-.6,-.8),P[i]+(.8,.8)])
    if k in EMBER:
        h=s['head'];xe=s['top'][-1][0]
        for i,x in enumerate(np.arange(h+2.4,xe-3,3.1)):
            y=sp(x);q=(i-c.f)%8;c.dot(x,y,AMB[5 if q==0 else 4 if q in(1,7) else 3 if q in(2,6) else 2],em=AMB[2]);c.dot(x,y+1,AMB[3 if q<2 or q==7 else 1],em=AMB[1])
    skull(c,s,ft,fb)
    if k in EMBER:
        h=s['head'];ex,ey,er=s['eye']
        for P in([(h-3,ft(h-3)+2),(h-5,ft(h-4)+5),(h-3.6,ft(h-4)+7)],[(ex-1,ft(ex-1)+1.5),(ex-2.6,ft(ex-2)+3)]):c.line(P,AMB[3],em=AMB[2],only=c.a)
    if s.get('pec'):fin(c,s['pec'])
    for x,y,a,b in s.get('rings',[]):ring(c,x,y,a,b)
    return c
def amber(c,x,y,a,b,sk):
    P=[(x-a*.5+b*sk,y-b*.5),(x+a*.34+b*sk,y-b*.56),(x+a*.55,y-b*.1),(x+a*.42-b*sk,y+b*.5),(x-a*.3-b*sk,y+b*.56),(x-a*.56,y+b*.1)];m=c.blob(P,2.4,AMB,bias=-.12,sm=False);c.line([(x-a*.3+b*sk,y-b*.34),(x-a*.36,y+b*.2)],AMB[5]);c.line([(x+a*.05,y-b*.1),(x+a*.2,y+b*.14),(x+a*.05,y+b*.3)],AMB[0])
def ring(c,x,y,a,b):
    """주인의 꼬리를 도는 뼈 고리"""
    for i,u in enumerate(np.linspace(0,2*np.pi,15)[:-1]+c.f/16*2*np.pi/14*2):
        p=np.array([x+a*np.cos(u),y+b*np.sin(u)]);front=np.cos(u)<.35;c.stroke([p,p+np.array([-.7*np.sin(u),1.6*np.cos(u)])],1.5 if front else 1.,ramp=BONE if front else FARB,edge=front)
def squid(c):
    s=SQ
    for f in s['fins']:fin(c,f)
    for i,P in enumerate(s['arms']):
        P=smooth(P,46);n=len(P);far=i in(3,4,2)
        for j in range(n-1,0,-3):r=1.9*(1-.62*j/n);c.stroke([P[j],P[max(0,j-2)]],r*.82,r,FARB if far else BONE,bulge=.25)
    m=c.poly(smooth(s['body'],140,True));cy=25.8;q=(c.Y-cy)/np.maximum(.4,np.interp(c.X,[49,60,72,84,96,105],[10.4,10.6,9,6,2.8,.4]));sh=np.clip(.5-.42*q-.18*q*q+.12,0,1);rib=((c.X+1.9*(q*q)*2)/4.6)%1;sh=np.where(rib<.26,sh-.34,np.where(rib<.5,sh+.12,sh));c.put(m,sh,BONE,True,.5)
    for x in(57,68,80):c.line([(x+1.9*(1-v*v),cy+v*np.interp(x,[49,60,72,84,96,105],[10,10,8.4,5.6,2.6,.4])) for v in np.linspace(-.8,.8,20)],AMB[3],em=AMB[2],only=c.a)
    x,y,a,b=s['collar'];c.blob([(x+a*np.cos(t),y+b*np.sin(t)) for t in np.linspace(0,2*np.pi,24)[:-1]],2.6)
    for v in(-9,-3,3,9):hole(c,[(x-1,y+v),(x+.2,y+v-1.4),(x+1.2,y+v),(x,y+v+1.4)])
    c.blob([(36,21),(40,18.4),(44.6,20),(45.6,26),(44.6,31.6),(40,33),(36,30.6),(33.6,26)],3.4);hole(c,[(34.6,24.6),(36.4,23.6),(36.6,26),(35,26.6)]);socket(c,40.6,26.6,3.6);return c

# 화석마다 돌이 된 빛이 다르다: (짙은 쪽, 밝은 쪽) 물들임과 눈의 불빛
B0=BONE.copy();F0=FARB.copy();A0=AMB.copy()
IV=((1,1,1),(1,1,1));UM=((.95,.78,.66),(.96,.84,.66));SL=((.86,.98,1.3),(.84,.92,1.02));MO=((.85,1.,.72),(.90,.94,.74));RO=((1.05,.74,.72),(1.,.87,.78));OB=((.55,.50,.85),(.74,.68,.86));OP=((.72,1.,1.15),(.87,.98,.95));GO=((1.05,.85,.5),(1.02,.88,.58))
EM=None;RD=hx('4a0410 8a0c18 d02028 ff4838 ff9068 ffd8b0 ffffff');GN=hx('0c3a1c 14702c 2cb040 70e858 b8ff88 ecffd0 ffffff');BL=hx('08304c 0c5a80 1490b4 30d0e0 90f4f0 dcfffc ffffff')
EMBER=(10,15,19)
TONE={0:(SL,EM),1:(UM,EM),2:(IV,EM),3:(MO,GN),4:(RO,EM),5:(OP,EM),6:(GO,RD),7:(IV,BL),8:(SL,EM),9:(RO,RD),10:(OB,RD),11:(UM,GN),12:(IV,EM),13:(OP,BL),14:(UM,EM),15:(OB,EM),16:(GO,EM),17:(SL,RD),18:(IV,EM),19:(OB,EM)}
def draw(k,w,h,inv=None,f=0):
    (d,l),g=TONE[k];t=np.linspace(0,1,7)[:,None];q=np.array(d)*(1-t)+np.array(l)*t;BONE[:]=np.clip(B0*q,0,255);FARB[:]=np.clip(F0*q,0,255);AMB[:]=A0 if g is None else g
    try:c=Cv(w,h,inv,f);return {4:squid,12:puffer,14:tuna,18:shark}.get(k,lambda q:common(q,k))(c)
    finally:BONE[:]=B0;FARB[:]=F0;AMB[:]=A0
