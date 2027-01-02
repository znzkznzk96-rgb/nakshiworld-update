# 4번 낚시터 3구역 멈춘 미래: 같은 자리가 먼 뒷날 물에 잠긴 도시가 되었다. 시계가 부서진 순간 비도 번개도 그대로 멈췄다
import os,sys;sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','spot_art'))
import rift
from rift import *
RK.update(alb='5a6486',dark='222a48',warm='7a6aa0',stain=.25)
K={k:v for k,v in RK.items() if k!='stain'};CY,MG,YL,GN,VI=C('48e8ff'),C('ff4ab0'),C('ffd060'),C('6affa0'),C('a070ff')
def glowline(g,pts,rad,z,col,fog=0.,lit=0.):
    t=tube(g,[(x,y,rad) for x,y in pts],1);q=np.sqrt(np.clip(1-t[2]**2,0,1));g.put(t[0],col,(0,0,1),z,1,fog,emis=(col*(1-q[...,None]*.5)+C('ffffff')*q[...,None]*.5)*1.)
    if lit:m=np.mean(pts,0);g.lit.append((m[0],m[1],None,col*lit,46))
def icon(g,x,y,s,kind,col,z,fog=0.):
    """간판 그림: 물고기, 시계, 닻, 번개, 물결"""
    P=lambda q:[(x+a*s,y+b*s) for a,b in q];r_=max(.75,s*.085);an=np.linspace(0,2*math.pi,25)
    if kind=='fish':glowline(g,P([(-1+.0,0),(-.6,-.42),(0,-.5),(.45,-.2),(.95,-.5),(.95,.5),(.45,.2),(0,.5),(-.6,.42),(-1,0)]),r_,z,col,fog);glowline(g,P([(-.56,-.08),(-.50,-.08)]),r_*1.1,z,col,fog)
    elif kind=='clock':glowline(g,P([(math.cos(a)*.85,math.sin(a)*.85) for a in an]),r_,z,col,fog);glowline(g,P([(0,-.55),(0,0),(.36,.22)]),r_,z,col,fog)
    elif kind=='anchor':glowline(g,P([(0,-.9),(0,.8)]),r_,z,col,fog);glowline(g,P([(-.4,-.45),(.4,-.45)]),r_,z,col,fog);glowline(g,P([(-.75,.15),(-.5,.62),(0,.82),(.5,.62),(.75,.15)]),r_,z,col,fog)
    elif kind=='bolt':glowline(g,P([(.25,-.9),(-.4,.1),(.1,.1),(-.25,.9)]),r_*1.2,z,col,fog)
    else:
        for b in(-.45,.05,.55):glowline(g,P([(a,b+.16*math.sin(a*5)) for a in np.linspace(-.85,.85,15)]),r_,z,col,fog)
def sign(g,x,y,w,h,z,col,icons,fog=0.,side=True):
    """벽에서 튀어나온 세로 네온 간판"""
    g.put(g.box(x-w/2-1.6,y-1.6,x+w/2+1.6,y+h+1.6),'1a1c34',(.1,-.1,1),z,1,fog,line=1.);g.put(g.box(x-w/2,y,x+w/2,y+h),C('241f44')+col*.10,(0,0,1),z+.2,1,fog,emis=col*.10);b=w/2+.1
    glowline(g,[(x-b,y),(x+b,y),(x+b,y+h),(x-b,y+h),(x-b,y)],.75,z+.6,col,fog,.55)
    for i,k in enumerate(icons):n=len(icons);icon(g,x,y+h*(i+.5)/n,min(w*.40,h/n*.40),k,col if i%2==0 else C('ffffff')*.35+col*.65,z+.8,fog)
