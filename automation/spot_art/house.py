# 집·지붕·창문·나무판 같은 만든 물건
from gb import *
from nature import *
def para(r,O,U,V):
    """네모꼴 안 좌표 (a, b). O=원점, U·V=두 변"""
    O,U,V=map(lambda q:np.asarray(q,float),(O,U,V));D=U[0]*V[1]-U[1]*V[0];x,y=r.X-O[0],r.Y-O[1];return (x*V[1]-y*V[0])/D,(U[0]*y-U[1]*x)/D
def quad(g,O,U,V):
    O,U,V=map(lambda q:np.asarray(q,float),(O,U,V));return g.poly([O,O+U,O+U+V,O+V])
def tiles(g,O,U,V,n,z,alb,seed,row=2.4,col=2.8,fog=0.,line=.5,lip=.4,round_=.5,worn=None):
    """기와·널지붕: 윗변 O→O+U, 내려가는 방향 V"""
    r=quad(g,O,U,V)
    if r is None:return
    a,b=para(r,O,U,V);lu,lv=math.hypot(*U),math.hypot(*V);nr=max(2,round(lv/row));rr=np.clip(b,0,.9999)*nr;ri=np.floor(rr);rf=rr-ri;cc=a*lu/col+(ri%2)*.5+seed*.37;ci=np.floor(cc);cf=cc-ci;k=h01(ci*7.13+ri*3.77+seed,1);base=C(alb);A=np.clip(base*(.80+.36*k+.10*(fbm(r.X,r.Y,9,7,seed+3,2)-.5)*2)[...,None],0,1)
    if worn is not None:t=(fbm(r.X,r.Y,7,5,seed+5,3)>.60)*(h01(ci*3.1+ri*5.3,2)>.35);A=np.where(t[...,None],A*.55+C(worn)*.45,A)
    oc=1-.42*(rf>1-.9/row)-.18*(np.abs(cf-.5)>.5-.32/col);N=(n[0]+(cf-.5)*round_*1.3,n[1]+(rf-.62)*lip*1.2,n[2]);g.put(r,A,N,z+rf*.7,oc,fog,line=line)
def wall(g,p,n,z,alb,seed,fog=0.,line=.5,base_y=None,grime='8a8f6a',stain=.5,brick=None):
    """회벽: 얼룩, 아래쪽 이끼와 흙때, 벽돌이 드러난 자리"""
    r=g.poly(p)
    if r is None:return
    a=C(alb)*(.94+.10*(fbm(r.X,r.Y,8,10,seed,3)))[...,None];k=sm(.55,.72,fbm(r.X,r.Y,2.2,9,seed+4,2))*.16*stain;a=a*(1-k)[...,None]
    if base_y is not None:t=sm(5.5,.0,base_y-r.Y+(fbm(r.X,r.Y,3,3,seed+7,2)-.5)*5)*.55*stain;a=a*(1-t)[...,None]+C(grime)*t[...,None]
    if brick:
        rr=r.Y/1.7;ri=np.floor(rr);cc=r.X/3.4+(ri%2)*.5;t=(fbm(r.X,r.Y,6,4.5,seed+9,2)>.66);b=C(brick)*(.8+.4*h01(np.floor(cc)*3.3+ri*7.7,1))[...,None]*(1-.35*((rr-ri>.72)|(cc%1>.86)))[...,None];a=np.where(t[...,None],b,a)
    g.put(r,a,n,z,1.,fog,line=line)
