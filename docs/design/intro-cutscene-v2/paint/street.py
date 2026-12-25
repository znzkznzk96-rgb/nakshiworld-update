# 4컷 고양이가 걸어오는 마을 길(옆으로 흐르는 긴 그림)과 맨 앞 풀 띠. python3 street.py
from shore import *
SW=560
ND=Env((.20,-.84,.50),(.30,.38,.66),(.13,.18,.38),(.08,.10,.20),'0e2050',rim='a8c4f0',rim_a=.40)
def barrel(g,x,y,w,h,z,seed,alb='8a5a3a'):
    r=g.box(x-w,y-h-3,x+w,y+3);v=(y-r.Y)/h;hw=w/2*(1+.16*np.sin(np.clip(v,0,1)*math.pi));u=(r.X-x)/hw;m=(np.abs(u)<1)&(v>-.05*np.sqrt(np.clip(1-u*u,0,1)))&(v<1);k=np.arcsin(np.clip(u,-1,1))*w/2/2.6;A=C(alb)*(.80+.30*h01(np.floor(k)+seed,1))[...,None];A=np.where(((k%1)<.16)[...,None],A*.55,A);b=(np.abs(v-.18)<.045)|(np.abs(v-.80)<.045);A=np.where(b[...,None],C('6a6a7c'),A);g.put(r.sub(m),A,(u*.95,-.05,np.sqrt(np.clip(1-u*u,0,1))+.1),z,1,line=1.);d=np.hypot((r.X-x)/(w*.5),(r.Y-y+h)/(w*.17));g.put(r.sub(d<1),mixc('5a3c2a','2a3a5c',(d<.80)*1.),(0,-.9,.4),z+1,1,line=.8)
def cabin(g,x,y,w,d,h,rh,z,seed,roofc,woodc,left=True,sign=None,winx=(.20,.80),doorx=.5):
    """통나무 널집. x,y=앞벽 왼쪽 아래"""
    s=1 if left else -1;P=lambda a,b,c:np.array([x+a-s*b*d,y-c-b*d*.26]);nf=(.22*s,-.02,.97);ns=(-.88*s,-.02,.46);e0=0 if left else w;q=np.random.default_rng(seed)
    side=[P(e0,0,0),P(e0,1,0),P(e0,1,h),P(e0,.5,h+rh-1),P(e0,0,h)];r=g.poly(side);v=(y-(r.X-P(e0,0,0)[0])/(-s*d)*d*.26-r.Y);A=C(woodc)*.80*(.86+.22*h01(np.floor(v/6.2)+seed,2))[...,None]*(.86+.28*grain(r.X*1.6,v,seed+3))[...,None];A=np.where(((v/6.2)%1<.13)[...,None],A*.5,A);g.put(r,A,ns,z-.5,1,line=1.)
    n=int(h/6.2)+1
    for i in range(n):hh=min(6.2,h-i*6.2);hh>1 and plank(g,P(0,0,min(h,(i+1)*6.2)),(w,0),(0,hh-.35),nf,z,C(woodc)*q.uniform(.86,1.10),seed*7+i,line=.7,wear=.22,lite='c8b4a0')
    for a in (0,w-3.6):plank(g,P(a,0,h),(3.6,0),(0,h),nf,z+1.2,C(woodc)*.78,seed+50+int(a),line=.9,wear=.4,lite='c8b4a0')
    stones(g,P(-1,0,6.5),(w+2,0),(0,7.2),nf,z+2,'7c7a88',seed+3,7.,4.,line=.8,gap=.8);a_,b_=P(e0,0,6.5),P(e0,1,6.5);stones(g,a_,b_-a_,(0,7.2),ns,z+1.4,'7c7a88',seed+4,6.,4.,line=.8,gap=.8)
    for t in winx:
        ww,wh=w*.155,h*.36;O=P(w*t-ww/2,0,h*.42+wh);window(g,O,(ww,0),(0,wh),nf,z+1,seed+int(t*90),0.,'5a3c2c','35548c','ffc864','6a4434','ffb0a0',True,1.5);g.lit.append((O[0]+ww/2,O[1]+wh+10,None,WARM*.9,w*.34))
    dw,dh=w*.17,h*.68;O=P(w*doorx-dw/2,0,dh+3);g.put(quad(g,O-[2.2,2.2],(dw+4.4,0),(0,dh+2.2)),'4a3024',nf,z+2.4,1,line=.9)
    for i in range(4):plank(g,O+[dw*i/4,0],(0,dh),(dw/4-.3,0),nf,z+3,'8a5434',seed+70+i,line=.6,wear=.3)
    g.put(g.box(O[0]+dw*.76,O[1]+dh*.50,O[0]+dw*.76+2.2,O[1]+dh*.50+2.2),'e8c878',(0,-.4,1),z+5,1,line=.8);r=quad(g,O+[dw*.28,dh*.12],(dw*.44,0),(0,dh*.20));a,b=para(r,O+[dw*.28,dh*.12],(dw*.44,0),(0,dh*.20));g.put(r,'000000',nf,z+4,1,emis=(C('ffc864')*np.where(np.abs(a-.5)<.08,.2,1.)[...,None]).astype(np.float32),line=.8)
    for i in range(2):g.put(quad(g,P(w*doorx-dw*.8-i*3,0,3-i*3),(dw*1.6+i*6,0),(0,3.2)),'8a8894',(0,-.4,.9),z+5+i*2,1,line=.9);g.put(quad(g,P(w*doorx-dw*.8-i*3,0,3-i*3)-[0,1.4],(dw*1.6+i*6,0),(0,1.6)),'aaa8b4',(0,-.9,.4),z+5.4+i*2,1,line=.5)
    # 지붕
    ov=8.;eo=ov/d*.55;ed=ov*rh/(d*.5)*.14;a0,a1=-ov,w+ov;R0,R1=P(a0,.5,h+rh),P(a1,.5,h+rh);E0,E1=P(a0,-eo,h-ed),P(a1,-eo,h-ed);nr=(.10*s,-.74,.66);e=a0 if left else a1;G0,G1,G2=P(e,-eo,h-ed),P(e,.5,h+rh),P(e,1+eo,h-ed)
    g.put(g.poly([G1,G2,G2+[0,3.4],G1+[0,4.6]]),C(woodc)*.62,(-.6*s,.2,.7),z+6,.85,line=1.);tiles(g,R0,R1-R0,E0-R0,nr,z+8,roofc,seed+5,5.2,7.,line=.9,lip=.6,round_=.5,worn='8a96b8');g.put(g.poly([E0,E1,E1+[0,3.2],E0+[0,3.2]]),C(woodc)*.7,(.1*s,.15,.95),z+10,.9,line=1.);g.put(g.poly([G0,G1,G1+[0,3.6],G0+[0,3.2]]),C(woodc)*.95,(-.5*s,-.1,.8),z+10.4,1,line=1.);k=quad(g,R0-[0,1.8],R1-R0,(0,3.6));g.put(k,C(roofc)*.9,(0,-.7,.7),z+11,1,line=.9)
    q_=P(w*(.24 if left else .76),.62,h+rh*.66);ch=rh*.70+7;stones(g,q_-[0,ch],(9.5,0),(0,ch),nf,z+7,'8a7a78',seed+6,5.4,3.2,line=.8,gap=.7);g.put(quad(g,q_-[1.4,ch+3],(12.4,0),(0,3.4)),'a09aa0',(0,-.5,.8),z+9,1,line=1.)
    if sign:
        O=P(w*doorx-19,0,dh+16.5);plank(g,O,(38,0),(0,13),nf,z+15,'4a3022',seed+90,line=1.,wear=.5,lite='c89a5a');[g.put(g.box(O[0]+a-.5,O[1]-5,O[0]+a+.5,O[1]+1),'8a8a98',(0,0,1),z+15.5,1,line=.6) for a in (6,32)];text(g,sign,round(O[0])+3,round(O[1]),'ffe0a0',1.,12,lit=.95)
    return q_-[-4.7,ch+3]