def tower(g,x,w,h,z,seed,fog,base,alb='3a4468',d=.30,lean=0.,lights=.34,broken=0.,win=(5.2,6.4),cols=None,top=None,under=False):
    """창이 줄지은 고층 건물. 앞면과 옆면, 물때, 부서진 꼭대기"""
    R=np.random.default_rng(seed);s=w*abs(d);e=-1 if d<0 else 1;T=lambda u,v:(x+u+lean*v,base-v);cols=cols or ('ffd070','ffd070','8ae8ff','ff8ad0')
    for face in(0,1):
        p=[T(-w/2,-4),T(w/2,-4),T(w/2,h),T(-w/2,h)] if face==0 else [T(e*w/2,-4),T(e*(w/2+s),-4),T(e*(w/2+s),h-s*.30),T(e*w/2,h)]
        if broken and face==0:n=7;p=[T(-w/2,-4),T(w/2,-4)]+[T(w/2-w*i/n,h-broken*h*(.25+.75*R.random())*(1 if 0<i<n else .4)) for i in range(n+1)]
        r=g.poly(p);v=base-r.Y;u=r.X-x-lean*v;a0=-w/2 if face==0 else min(e*w/2,e*(w/2+s));wd=w if face==0 else s;nw=max(2,int(wd/win[0]/(1 if face==0 else .8)));cw=wd/nw;k=(u-a0)/cw;ci=np.floor(k);kf=k-ci;rw=v/win[1];ri=np.floor(rw);rf=rw-ri;hit=(kf>.20)&(kf<.80)&(rf>.22)&(rf<.74)&(ri>0)&(v<h-3);hh=h01(ci*7.3+ri*3.1+seed*1.7,1+face);blk=h01(np.floor(ci/2)*5.1+np.floor(ri/3)*9.7+seed,4);on=hit&(hh<lights*(.35+1.3*blk));c=h01(ci*2.7+ri*8.9+seed,7);pick=np.stack([C(cols[i]) for i in np.minimum(3,(c*4).astype(int)).ravel()]).reshape(c.shape+(3,));A=C(alb)*(.86+.28*fbm(r.X,r.Y,9,16,seed,3))[...,None]*(1. if face==0 else .74);st=sm(.55,.74,fbm(u,v,2.4,30,seed+3,3))*.45;A=A*(1-st[...,None])+C('161c34')*st[...,None];bd=(ri%7==6)&(rf<.55);A=np.where(bd[...,None],A*1.35,A);A=np.where(hit[...,None],C('10162c')+C(alb)*.16,A);A=np.where(on[...,None],pick,A);E=np.where(on[...,None],pick*(.50+.5*h01(ci*1.1+ri*2.3,9))[...,None],0);g.put(r,A,(.05,-.05,1) if face==0 else (.85*e,-.05,.5),z-(0 if face==0 else 1),np.where(hit,.85,np.where((kf<.05)|(rf<.06),.72,1)),fog,emis=E*(1-fog*.6),line=1.)
    if not broken:
        r=g.poly([T(-w/2,h),T(w/2,h),T(w/2+max(0,e)*s,h-s*.30*(e>0)),T(0,h+s*.10),T(-w/2-max(0,-e)*s,h-s*.30*(e<0))]);g.put(r,C(alb)*1.25,(0,-.9,.4),z-.5,1,fog,line=.8)
        if top=='mast':t=tube(g,[T(0,h-1)+(1.3,),T(0,h+w*.9)+(.55,)],1);g.put(t[0],'7a86a8',round_n(t[2],t[3],t[4]),z-.2,1,fog,line=.5);q=T(0,h+w*.9);b=g.box(q[0]-3,q[1]-3,q[0]+3,q[1]+3);dd=np.hypot(b.X-q[0],b.Y-q[1]);g.put(b.sub(dd<1.7),'ff5a50',(0,0,1),z,1,fog,emis=C('ff4a40'))
        if top=='tank':r=g.box(T(-w*.26,h)[0],base-h-w*.34,T(w*.20,h)[0],base-h+1);u=(r.X-(r.X.min()+r.X.max())/2)/(w*.23);g.put(r,'6a7698',(u*.9,0,.6),z-.2,1-.3*((r.Y%4)<.8),fog,line=.8)
    else:
        for i in range(5):a=R.uniform(-w*.42,w*.42);y=h-broken*h*R.uniform(.2,.9);t=tube(g,[T(a,y-2)+(.6,),T(a+R.uniform(-4,4),y+R.uniform(6,16))+(.45,)],1);g.put(t[0],'5a5a78',round_n(t[2],t[3],t[4]),z+.4,1,fog)