def window(g,O,U,V,n,z,seed,fog=0.,frame='f3efe2',glass='35548c',lit=None,shutter=None,box=None,cross=True,fw=.7,sill=True):
    """창문: 테두리, 유리(비스듬한 비침), 창살, 창턱, 덧문, 꽃 화분"""
    O,U,V=map(lambda q:np.asarray(q,float),(O,U,V));lu,lv=np.hypot(*U),np.hypot(*V);u,v=U/lu,V/lv
    if shutter:
        for q in (O-u*(lu*.46+.3),O+U+u*.3):
            r=quad(g,q,u*lu*.46,V);a,b=para(r,q,u*lu*.46,V);k=(b*lv/1.15)%1;g.put(r,C(shutter)*(1-.22*(k>.6))[...,None],(n[0],n[1]-.25+.5*k,n[2]),z+.9,1-.3*((a<.12)|(a>.88)),fog,line=.4)
    q=O-(u+v)*fw;r=quad(g,q,U+u*2*fw,V+v*2*fw);g.put(r,frame,n,z+.9,1,fog,line=.35);r=quad(g,O,U,V)
    if r is None:return
    a,b=para(r,O,U,V);x,y=a*lu,b*lv;gl=C(glass)*(.72+.35*b)[...,None];sh=((x+y*.8)%(lu*1.1+2.)<lu*.30);gl=np.where(sh[...,None],gl*.55+C('bfe0ff')*.45,gl);bar=(np.abs(x-lu/2)<.33)|(np.abs(y-lv*.46)<.33) if cross else np.zeros(x.shape,bool);A=np.where(bar[...,None],C(frame)*.93,gl);em=None
    if lit is not None:em=np.where(bar[...,None],0,C(lit)*(.80+.30*(1-b))[...,None])
    g.put(r,A,(n[0]*.5,n[1]-.1,1),z-.4,np.where(bar,.95,.78+.22*sm(0,.25,b)),fog,emis=em,zt=z+1.2)
    if lit is not None:c=O+U/2+V/2;g.lit.append((c[0],c[1]+lv*.3,z+5,C(lit)*[1.,.72,.42]*.75,lv*2.6))
    if sill:q=O+V+v*fw-u*(fw+.7);r=quad(g,q,U+u*2*(fw+.7),v*1.1);g.put(r,frame,(n[0]*.4,-.6,.7),z+1.9,1,fog,line=.4)
    if box:
        rr=np.random.default_rng(seed);q=O+V+v*(fw-.6);r=quad(g,q-u*.3,U+u*.6,v*1.7);g.put(r,'8a5a38',n,z+2.4,1,fog,line=.4);m=int(lu*2.4);D=np.c_[q[0]+u[0]*lu*rr.random(m)+0*rr.random(m),q[1]+u[1]*lu*rr.random(m)-rr.uniform(-.2,1.6,m),np.full(m,.85),np.full(m,.65),rr.uniform(0,6,m),rr.normal(0,.3,m),np.full(m,-.4),np.full(m,.8),np.where(rr.random(m)[:,None]<.5,C('4f8a34'),C(box))*rr.uniform(.85,1.15,m)[:,None],np.full(m,z+3.),np.ones(m),np.full(m,fog),np.zeros(m),np.full(m,.3),np.full(m,.3)];dabs(g,D)
def stones(g,O,U,V,n,z,alb,seed,sx=3.,sy=1.8,fog=0.,line=.4,gap=.35):
    """돌쌓기"""
    r=quad(g,O,U,V)
    if r is None:return
    a,b=para(r,O,U,V);x,y=a*math.hypot(*U),b*math.hypot(*V);f1,ed,c,_,_,ex,ey=wor(x+(np.floor(y/sy)%2)*sx*.5,y,sx,sy,seed,.55);ed=ed*min(sx,sy);k=1-sm(gap*.4,gap*1.3,ed);A=C(alb)*(.74+.5*h01(c,1))[...,None];g.put(r,A,(n[0]+ex*(ed<.7)*.6,n[1]+ey*(ed<.7)*.6,n[2]),z+.4*(1-k),1-.6*k,fog,line=line)
