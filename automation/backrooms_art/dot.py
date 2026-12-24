# 사용: python3 dot.py ../../game/art/bg
import numpy as np, sys
from PIL import Image
import room as R
P=4      # 도트 하나의 크기(그림 폭 804 기준)
W,H=804//P,1118//P; HB=1960//P-H
k=P/2.; cx,cy,f=R.cx/k,R.cy/k,R.f/k
hx=lambda s:np.array([int(s[i:i+2],16) for i in (0,2,4)])/255.
RAMP={1:'141c2b 1d2b3d 2a3f52 3a5a6b 4f7d88 78a9ab b3dccb',2:'141c2b 1f3042 2f4759 446273 5f8490 86adad b9d8cb',4:'161d2c 24344a 364f63 4e7080 6d95a0 98bfbd cfe8d8',
 5:'111826 1a2738 263b4d 365365 4d7483 74a3a8 a8d4c8',6:'2a1620 47232a 6e3530 98503a c07849 e0a566 f6d592',7:'1d2433 2f3a4c 495768 687a86 8c9ea3 b4c3bf dbe6d8',8:'10151f 18202d 232e3e 324052 465a69 627b86 8aa5a8',
 'Y':'3a2412 6b4014 a5661a d8921f f4bd35 ffdd6a fff2ae','K':'0c0f17 12161f 1b202b 272d3a 363e4c 4a5462 667382'}