def broken_clock(g,x,y,R0,z,fog):
    """하늘에 뜬 채 부서진 큰 시계. 열두 시 오 분 전에 멈췄다"""
    r=g.box(x-R0*1.3,y-R0*1.3,x+R0*1.3,y+R0*1.3);dx,dy=r.X-x,r.Y-y;q=np.hypot(dx,dy)/R0;an=np.arctan2(dx,-dy);n=fbm(r.X,r.Y,11,11,901,3);crack=np.abs(fbm(r.X,r.Y,26,26,905,3)-.5)*26;gone=(an>.55)&(an<1.55)&(q>.30+(n-.5)*.5)
    face=(q<.86)&~gone;rim=(q>.84)&(q<1.)&~((an>.48)&(an<1.62));tk=np.abs(((an/(2*math.pi)*12+.5)%1)-.5)*q*R0*2*math.pi/12;big=(tk<1.5)&(q>.66)&(q<.80);small=(np.abs(((an/(2*math.pi)*60+.5)%1)-.5)*q*R0*2*math.pi/60<.55)&(q>.74)&(q<.80);inner=np.abs(q-.58)<.55/R0*1.6;ln=(crack<.55)&(q>.16);A=mixc('1c2450','30407c',np.clip(1-q,0,1));A=np.where(ln[...,None],C('0a0e24'),A);E=np.zeros(A.shape,np.float32);E[big|small]=CY*.95;E[inner]=CY*.5;E[ln]=0;g.put(r.sub(face),A,(dx/R0*.3,dy/R0*.3-.1,.9),z,1,fog,emis=E+C('18305c')*.45,line=1.)
    u=(q-.92)/.08;g.put(r.sub(rim),mixc('b8c4e4','5a6898',np.clip((n-.35)*1.8,0,1)),(np.sin(an)*u*.9,-np.cos(an)*u*.9-.1,.6),z+4,1-.4*(np.abs(((an/(2*math.pi)*24)%1)-.5)>.46),fog,line=1.2)
    for a,L,w in((-math.radians(5),.52,3.),(-math.radians(30),.74,2.)):t=tube(g,[(x-math.sin(a)*R0*.10,y+math.cos(a)*R0*.10,w),(x+math.sin(a)*R0*L,y-math.cos(a)*R0*L,w*.45)],1);g.put(t[0],'f4f8ff',round_n(t[2],t[3],t[4]),z+6,1,fog,line=1.1,emis=C('8ac8ff')*.35)
    b=g.box(x-5,y-5,x+5,y+5);d=np.hypot(b.X-x,b.Y-y);g.put(b.sub(d<4.2),'ffd070',((b.X-x)/4,(b.Y-y)/4-.2,.6),z+8,1,fog,line=1.)
    D=np.random.default_rng(6)      # 떨어져 나가다 멈춘 조각
    for i in range(15):
        a=D.uniform(.5,1.6);k=D.uniform(1.,1.75);cx,cy=x+math.sin(a)*R0*k,y-math.cos(a)*R0*k+k*8;s=D.uniform(2.5,9)*(2.1-k);o=D.uniform(0,6);p=[(cx+math.cos(o+j*2*math.pi/5)*s*D.uniform(.5,1.1),cy+math.sin(o+j*2*math.pi/5)*s*D.uniform(.5,1.1)) for j in range(5)];r=g.poly(p);g.put(r,'8a98c8' if i%3 else '30407c',(D.uniform(-.5,.5),D.uniform(-.6,.2),.7),z+5,1,fog,line=1.,emis=None if i%3 else CY*.28)
    g.lit.append((x,y,None,CY*.35,R0*1.6))