def house(g,x,y,w,d,h,rh,z,seed=0,wallc='f6efdf',roofc='e87038',left=True,wins=2,door=True,chim=.68,fog=0.,shutter=None,box=None,lit=None,glass='35548c',line=.45,basec='8d8aa0',brick='c8764e',worn='c9a878',trim='fff6e4',row=2.4,ov=1.8,attic=True,porch=False,tall=False):
    """비스듬히 보이는 집. x,y=앞벽 왼쪽(left면 옆벽이 왼쪽) 아래"""
    s=1 if left else -1;f=lambda a,b,c:np.array([x+(a if left else a)-s*b*d,y-c-b*d*.20]);nf=(.26*s,-.02,.96);ns=(-.90*s,-.02,.44);e0=0 if left else w   # 옆벽이 붙는 모서리
    P=lambda a,b,c:np.array([x+a-s*b*d,y-c-b*d*.20])
    # 옆벽
    side=[P(e0,0,0),P(e0,1,0),P(e0,1,h),P(e0,.5,h+rh-.6),P(e0,0,h)];wall(g,side,ns,z-.3,wallc,seed+1,fog,line,y,brick=brick)
    wall(g,[P(0,0,0),P(w,0,0),P(w,0,h),P(0,0,h)],nf,z,wallc,seed+2,fog,line,y,brick=brick)
    stones(g,P(0,0,2.2),(w,0),(0,2.4),nf,z+.7,basec,seed+3,2.9,1.5,fog);q=P(e0,0,2.2);stones(g,q,P(e0,1,2.2)-q,(0,2.4),ns,z+.5,basec,seed+4,2.6,1.5,fog)
    # 창과 문
    wh=min(h*.42,7.5 if not tall else 8.5);ww=wh*.72;n=wins+(1 if door else 0);dk=n//2 if door else -1
    for fl in range(2 if tall else 1):
        cy=h*(.36 if not tall else (.25 if fl==0 else .70))
        for i in range(n):
            cx=w*(i+.5)/n
            if i==dk and fl==0:
                dh=min(h*.68,10.5);dw=dh*.50;O=P(cx-dw/2,0,dh);r=quad(g,O-[.8,.8],(dw+1.6,0),(0,dh+.8));g.put(r,trim,nf,z+.8,1,fog,line=.35);r=quad(g,O,(dw,0),(0,dh));a,b=para(r,O,(dw,0),(0,dh));dc=C(shutter or '7a4a34');pn=((np.abs(a-.5)>.36)|(np.abs(b-.5)>.43)|(np.abs(b-.52)<.04));g.put(r,dc*np.where(pn,1.,.78)[...,None],nf,z+.3,np.where(b<.10,.7,1),fog,zt=z+1);g.put(g.box(O[0]+dw*.76,O[1]+dh*.52,O[0]+dw*.76+.8,O[1]+dh*.52+.9),'ffe08a',(0,-.4,1),z+.8,1,fog)
                q=P(cx-dw/2-1.6,0,1.3);g.put(quad(g,q,(dw+3.2,0),(0,1.5)),basec,(0,-.7,.7),z+2.6,1,fog,line=.4);g.put(quad(g,q+[-.8,1.4],(dw+4.8,0),(0,1.4)),basec,(0,-.5,.8),z+3.6,.9,fog,line=.4);continue
            window(g,P(cx-ww/2,0,cy+wh),(ww,0),(0,wh),nf,z,seed+10+i+fl*7,fog,trim,glass,lit if (i+fl+seed)%3 or lit is None else None,shutter if ww*1.95<w/n else None,box if (i+seed)%2==0 else None)
    if d>9:
        u=P(e0,.34,0)-P(e0,.66,0) if left else P(e0,.66,0)-P(e0,.34,0);o=P(e0,.66 if left else .34,h*.34+wh);window(g,o,u,(0,wh),ns,z-.3,seed+30,fog,trim,glass,lit,None,None,cross=d>14)
        if attic and rh>7:o=P(e0,.60 if left else .40,h+rh*.44);window(g,o,(P(e0,.40,0)-P(e0,.60,0))*s,(0,rh*.26),ns,z-.3,seed+31,fog,trim,glass,lit if seed%2 else None,None,None,cross=False,fw=.5,sill=False)
    # 지붕: 앞쪽 비탈, 옆 박공 테두리
    eo=ov/d*1.15;ed=ov*rh/(d*.5)*.55;a0,a1=-ov,w+ov;R0,R1=P(a0,.5,h+rh),P(a1,.5,h+rh);E0,E1=P(a0,-eo,h-ed),P(a1,-eo,h-ed);nr=(.10*s,-.74,.66)
    e=a0 if left else a1;G0,G1,G2=P(e,-eo,h-ed),P(e,.5,h+rh),P(e,1+eo,h-ed);t=np.array([0,1.5])
    g.put(g.poly([G1,G2,G2+t*1.1,G1+t*1.6]),C(roofc)*.72,(-.6*s,.2,.7),z+1.2,.85,fog,line=line);tiles(g,R0,R1-R0,E0-R0,nr,z+3.2,roofc,seed+5,row,2.8,fog,line,worn=worn)
    g.put(g.poly([E0,E1,E1+[0,1.3],E0+[0,1.3]]),C(roofc)*.62,(.1*s,.15,.95),z+3.4,.9,fog,line=line);g.put(g.poly([G0,G1,G1+t*1.25,G0+t]),trim,(-.5*s,-.1,.8),z+3.6,1,fog,line=line)
    k=np.array([0,1.1]);r=quad(g,R0-k*.9,R1-R0,k*1.7);a,b=para(r,R0-k*.9,R1-R0,k*1.7);cc=a*np.hypot(*(R1-R0))/2.6;g.put(r,C(roofc)*(.92+.2*h01(np.floor(cc),1))[...,None],(0,-.8+.9*b,.7),z+4.4,1-.35*(cc%1>.84),fog,line=line)
    if chim:
        q=P(w*chim,.62,h+rh*.70);cw=max(2.6,w*.075);ch=rh*.62+2.5;sg=-1 if left else 1;stones(g,q-[0,ch],(cw,0),(0,ch),nf,z+2.4,'c08a72',seed+6,1.9,1.2,fog);sd=quad(g,q-[0,ch] if left else q-[-cw,ch],(sg*cw*.5,-cw*.12),(0,ch));g.put(sd,'9a6a60',ns,z+2.3,.8,fog,line=line);g.put(quad(g,q-[cw*.5+.5 if left else .5,ch+1.2],(cw*1.5+1.,0),(0,1.4)),'d8c8b8',(0,-.5,.8),z+3.,1,fog,line=line)