RAMP={a:np.stack([hx(x) for x in b.split()]) for a,b in RAMP.items()}
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.47
def bay(h,w):return np.tile(B4,(h//4+1,w//4+1))[:h,:w]
def lum(ox,oy,oz,dx,dy,dz):
    t,mat,nx,ny,nz=R.trace(ox,oy,oz,dx,dy,dz);x=ox+t*dx;y=oy+t*dy;z=oz+t*dz
    L=np.zeros(x.shape);warm=np.zeros(x.shape)
    for i,(lx,lz) in enumerate(R.LIGHTS):
        if i in R.OFF:continue
        ex,ey,ez=lx-x,R.CE+.34-y,lz-z;d2=ex*ex+ey*ey+ez*ez+.18;c=np.clip((ex*nx+ey*ny+ez*nz)/np.sqrt(d2),0,1)*.85+.15;L+=1.25*c/d2
    ex,ey,ez=-x,-.2-y,R.ZB-.5-z;d2=ex*ex+ey*ey+ez*ez+.5;warm=(1.2 if DIM else 3.4)*(np.clip((ex*nx+ey*ny+ez*nz)/np.sqrt(d2),0,1)*.8+.2)/d2
    u=np.where(np.abs(nx)>.5,z,x);v=np.where(np.abs(ny)>.5,z,y);n=R.noise(u,v,3,1)*.6+R.noise(u,v,9,2)*.4
    return t,mat,x,y,z,u,v,nx,ny,nz,L,warm,n
DIM=False   # 문이 닫힌 그림을 뽑을 때 True
def paint(ox,oy,oz,dx,dy,dz,dith,detail=True):
    t,mat,x,y,z,u,v,nx,ny,nz,L,warm,n=lum(ox,oy,oz,dx,dy,dz)
    s=np.clip((L+warm*.35+.05)/(1+.35*(L+warm*.35)),0,None);s=np.clip(s*1.5,0,1)**.62*6.3-.35
    s+=(n-.5)*1.15-np.clip(t-4,0,20)*.05
    s+=np.where(np.abs(nx)>.5,-.55,0)
    lv=np.clip(np.floor(s+.5+dith*.55),0,6).astype(int)
    if detail:
        seam=((np.abs((u*.8)%1-.5)>.485)|(np.abs((v*1.1+.2)%1-.5)>.482))&np.isin(mat,(2,3,1))&(t<9);lv=np.where(seam,np.maximum(lv-2,0),lv)
        crack=np.isin(mat,(1,2,4))&(np.abs(R.noise(u,v,1.7,9)-.5)<.012)&(R.noise(u,v,.9,11)>.52)&(t<7);lv=np.where(crack,np.maximum(lv-2,0),lv)
        chip=np.isin(mat,(2,4))&(R.noise(u,v,7,21)>.86);lv=np.where(chip,np.maximum(lv-1,0),lv)
        drip=np.isin(mat,(2,4,5))&(R.noise(u*9,np.zeros_like(u),1,31)>.80)&(y<R.CE+.35+.9*R.noise(u*9,u*0+3,1,33));lv=np.where(drip,np.maximum(lv-1,0),lv)
        wet=np.isin(mat,(2,3,4))&(y>.22+.18*n);lv=np.where(wet,np.maximum(lv-1,0),lv)
    c=np.zeros(x.shape+(3,))
    for m in (1,2,3,4,5,6,7,8):
        o=mat==m;c[o]=RAMP[2 if m==3 else m][lv[o]]
    def put(o,name,add=0):
        q=np.clip(lv[o]+add,0,6);c[o]=RAMP[name][q]
    put((mat==4)&(y>-.42)&(y<.05),'Y',0);st=(mat==4)&(y>.05)&(y<.34);dg=((u*3.2+y*3.2)%1)<.5;put(st&dg,'Y',0);put(st&~dg,'K')
    put((mat==2)&(y>-.12)&(y<.06),'Y',-1)
    lt=mat==7;put(lt&((z<R.LEDGE[4]+.05)|(x>R.LEDGE[1]-.05)),'Y',1);lf=mat==8;d2=((u*5+y*5)%1)<.5;put(lf&(y<.50)&d2,'Y',1);put(lf&(y<.50)&~d2,'K')
    mos=np.isin(mat,(4,8,2,3))&(y>.5+.1*n);c[mos]=hx('1d4a45')
    door=(mat==3)&(x>R.DX0)&(x<R.DX1)&(y>R.DY0);fr=(mat==3)&(x>R.DX0-.16)&(x<R.DX1+.16)&(y>R.DY0-.16)&~door
    g=1-np.abs(x)/.62;c[fr]=hx('7a4a17');c[door]=hx('ffd24d');c[door&(g>.28)]=hx('ffe98f');c[door&(g>.6)]=hx('fff9d6')
    if DIM:c[door]=hx('5b4520');c[door&(np.abs(np.abs(x)-.3)<.12)]=hx('70562a');c[door&(np.abs(x)<.03)]=hx('2a1d0e')
    for i,(lx,lz) in enumerate(R.LIGHTS):
        o2=(mat==1)&(np.abs(x-lx)<.235)&(np.abs(z-lz)<.80);c[o2]=hx('2a3a4a');o=(mat==1)&(np.abs(x-lx)<.17)&(np.abs(z-lz)<.72)
        c[o]=hx('eafff0') if i not in R.OFF else hx('53677a')
        if i not in R.OFF:
            e=o&(np.abs(x-lx)>.10);c[e]=hx('a6efdf')
    m2=mat.copy();m2[door]=20;m2[fr]=21
    return c,t,m2
def scene():
    yy,xx=np.mgrid[0:H,0:W];dx=(xx+.5-cx)/f;dy=(yy+.5-cy)/f;o=np.zeros_like(dx);dz=o+1;D=bay(H,W)
    c,t,m=paint(o,o,o,dx,dy,dz,D);tw=np.where(dy>0,R.FL/np.maximum(dy,1e-6),1e9);w=tw<t;X,Z=dx*tw,tw
    # 물결은 가로줄 단위로 밀어서 도트답게
    row=yy;sh=np.round(np.sin(row*1.9)*1.0+np.sin(row*.77+1)*1.2)*np.clip((row-cy)/60/ (4/P),.7,1.5);ddx=sh/f*.9
    rc,rt,rm=paint(np.where(w,X,0),np.where(w,R.FL-1e-3,0),np.where(w,Z,0),dx+ddx,-np.abs(dy),dz,D*.6,False)
    depth=np.clip((yy-cy)/(H-cy),0,1);WR=np.stack([hx(s) for s in ('0b2c3a','0e3a49','134c5a','1b616b','2a7c80','49a39c','8fd8c4')])
    a=np.clip(.62-.42*depth,0,1)[...,None];wl=WR[np.clip(np.floor(3.1-1.8*depth+D*.8),0,6).astype(int)]
    mix=rc*a+wl*(1-a);hi=(rm==20)|(rc.mean(-1)>.86);mix[hi]=rc[hi]*.74+wl[hi]*.26
    rng=np.random.default_rng(3);c[w]=mix[w]
    # 반짝이는 물결 조각
    for _ in range(int(150*(4/P)**2)):
        ry=int(cy+8+(H-cy-10)*rng.random()**.8);ln=int(2+5*rng.random()*(ry-cy)/(H-cy)*2);rx=rng.integers(0,W-ln)
        if w[ry,rx:rx+ln].all():c[ry,rx:rx+ln]=c[ry,rx:rx+ln]*.6+hx('8fe0cf')*.4 if rng.random()<.6 else c[ry,rx:rx+ln]*.62
    # 외곽선과 모서리 빛
    mm=np.where(w,99,m);tt=np.where(w,0,t);out=np.zeros((H,W),bool);hl=np.zeros((H,W),bool)
    for ax in (0,1):
        a1=np.roll(mm,1,ax);b1=np.roll(tt,1,ax);df=((mm!=a1)|(np.abs(tt-b1)>.6*np.minimum(tt,b1)+.02))&~w&(mm!=20);out|=df&(tt<=b1+.02);out|=np.roll(df&(tt>b1+.02),0,ax)
        hl|=np.roll(df,1,ax)&~w&np.isin(mm,(4,5,6,7,8))
    out[0]=0;out[:,0]=0;out&=~np.isin(mm,(20,1));hl&=~out;hl[:,:2]=0;hl[:2]=0
    c[hl]=np.clip(c[hl]*1.28+.03,0,1);c[out]=hx('0c1220')*.8+c[out]*.2
    foam=np.zeros((H,W),bool);ed=w&~np.roll(w,1,0);foam|=ed&(np.roll(mm,1,0)!=20)&(np.roll(mm,1,0)!=3);c[foam]=c[foam]*.35+hx('9fe3d3')*.65
    return c
def under():
    R.W,R.cx,R.f=W,cx,f;c,m,t=R.under(HB);yy,xx=np.mgrid[0:HB,0:W];d=yy/HB;D=bay(HB,W)
    WR=np.stack([hx(s) for s in ('06141f','0a2230','0d3141','104254','145668','1c6f7e','2a8f97','46b3ae')])
    base=6.6-5.2*d**.85
    near=np.exp(-t*.16);n=R.noise(xx,yy,.09*P/4,3)
    s=base-np.isin(m,(2,))*1.0*near-np.isin(m,(3,))*2.4*near-np.isin(m,(4,))*1.5*near-(m==1)*.4*near+(n-.5)*.7
    q=(xx-yy*.42)*P/4;ray=np.sin(q*.10)+np.sin(q*.043+1.3)>1.05;s+=ray*(1-d)**1.4*1.1
    lv=np.clip(np.floor(s+D*.8),0,7).astype(int);o=WR[lv]
    x,z=(xx+.5-cx)/f*t,t
    ln=(m==1)&(((np.abs(np.abs(x-.15)-1.05)<.055))|((np.abs(x-.15)>1.05)&(np.abs((z*.55)%1-.5)>.465)))&(t<11);y=(yy+.5-HB*.6)/f*t;bd=np.isin(m,(3,4))&(y>.2)&(y<.42)
    fade=np.exp(-t*.12)[...,None]
    o=np.where((ln|bd)[...,None],o*(1-.62*fade)+hx('c9a53a')*.62*fade,o)
    e=np.zeros(m.shape,bool)
    for ax in (0,1):e|=(m!=np.roll(m,1,ax))|(np.abs(t-np.roll(t,1,ax))>.5*t)
    e[0]=0;e[:,0]=0;e&=(t<7)&(m!=1);o[e]*=.72
    return o
SPR={'cone':(['....o....','...ooo...','...www...','..ooooo..','..wwwww..','.ooooooo.','ooooooooo'],{'o':'f0762a','w':'ffe9c9'}),
 'duck':(['...yyy...','..yykyy..','..yyyyoo.','y..yyy...','yyyyyyyy.','yYyyyyyy.','.YYYYYY..'],{'y':'ffd84a','Y':'d99a22','k':'20202a','o':'f0762a'})}
def stamp(c,name,x,y):
    rows,col=SPR[name]
    for j,r in enumerate(rows):
        for i,ch in enumerate(r):
            if ch!='.':c[y+j,x+i]=hx(col[ch])
    h=len(rows);y2=y+h
    c[y2,x:x+9]=hx('9fe3d3')*.7+c[y2,x:x+9]*.3
    for j in range(1,5):
        r=rows[h-j]
        for i,ch in enumerate(r):
            if ch!='.' and (j+i)%3:c[y2+j,x+i+(j%2)]=hx(col[ch])*.38+c[y2+j,x+i+(j%2)]*.62
LAMP=['...ddd...','..d...d..','..ddddd..','.dhhhhhd.','.dffyffd.','.dfyyyfd.','.dyywyyd.','.dfywyfd.','.dffyffd.','.dhhhhhd.','..ddddd..']
def lamp(on):
    col={'d':'a8702c' if on else '6b655c','h':'e8b255' if on else '8a857c','f':'ffb23c' if on else '3a4650','y':'ffdc6a' if on else '46545f','w':'fffbe0' if on else '586873'}
    im=Image.new('RGBA',(9,11))
    for j,r in enumerate(LAMP):
        for i,ch in enumerate(r):
            if ch!='.':im.putpixel((i,j),tuple(int(col[ch][q:q+2],16) for q in (0,2,4))+(255,))
    return im
def main(out):
    global DIM
    pics=[]
    for DIM in (False,True):
        up=scene();stamp(up,'duck',118,232);stamp(up,'cone',172,196);pics.append(np.clip(np.concatenate([up,under()],0),0,1))
    a=[Image.fromarray((p*255).astype('uint8')) for p in pics]
    pal=a[0].quantize(64,method=Image.Quantize.MEDIANCUT,dither=0);base=pal.convert('RGB')
    dark=a[1].quantize(64,method=Image.Quantize.MEDIANCUT,dither=0).convert('RGB')
    x0,y0,x1,y1=DOOR;big=lambda i:i.resize((i.width*P,i.height*P),0)
    big(base).crop((0,0,804,1960)).save(out+'/rooms_base.png');big(dark.crop(DOOR)).save(out+'/rooms_door_shut.png')
    lamp(True).save(out+'/rooms_lamp_on.png');lamp(False).save(out+'/rooms_lamp_off.png');print(base.size)
DOOR=(108,140,154,186)   # 문과 물에 비친 문이 들어가는 칸(도트 단위)
if __name__=="__main__":main(sys.argv[1])