def street():
    g=G(SW,640);r=g.box(0,440,SW,640);X,Y=r.X,r.Y;top=462+3*(fbm(X,X*0,30,1,3,2)-.5)*2;f=fbm(X,Y,6,2.6,5,3);A=mixc('3c5a44','5c7c4e',sm(.35,.7,fbm(X,Y,40,16,6,3)))*(.80+.36*f)[...,None]
    e1=503+5*(fbm(X,X*0,22,1,7,3)-.5)*2;e2=584+6*(fbm(X,X*0,26,1,8,3)-.5)*2;pa=(Y>e1)&(Y<e2);n=fbm(X,Y,26,7,9,4);D=mixc('94744c','6a5236',sm(.35,.68,n))*(.86+.26*fbm(X,Y,2.4,1.2,10,2))[...,None];rut=np.exp(-((Y-532-3*np.sin(X/40))/5)**2)+np.exp(-((Y-560-3*np.sin(X/47+1))/6)**2);D=D*(1-.22*rut)[...,None]*(1-.35*np.exp(-np.minimum(np.abs(Y-e1),np.abs(e2-Y))/7.))[...,None];pb=wor(X,Y*1.9,9,9,11);D=np.where(((pb[0]<.18)&(pb[2]>.86))[...,None],mixc('8e8078','6e6460',pb[2]),D);A=np.where(pa[...,None],D,A);g.put(r.sub(Y>top),A,((f-.5)*.5,-.70,.66),0,1,line=.8)
    q=np.random.default_rng(5)
    for y0,y1,n_,h_ in ((464,502,900,(3,8)),(583,640,900,(5,13))):
        xs=q.uniform(0,SW,n_);ys=q.uniform(y0,y1,n_);m=~((ys>np.interp(xs,X[0],e1[0]))&(ys<np.interp(xs,X[0],e2[0])));grass(g,xs[m],ys[m],3+(ys[m]-460)*.06,int(q.integers(999)),h_,('2f5640','8cae66'),1.3,0.,.3,.9)
    for x in (18,196,232,470,520,300,268):h=q.uniform(120,190);conifer(g,x,466,h,h*.36,int(x),-60+q.uniform(0,5),('173c42','2a5c56','5a8a6c'),fog=.10)
    sm_=[cabin(g,42,470,122,34,54,50,8,3,'8a4a3a','8a6246',True,None,(.17,.83)),cabin(g,322,472,132,34,56,52,9,8,'74707c','7c5a48',False,'어시장',(.17,.83))]
    # 마당 물건들
    barrel(g,186,488,17,24,20,1);barrel(g,203,492,15,21,22,5,'7a5640');crate(g,472,494,22,8,16,20,3,'9a6a44');crate(g,476,478,18,7,14,19,4,'8a5e40');barrel(g,312,494,16,23,21,9)
    for i,(a,b,c) in enumerate((((178,486),(166,398),'8a6a3c'),((172,488),(182,392),'6a7a8a'))):body(g,[(*a,1.2,0,*b,.6,0)],24+i,c,1.,line=.9)
    # 생선 말리는 줄
    for x in (222,296):log(g,x,434,x,484,2.4,14,int(x),'7a5a42',line=.9)
    rope(g,[(222,440),(296,440)],.7,16,'c8b490',sag=5.)
    for i in range(7):
        x=230+i*9.6;y=441+5*4*((x-222)/74)*(1-(x-222)/74);r=g.box(x-4,y,x+4,y+22);u,v=(r.X-x)/3.1,(r.Y-y-9)/8.;b=u*u/(1-np.clip(v*.35,-.5,.5))+v*v;t=(np.abs(r.X-x)<(r.Y-y-15.5)*.62)&(r.Y>y+15.5)&(r.Y<y+20.5);A=mixc('9fb4cc','5e7698',sm(-.6,.8,u+.2));g.put(r.sub((b<1)|t),A,(u*.7,v*.2-.1,.7),18+i*.1,1,line=1.);g.put(r.sub(np.hypot(r.X-x-.6,r.Y-y-4.2)<.8),'101828',(0,0,1),19,1)
    # 울타리와 등불
    for x0,x1 in ((-6,40),(172,320),(462,566)):
        for yy in (482,490):
            if x0==172 and yy==482:continue
            log(g,x0,yy,x1,yy+1,1.5,16,int(x0+yy)+9,'7a5e4a',line=.8,cap=False)
        for x in np.arange(x0+5,x1,21):log(g,x,474,x,499,2.2,18,int(x)+3,'7a5e4a',line=.9)
    L=[biglamp(g,x,506,78,12,30,1.0,92) for x in (14,214,302,478)]
    for x,y in L:g.lit.append((x+4,532,None,WARM*1.9,88))
    for i in range(90):
        x,y=q.uniform(0,SW),q.choice([q.uniform(470,500),q.uniform(590,636)]);s=np.interp(y,[470,640],[.8,1.6]);c=('e8ecff','ffd8a0','c8b0ff','ffb8c8')[i%4];yy=y-6.5*s;grass(g,np.full(3,x)+q.uniform(-1,1,3),np.full(3,y),np.full(3,12.+(y-460)*.06),i,(4*s,7*s),('3c6a46','8cae66'),1.,0.,.3,.6);dabs(g,np.array([[x+math.cos(a)*1.3*s,yy+math.sin(a)*1.1*s,1.1*s,.9*s,a,0,-.4,.9,*C(c),22+(y-460)*.06,1,0,.5,.5,.3] for a in np.arange(5)*1.256]))
    im=shade(g,ND,jitter=.06,shadow_len=20,ka=.72);return out(im,g.Z>-9e5,150,Z=g.Z,step=4,a=.5,dk=.45),sm_,L