def far(g,on=None):
    R=np.random.default_rng(12)
    for i in range(26):x=-10+i*22+R.uniform(-6,6);tower(g,x,R.uniform(15,26),R.uniform(40,120)*(1+.35*math.sin(i*.9)),-3000-i%4*20,800+i,.58,HZ,'46508a',.22,0,.22,win=(3.4,4.2))
    for x,w,h,z,sd,br,tp in((96,40,214,-900,31,0,'mast'),(150,34,150,-860,32,.10,None),(206,38,182,-880,33,0,'tank'),(262,30,118,-840,34,0,None),(306,34,164,-870,35,.14,None),(362,30,104,-850,36,0,'mast'),(536,46,206,-890,37,0,'mast'),(42,40,168,-870,38,0,None)):tower(g,x,w,h,z,sd,.30,HZ,'40508c',.28,(0,.05,0,0,-.06,0,0,0)[(sd-31)%8],.34,br,top=tp,win=(4.4,5.4))
    for x,w,h,z,sd,ln,br,tp in((128,34,112,-400,41,.06,0,'tank'),(228,32,92,-420,42,-.10,.16,None),(330,40,72,-380,43,.0,0,None),(520,44,142,-360,44,-.07,0,'tank')):tower(g,x,w,h,z,sd,.12,HZ,'4a5686',.30,ln,.40,br,top=tp)
    sign(g,112,HZ-98,13,54,-390,MG,('fish','wave','fish'),.06);sign(g,238,HZ-66,11,36,-410,GN,('anchor','clock'),.06);sign(g,530,HZ-118,14,62,-350,CY,('clock','bolt','fish'),.05);sign(g,322,HZ-58,26,15,-370,YL,('fish',),.06);sign(g,92,HZ-176,12,46,-880,CY,('bolt','wave'),.22);sign(g,212,HZ-150,11,40,-870,VI,('clock','fish'),.22)
    # 공중 철길과 멈춰 선 열차
    for x in range(20,560,62):tower_=tube(g,[(x,HZ+1,2.),(x,HZ-50,1.7)],1);g.put(tower_[0],'5a668c',round_n(tower_[2],tower_[3],tower_[4]),-300,1,.14,line=.7)
    r=g.box(-1,HZ-55,352,HZ-49);g.put(r,C('6a779e')*(.85+.2*fbm(r.X,r.Y,7,3,91,2))[...,None],(0,-.3,.8),-298,1-.4*((r.X%12)<1),.12,line=1.);glowline(g,[(-1,HZ-50),(352,HZ-50)],.7,-297,CY,.10)
    for i in range(3):
        x0=262-i*44;r=g.box(x0,HZ-71,x0+41,HZ-55);v=(r.Y-HZ+71)/16;wn=(v>.22)&(v<.56)&(((r.X-x0)%8)>1.6);A=np.where(wn[...,None],C('ffe0a0'),np.where(((v>.66)&(v<.76))[...,None],C('ff5ab0'),C('d8def0')));nose=(i==0)&((r.X-x0-41)*.9+ (1-v)*9>-.5);g.put(r.sub(~nose),A,(0,(v-.4)*.9,.7),-296,1,.08,line=1.,emis=np.where(wn[...,None],C('ffc860')*.85,np.where(((v>.66)&(v<.76))[...,None],MG*.6,0)))
    broken_clock(g,372,420,88,-1900,.05)
    # 등대 섬: 등대만은 그대로 남아 네온 띠를 둘렀다
    for i,(x,rx,ry,zz) in enumerate(((452,52,26,-30),(414,30,17,-24),(494,36,20,-22),(384,18,10,-16),(436,24,14,-12),(474,28,13,-10),(508,18,9,-6),(404,14,8,-4))):rock(g,x,HZ-ry*.26,rx,ry,60+i,zz,fog=.06,line=.7,floor=HZ,wet=HZ-2,moss=.12,mossc=('1a5a5a','4ac0a0'),**K)
    lighthouse(g,452,HZ-22,.17,118,-34,.05,True);T=lambda u,v:(452+u*math.cos(.17)+v*math.sin(.17),HZ-22-v*math.cos(.17)+u*math.sin(.17))
    for v in(34,68,102):hw=17-6*v/118+.8;glowline(g,[T(hw*math.sin(a),v+math.cos(a)*-2.2) for a in np.linspace(-1.5,1.5,13)],.9,-18,CY if v!=68 else MG,.03,.4)
    for x,y,s,sd,n,z in ((500,HZ-9,18,71,5,-16),(394,HZ-5,13,72,4,-14),(426,HZ-4,10,74,4,-5)):cluster(g,x,y,s,z,sd,n,.05,.62,'nm')