def skirt(g,x0,x1,y,z,seed,fog=0.,cols=('2c6440','6c962e','b6c23e'),flower=None,big=1.,gap=.3):
    """건물 밑을 덮는 풀과 덤불. y는 숫자 또는 x→(y, z) 함수"""
    r=np.random.default_rng(seed);f=y if callable(y) else (lambda q:(np.full(np.shape(q),float(y)),np.full(np.shape(q),float(z))));n=int((x1-x0)*2.6);xs=r.uniform(x0,x1,n);ys,zs=f(xs);grass(g,xs,ys+r.uniform(.2,1.8,n),zs+3+r.uniform(0,2,n),seed+1,(1.6,3.6),(cols[0],cols[2]),1.,fog);x=x0
    while x<x1:
        x+=r.uniform(2,6)
        if r.random()<gap or x>x1:continue
        R=r.uniform(1.7,3.4)*big;yy,zz=f(np.array([x]));crown(g,[(x,yy[0]-R*.45,R,4.),(x+R*.8,yy[0]-R*.25,R*.72,4.6)],int(r.integers(1e6)),zz[0],cols,(1.3,.9),1.,fog,.3)
        if flower and r.random()<.7:m=int(4*big+2);a=r.uniform(0,6.28,m);k=np.sqrt(r.random(m))*R*.9;dabs(g,np.c_[x+np.cos(a)*k,yy[0]-R*.55+np.sin(a)*k*.8,np.full(m,.62),np.full(m,.62),a,np.zeros(m),np.full(m,-.4),np.ones(m),np.tile(C(flower),(m,1)),np.full(m,zz[0]+6),np.ones(m),np.full(m,fog),np.zeros(m),np.full(m,.4),np.zeros(m)])