def front(w=720,h=150):
    """맨 앞을 스쳐 지나가는 어두운 풀과 갈대"""
    g=G(w,h);q=np.random.default_rng(6);n=1500;xs=q.uniform(0,w,n);d=fbm(xs[None].astype(np.float32),xs[None].astype(np.float32)*0,60,1,3,2)[0];grass(g,xs,np.full(n,h+4.),q.uniform(0,9,n),4,(18,46),('12283a','2c5450'),2.4,0.,.2,.9)
    for x0 in (60,250,470,640):reeds(g,x0,x0+46,h+4,10,int(x0),20,(60,128),cols=('1a3440','3a6458'))
    im=shade(g,NF,jitter=.05,shadow_len=10,ka=.62)*.60;return out(im,g.Z>-9e5,28,Z=g.Z,step=5,a=.4,dk=.55)
if __name__=='__main__':
    a,sm_,L=street();write(a,'cut4/img/street.png');f=front();write(f,'cut4/img/front.png');print([tuple(np.round(p).astype(int)) for p in sm_],[tuple(np.round(p).astype(int)) for p in L])
    b=Image.open(OUT/'cut4/img/far_a.png').convert('RGBA');c=Image.new('RGBA',(SW,640),(14,36,88,255));c.alpha_composite(b,(0,0));c.alpha_composite(b.crop((0,0,200,300)),(360,0));c.alpha_composite(Image.fromarray(a));c.alpha_composite(Image.fromarray(f),(0,490),(0,0,560,150));c.resize((1120,1280),0).save('/tmp/z/street.png')