def under(s,on):
    g=s.u;f=.0
    # 물에 잠긴 건물들이 양쪽에서 벽처럼 솟아 있다
    for x,w,h,z,sd,fo,ln,br in((96,58,300,-40,61,.58,.02,0),(446,60,330,-42,62,.58,-.02,0),(52,62,452,-20,63,.34,.03,.05),(494,64,420,-22,64,.34,-.03,.06),(4,64,560,0,65,.12,0,0),(538,66,520,0,66,.12,0,0),(66,54,196,10,67,.08,.08,.14),(474,56,214,10,68,.08,-.07,.10)):tower(g,x,w,h,z,sd,fo,1296,'4a5a86',.26 if x<270 else -.26,ln,.30 if fo<.5 else .22,br,win=(7.,8.4))
    sign(g,44,842,17,84,30,MG,('fish','clock','fish'),.10);sign(g,497,900,16,76,30,CY,('anchor','bolt','wave'),.10);sign(g,66,1118,26,17,34,YL,('fish',),.05);sign(g,468,1104,15,54,34,GN,('clock','fish'),.05);sign(g,92,1030,12,40,-15,VI,('bolt','wave'),.38);sign(g,446,1010,12,40,-15,MG,('wave','fish'),.44)
    for i,(a,b,sg,z,fo) in enumerate((((70,800),(0,760),0,4,.2),((30,980),(150,1196),40,-10,.4),((520,760),(470,960),60,8,.2),((508,1060),(392,1216),34,12,.14),((40,1140),(190,1262),30,40,.06))):q=[(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t+sg*4*t*(1-t),1.5) for t in np.linspace(0,1,14)];t=tube(g,q,2);g.put(t[0],C('2a3050')*(1+.5*((t[1]%9)<1.4))[...,None],round_n(t[2],t[3],t[4]),z,1,fo,line=.8)
    r=g.box(-1,1196,541,H);t=1250-8*(fbm(r.X,r.X*0,60,1,95,3)-.5)*2-14*sm(150,-10,r.X)-16*sm(400,550,r.X);d=r.Y-t;tl=wor(r.X,r.Y*2.2,34,34,97,.8);N=((h01(tl[2],1)-.5)*.5,-.80+(h01(tl[2],2)-.5)*.4,.62);A=mixc('6a7aa8','2a3458',np.clip(h01(tl[2],3)*.6+(fbm(r.X,r.Y,14,6,98,3)-.5)*1.,0,1));g.put(r.sub(d>0),A,N,16,1-.6*(tl[1]*34<1.),.06+.36*sm(40,0,d))
    gy=(np.abs(((r.Y-1300+ (r.X-270)*.0)/1.)%999)<.0)
    # 같은 자리에 누워 있던 뼈가 이번에는 쇠다: 강철 등뼈, 빛나는 마디, 꺼지지 않은 눈
    fo=.06;st=dict(alb='c8d4ec',dark='5a6a98')
    for i in range(7):x=284+i*25;h=[74,100,116,116,104,82,54][i];bone(g,[(x+14,1256,3.4),(x+6,1256-h*.40,3.6),(x+12,1256-h*.72,3.),(x+28,1256-h*.86,1.8)],18,220+i,fo+.24,**st);bone(g,[(x,1270,4.6),(x-11,1270-h*.45,5.),(x-5,1270-h*.82,4.2),(x+15,1270-h,2.9),(x+27,1270-h*.96,1.6)],28-i*.2,200+i,fo,**st);glowline(g,[(x-12.5,1270-h*.38),(x-12.5,1270-h*.56)],1.1,34,CY,fo,.18)
    for i in range(13):
        x=262+i*16.5;y=1268+3*math.sin(i*.9);q=g.box(x-9,y-10,x+9,y+10);m=(np.abs(q.X-x)<7.)&(np.abs(q.Y-y)<7.6-np.abs(q.X-x)*.35);g.put(q.sub(m),mixc('d4def4','7a8ab8',np.clip(np.abs(q.X-x)/8,0,1)),((q.X-x)/9,(q.Y-y)/9-.2,.7),32,1,fo,line=1.);q=g.box(x+6.4,y-4,x+10.2,y+4);g.put(q,MG if i%3==0 else CY,(0,0,1),31,1,fo,emis=(MG if i%3==0 else CY)*.9)
    bone(g,[(140,1312,6),(186,1318,7.5),(230,1306,7.5),(258,1284,6)],27,252,fo,**st);[g.put(g.poly([(150+i*9,1311),(156+i*9,1311),(153+i*9,1299)]),'f0f6ff',(.2,-.1,.9),28,1,fo,line=1.) for i in range(9)]
    sk=g.poly(spline([(134,1284),(138,1262),(156,1246),(188,1228),(220,1216),(246,1218),(262,1234),(266,1256),(254,1272),(228,1274),(206,1282),(180,1290),(150,1294)],8,True));u,w=(sk.X-206)/64,(sk.Y-1252)/38;pl=wor(sk.X,sk.Y,26,24,253,.8);A=mixc('dce6fa','8898c4',np.clip((h01(pl[2],2)-.5)*.5+.35+np.clip(w,0,1)*.4,0,1));g.put(sk,A,(u*.7+(h01(pl[2],4)-.5)*.3,w*.8-.15,.7),30,1-.65*(pl[1]*24<1.1),fo,line=1.3)
    for x,y,a,b,e in((230,1242,14,13,1),(168,1260,6,4,0)):q=g.box(x-a-1,y-b-1,x+a+1,y+b+1);dq=np.hypot((q.X-x)/a,(q.Y-y)/b);g.put(q.sub(dq<1),'0a0e20',(0,0,1),31,.5,fo,emis=None if not e else np.where((np.abs(dq-.62)<.10)[...,None],MG,np.where((dq<.34)[...,None],C('ffd0f0'),0)),line=1.,zt=40)
    g.lit.append((230,1242,42,MG*.8,56))
    for i in range(12):x=142+i*8.4;y=1293-i*1.5;g.put(g.poly([(x,y-2),(x+6,y-3),(x+3,y+10-(i%3)*2)]),'f4f8ff',(.2,.1,.9),33,1,fo,line=1.)
    for x,y,q,sd in((86,1290,17,1),(112,1304,10,2),(440,1302,14,3),(408,1310,8,4)):      # 굴러떨어진 톱니
        b=g.box(x-q*1.3,y-q*1.3,x+q*1.3,y+q*1.3);dd=np.hypot(b.X-x,(b.Y-y)*1.12);an=np.arctan2(b.Y-y,b.X-x);rr=q*(1+.15*np.sign(np.sin(an*10)));m=(dd<rr)&(dd>q*.34);g.put(b.sub(m),mixc('c08a4a','6a4428',np.clip((fbm(b.X,b.Y,5,5,710+sd,3)-.3)*1.5,0,1)),((b.X-x)/q*.4,(b.Y-y)/q*.4-.2,.8),42,1-.5*(np.abs(dd-q*.62)<.7),.04,line=1.2)
    for x,y,s_,sd,n,z,fo_ in ((26,1292,20,301,5,44,.05),(514,1284,26,306,6,44,.05),(380,1292,13,309,4,44,.05)):cluster(g,x,y,s_,z,sd,n,fo_,.55,'nm')
def make():
    s=Scene(HZ,WL,W,H);far(s.g);under(s,1);f=Scene(HZ,WL,W,H);far(f.g);return [(s,f)]
TIMES=[D_(env=Env((.42,-.62,.60),(.62,.64,1.02),(.30,.32,.74),(.40,.18,.42),'2a2c6c',steps=(.08,.32,.60,.86),rim='a0e0ff',rim_a=.45),fog2='8a3c9c',sky=[(0,'070a22'),(180,'12184a'),(350,'2e2474'),(470,'74308c'),(546,'d0509c')],haze=('ff70b8',.35,546,40),water=D_(stops=[(0,'5a3a90'),(.28,'26266c'),(1,'10143c')],refl=(.80,.36),spark='a0e8ff',sunx=372,sunc='a0e8ff',edge='80e0ff'),deep=[(WL,'2c3a88'),(760,'1e2866'),(950,'161c4e'),(1180,'0f1238'),(H,'0a0c28')],uenv=Env((.25,-.9,.35),(.58,.66,.98),(.26,.32,.70),(.30,.16,.36),'161c4e',rim='80e8ff',rim_a=.4),line='80e0ff',star=.8,star_top=230)]
if __name__=='__main__':
    sky,land=export(sys.modules['__main__'],(0,),int(os.environ.get('K','220')))[0];common.png(merge(sky,land),sys.argv[1]);print(land.shape)
