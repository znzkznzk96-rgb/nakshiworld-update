"""자라는 낚싯대 여섯 단계(만선 패스). 한 벌 160×160 도트.
    python3 rods.py <내보낼 곳> [--big]   → rods_pass.png(136×136 여섯 칸), --big이면 rod_0.png … rod_5.png도
낚싯대를 따라가는 자리(u: 손잡이 끝 → 끝대, v: 아래쪽이 +)로 그리고, 물건마다 짙은 테두리를 두른 뒤 서너 가지 색으로만 칠한다."""
import sys,pathlib,numpy as np
np.seterr(all='ignore')
from PIL import Image
N=160
Y,X=np.mgrid[0:N,0:N]+.5
B=np.array([17.,143.]);T=np.array([133.,17.]);L=float(np.hypot(*(T-B)));D=(T-B)/L;V=np.array([-D[1],D[0]])      # 앞쪽, 아래쪽
if V[1]<0:V=-V
def bend(u):return 7.0*np.clip((u-70)/(L-70),0,None)**2.2
def at(u,v=0.):      # 낚싯대 자리 → 화면
    w=v+float(bend(np.array(u)));return B+D*u+V*w
dx,dy=X-B[0],Y-B[1];U=dx*D[0]+dy*D[1];W=dx*V[0]+dy*V[1]-bend(U)
hx=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))
P=lambda s:np.array([hx(c) for c in s.split()],np.uint8)
WOOD=[P('6b3f1c 9a6430 c8924c e8c07a f8e0a8'),P('5a3216 85522a b07a3e d6a662 f0d090'),P('5a3018 875030 b4784a d8a470 f2d0a0'),P('5c2f22 8a4e38 ba7a56 dfa880 f6d4b0'),P('4a2614 733e20 a0602e c98c4a ecbc78'),P('8a4e0c c07a14 eaaa28 ffd758 fff6b8')]
GREEN=P('1f4a26 2f7434 4ea245 86cc58 c8ee8c');GOLDLEAF=P('7a430a a5620c d28a1c f2b63a ffe48a');SHINE=P('d08a18 f6bc34 ffe06a fff4b4 ffffff')
PINK=P('8c2454 c8427c f0709e ffa4c0 ffdbe6');WHITE=P('a08aa8 cdbcd2 eee4ee ffffff ffffff');RED=P('6c1020 a81c26 dc3a30 ff7050 ffc0a0');GOLD=P('7a430a b8740f eaa827 ffd95e fff7c4');STEEL=P('39424e 66727f 9aa7b3 cfd9e0 ffffff');BRONZE=P('4a2a14 7a4a22 ad7434 dba65a fadf9e');ROSE=P('6a2c3c a04c5c d47c84 f6b4b0 ffe4dc');YEL=P('a85a10 e09a1c ffd040 fff08c ffffff')
CORK=P('7a4a28 a8703e cf9a60 e8c08c f8dfb8');LEATHER=P('2c1610 4a281a 6e4028 94603c bc8a5c');EMER=P('0c4a3c 128064 2cc08a 8cf0c0 f0fff4')
class Rod:
    def __init__(s):s.im=np.zeros((N,N,4),np.uint8)
    def put(s,mask,shade,pal,line='2a160c',only_out=True):
        """mask 자리를 shade(0~1)로 칠하고 바깥에 한 도트 테두리"""
        if line:
            o=np.zeros_like(mask);o[1:]|=mask[:-1];o[:-1]|=mask[1:];o[:,1:]|=mask[:,:-1];o[:,:-1]|=mask[:,1:];o&=~mask;s.im[o,:3]=hx(line);s.im[o,3]=255
        k=np.clip(np.nan_to_num(np.broadcast_to(shade,mask.shape)*len(pal)).astype(int),0,len(pal)-1);s.im[mask,:3]=pal[k[mask]];s.im[mask,3]=255
    def dot(s,x,y,c):
        x,y=int(x),int(y)
        if 0<=x<N and 0<=y<N:s.im[y,x,:3]=hx(c);s.im[y,x,3]=255
    def leaf(s,p,ang,n=13,w=4.2,pal=GREEN,line='14301a'):
        a=np.radians(ang);ca,sa=np.cos(a),-np.sin(a);gx,gy=X-p[0],Y-p[1];t=(gx*ca+gy*sa)/n;b=-gx*sa+gy*ca
        half=w*np.sin(np.pi*np.clip(t,0,1)**.72)**.9;m=(t>0)&(t<1)&(np.abs(b)<half);up=b*(1 if ca>=0 else -1)<0
        sh=np.where(up,.66,.40)+np.where(up&(np.abs(b)>half-1.4),.18,0)-np.where(~up&(np.abs(b)>half-1.3),.16,0);sh=np.where(np.abs(b)<.55,.24,sh);s.put(m,sh,pal,line)
    def flower(s,p,R,pal=PINK,rot=0.,mid=YEL,n=5,line='5a1238',squash=1.):
        gx,gy=(X-p[0]),(Y-p[1])/squash;r=np.hypot(gx,gy);th=(np.degrees(np.arctan2(gy,gx))-rot)%360;k=np.floor(th/(360/n));e=(th-(k+.5)*360/n)/(360/n)*2      # e: 꽃잎 안의 자리 -1~1
        lobe=R*(.80+.20*np.cos(e*np.pi*.5)**.5*1.0)-R*.16*np.abs(e)**3;notch=R*.10*np.exp(-(e*4.2)**2);m=r<lobe-notch
        sh=.36+.46*np.clip(r/R,0,1);sh=np.where(np.abs(e)>.80,sh-.24,sh);sh=np.where((np.abs(e)<.10)&(r<R*.66),sh-.14,sh);sh=np.where((gy<0)&(r>R*.62),sh+.12,sh);sh=np.where((gy>R*.45),sh-.10,sh)
        s.put(m,sh,pal,line);c=r<R*.30;s.put(c,.55-.35*(gx+gy)/(R*.6),mid,None)
        for a in range(0,360,60):s.dot(p[0]+np.cos(np.radians(a+rot))*R*.36,p[1]+np.sin(np.radians(a+rot))*R*.36*squash,'c26a10')
    def bud(s,p,ang,n=11,w=4.4,pal=PINK,open_=0.):
        a=np.radians(ang);ca,sa=np.cos(a),-np.sin(a);gx,gy=X-p[0],Y-p[1];t=(gx*ca+gy*sa)/n;b=-gx*sa+gy*ca
        half=w*np.where(t<.42,np.sqrt(np.clip(t/.42,0,1)),np.sqrt(np.clip(1-((t-.42)/.58)**(1.5+open_),0,1)));m=(t>0)&(t<1)&(np.abs(b)<half);sh=.52-b/w*.26*(1 if ca>=0 else -1)+.16*t;sh=np.where(np.abs(b-w*.28*np.sin(t*4))<.6,sh-.26,sh);s.put(m,sh,pal,'5a1238')
        cup=(t>-.06)&(t<.40)&(np.abs(b)<half+.2)&((t<.24)|(np.abs(np.abs(b)-w*.55)<w*.30*(1-(t-.24)/.16)));s.put(cup,np.where(b<0,.62,.36),GREEN,None)
    def fruit(s,p,R,pal=RED,line='3c0a14'):
        gx,gy=X-p[0],Y-p[1];r=np.hypot(gx,gy*1.04);dip=(np.abs(gx)<1.6)&(gy<-R*.82);m=(r<R)&~dip;l=np.hypot(gx+R*.34,gy+R*.38)/R;sh=.86-l*.52;s.put(m,sh,pal,line);s.dot(p[0]-R*.45,p[1]-R*.45,'ffffff');s.dot(p[0]-R*.45+1,p[1]-R*.45,'ffffff');s.dot(p[0]-R*.45,p[1]-R*.45+1,'ffffff')
        for i in range(3):s.dot(p[0]+i*.4,p[1]-R*.8-i,'4a2a14')
    def star(s,p,R,pal=GOLD,line='6a3a08',rot=-90):
        gx,gy=X-p[0],Y-p[1];r=np.hypot(gx,gy);th=(np.degrees(np.arctan2(gy,gx))-rot)%72;e=np.abs(th-36)/36;m=r<R*(.46+.54*e**1.6);s.put(m,.78-.45*np.hypot(gx+R*.3,gy+R*.35)/R+.1*e,pal,line)
    def spark(s,p,n,c='fff6c0',c2='ffd95e'):
        x,y=int(p[0]),int(p[1])
        for i in range(1,n+1):
            for a,b in((i,0),(-i,0),(0,i),(0,-i)):s.dot(x+a,y+b,c if i<n else c2)
        s.dot(x,y,'ffffff')
def pole(s,k):
    w=WOOD[k];rad=np.clip(4.6-3.0*U/L,1.5,None);m=(U>4)&(U<L)&(np.abs(W)<rad);t=-W/rad;sh=.50+.40*t
    g=np.sin(U*.55+W*1.7)+np.sin(U*.21-W*.9+1.3);sh=np.where((g>1.15)&(U>60),sh-.20,sh)      # 나뭇결
    if k==5:sh=np.where((np.abs((U*.16+W*.13)%1-.5)<.13)&(U>62),sh-.26,sh)      # 새긴 무늬
    s.put(m,sh,w,'2a160c' if k<5 else '5a2c06')
    for u in(78,100,121,139):      # 나무 마디
        n=(np.abs(U-u)<1.6)&(np.abs(W)<rad+1.0);s.put(n,.42+.42*t,GOLD if k>=3 else BRONZE,'2a160c')
def grip(s,k):
    pal=[CORK,CORK,CORK,ROSE,LEATHER,P('123a34 1c5c4c 2c8468 58b890 b0ecc8')][k];r=np.where(U<44,6.4,5.6);t=-W/r
    a=(U>5)&(U<42)&(np.abs(W)<r-np.clip(8-U,0,3)*.7);sh=.50+.42*t
    if k<3:sp=((np.floor(U)*7+np.floor(W)*13)%11<1.4);sh=np.where(sp,sh-.24,sh)      # 코르크 점
    else:sh=np.where(np.abs((U*.18+np.sign(k-3.5)*W*.12)%1-.5)<.12,sh-.26,sh)      # 감은 가죽
    s.put(a,sh,pal);f=(U>63)&(U<76)&(np.abs(W)<5.2-np.clip(U-71,0,5)*.35);s.put(f,sh,pal)
    ring=[GREEN,GREEN,PINK,GOLD,GOLD,GOLD][k];met=[BRONZE,BRONZE,STEEL,GOLD,GOLD,GOLD][k]
    c=(U>0)&(U<6.5)&(np.abs(W)<6.6-np.clip(2.5-U,0,3)*.9);s.put(c,.5+.42*t,met)      # 손잡이 끝
    for u in((14,17),(31,34)):s.put((U>u[0])&(U<u[1])&(np.abs(W)<7.0),.5+.42*t,ring)
    s.put((U>41)&(U<64)&(np.abs(W)<4.6),.5+.42*(-W/4.6),met);s.put((U>42)&(U<45.5)&(np.abs(W)<6.6),.5+.42*t,met);s.put((U>60)&(U<63.5)&(np.abs(W)<6.6),.5+.42*t,met)
def reel(s,k):
    met=[BRONZE,BRONZE,STEEL,ROSE,GOLD,GOLD][k];spool=[P('4a3018 7a5228 b08848 dcc080 f8ecc0'),GREEN,PINK,P('a04c78 d880a0 ffc0d4 ffffff ffffff'),RED,EMER][k];rim=[GREEN,GREEN,PINK,GOLD,GOLD,GOLD][k]
    s.put((np.abs(U-52)<2.4)&(W>4)&(W<13),.62-.3*(U-52)/2.4,met)      # 다리
    q=np.hypot(U-53,W-19);s.put(q<8.6,.80-.5*np.hypot(U-50,W-16)/9,met);s.put(q<5.0,.5-.05*(U-53)+.05*(16-W),[P('6b3f1c 9a6430 c8924c e8c07a f8e0a8'),GREEN,PINK,P('a04c78 d880a0 ffc0d4 ffffff ffffff'),RED,EMER][k],'2a160c')      # 몸통
    sp=(U>60)&(U<75)&(np.abs(W-19)<7.2);sh=.52-.05*(W-19);sh=np.where(np.floor(U)%3==0,sh-.22,sh);s.put(sp,sh,spool)
    for a,b in((59,62),(73.5,76.5)):s.put((U>a)&(U<b)&(np.abs(W-19)<9.2),.55-.05*(W-19),rim)
    arm=(np.abs((U-53)*.55+(W-19)*.83)<1.5)&((U-53)*.83-(W-19)*.55<0)&((U-53)*.83-(W-19)*.55>-17);s.put(arm,.62,met);kp=at(53-15.4,0);kx=B+D*(53-14.2)+V*(19+9.4);g=np.hypot(X-kx[0],Y-kx[1]);s.put(g<3.7,.85-.5*np.hypot(X-kx[0]+1.4,Y-kx[1]+1.4)/3.7,[RED,GREEN,PINK,WHITE,RED,EMER][k])
def rings(s,k):
    met=[STEEL,STEEL,STEEL,GOLD,GOLD,GOLD][k];pts=[]
    for u,r in((88,4.2),(107,3.6),(124,3.0),(140,2.5)):
        v=4.6-3.0*u/L+r-.4;q=np.hypot(U-u,W-v);s.put((q<r)&(q>r-1.7),.7-.12*(W-v),met);pts.append(at(u,v))
    q=np.hypot(U-L-1,W-1.2);s.put((q<2.6)&(q>.9),.72,met);pts.append(at(L+1,1.2));return pts
def cord(s,k,pts):
    c='e8f2f6' if k<5 else 'fff2b0';a=B+D*74+V*13;way=[a]+pts
    for p,q in zip(way,way[1:]):
        n=int(max(abs(q-p))*1.5)+1
        for i in range(n+1):z=p+(q-p)*i/n;s.dot(z[0],z[1],c)
    e=pts[-1];x0=e[0]
    for y in range(int(e[1])+2,74):s.dot(x0+3.0*np.sin((y-e[1])/57*np.pi*.5),y,c)
    return np.array([x0+3.0,74.])
def bobber(s,k,p):
    x,y=p;gx,gy=X-x,Y-y
    if k==5:s.star((x,y+9),10.4,SHINE,'4a2404');s.fruit((x,y+9.6),2.6,EMER,'06281f');return
    if k==4:s.leaf((x,y+3),30,9,3);s.fruit((x,y+10),6.6);return
    if k==3:s.flower((x,y+9),8.4,PINK,rot=-90+36);return
    if k==2:s.bud((x,y+16),90,16,5.6);return
    m=(np.abs(gx)<1.4)&(gy>-2)&(gy<3);s.put(m,.7,YEL);b=((gx/5.0)**2+((gy-9)/7.2)**2)<1;s.put(b,np.where(gy<9,.80,.62)-.07*gx-.02*gy,RED if k==0 else GREEN);w=b&(np.abs(gy-9.5)<1.6);s.put(w,.80-.06*gx,P('b8a890 e0d4bc fff8e8 ffffff ffffff'),None);s.put((np.abs(gx)<1.0)&(gy>16)&(gy<20),.5,STEEL)
def vine(s,k,u0,u1,turn=17.,amp=1.5,pal=None):
    pal=GREEN if pal is None else pal;ph=(U-u0)/turn*np.pi;rad=np.clip(4.6-3.0*U/L,1.5,None)+amp;c=np.sin(ph)*rad;front=np.cos(ph)>-.12;slope=np.abs(np.cos(ph)*rad*np.pi/turn);m=(U>u0)&(U<u1)&(np.abs(W-c)<1.45*np.sqrt(1+slope**2))&front;s.put(m,.52-.18*(W-c),pal,'14301a' if pal is GREEN else '4a2404')
def side(u,sgn,k=0,lift=0.):      # 낚싯대 옆구리의 자리
    return at(u,sgn*(4.6-3.0*u/L+lift))
AX=float(np.degrees(np.arctan2(-D[1],D[0])))      # 낚싯대가 향한 각도(위가 +)
def rod(k):
    s=Rod();G=GREEN if k<5 else GOLDLEAF;ln='14301a' if k<5 else '4a2404'
    if k==5:      # 황금 가지: 끝대 쪽에서 뻗는다
        for u,a,n in((92,62,20),(112,-58,17),(120,58,18),(138,-50,13)):
            p=at(u);q=p+np.array([np.cos(np.radians(AX+a)),-np.sin(np.radians(AX+a))])*n;gx,gy=X-p[0],Y-p[1];e=(q-p)/n;t=(gx*e[0]+gy*e[1])/n;b=-gx*e[1]+gy*e[0];s.put((t>0)&(t<1)&(np.abs(b)<2.0-1.1*t),.5-.2*b,GOLD,'5a2c06')
    back={0:[(150,40,9)],1:[(84,-70,11),(104,72,12),(126,-66,11),(146,60,10)],2:[(82,72,12),(98,-72,12),(118,70,12),(136,-64,11),(150,52,10)],3:[(80,78,14),(92,-76,14),(106,80,14),(120,-70,13),(134,74,13),(148,-56,11)],4:[(80,78,14),(90,-74,14),(103,80,14),(116,-70,14),(130,74,13),(144,-60,12),(152,40,11)],5:[(80,84,15),(95,-74,15),(108,84,14),(121,-72,14),(131,80,13),(144,-60,12),(153,42,12)]}[k]
    for u,a,n in back:s.leaf(side(u,-1 if a>0 else 1),AX+a,n,n*.33,G,ln)
    pole(s,k);pts=rings(s,k);grip(s,k);reel(s,k);tip=cord(s,k,pts)
    if k>=1:vine(s,k,78,L-6,pal=None if k<5 else GOLDLEAF)
    if k==0:      # 손잡이 앞에서 돋은 떡잎 한 쌍
        p=side(80,-1);gx,gy=X-p[0],Y-p[1];st=(np.abs(gx+1.0+np.sin(gy*.16)*1.6)<1.25)&(gy<1)&(gy>-13);s.put(st,.6-.1*gx,GREEN,'14301a');q=p+np.array([-2.6,-12.]);s.leaf(q,158,13,4.8);s.leaf(q,38,14,5.0);s.leaf(side(118,-1),AX+58,9,3.0)
    if k==1:
        for u,a,n in((79,66,14),(93,-62,12),(100,70,13),(113,-66,12),(121,64,12),(134,-60,11),(141,62,11)):s.leaf(side(u,-1 if a>0 else 1),AX+a-8,n,n*.36)
        s.leaf(at(9,-5),AX+118,11,3.8);s.leaf(at(37,-5),AX+70,10,3.4)
    if k==2:
        for u,a,n in((80,62,13),(92,-58,12),(108,66,12),(128,-58,11),(141,58,10)):s.leaf(side(u,-1 if a>0 else 1),AX+a-10,n,n*.36)
        for u,a,n,o,pl in((86,74,15,.6,PINK),(100,-70,13,.2,WHITE),(103,80,14,.4,PINK),(117,72,13,.3,WHITE),(121,-66,12,.2,PINK),(133,74,13,.5,PINK),(149,50,11,.2,PINK)):s.bud(side(u,-1 if a>0 else 1,0,1),AX+a,n,n*.38,pl,o)
        s.leaf(at(38,-5),AX+66,10,3.4)
    if k==3:
        for u,a,n in((78,50,14),(98,-54,13),(112,48,13),(131,-52,12),(143,46,11)):s.leaf(side(u,-1 if a>0 else 1),AX+a,n,n*.36)
        for u,v,R,pl,r in((99,8,7.2,WHITE,10),(122,7,7.6,PINK,40),(141,6,5.8,WHITE,0),(147,-6,7.4,PINK,20),(114,-8,8.0,WHITE,30),(130,-8,9.0,PINK,5),(84,-9,8.2,PINK,50),(99,-9,11.6,PINK,15)):s.flower(at(u,v),R,pl,r,line='5a1238' if pl is PINK else '4c3a56')
        for x,y,r in((26,62,20),(44,36,70),(70,20,120),(112,104,40),(146,104,10),(94,128,80)):s.leaf((x,y),r,6,2.3,PINK,'8c2454')
        s.flower(at(38,-7),6.0,WHITE,20,line='4c3a56')
    if k==4:
        for u,a,n in((78,54,14),(88,86,13),(97,-54,13),(112,52,14),(121,-60,13),(134,54,12),(146,-46,11)):s.leaf(side(u,-1 if a>0 else 1),AX+a,n,n*.38)
        for u,v,R,pl in((103,11,6.6,RED),(128,10,6.0,P('8a3a08 c8640c f4921c ffc050 ffecb0')),(146,-7,5.6,RED),(118,-10,7.4,P('8a3a08 c8640c f4921c ffc050 ffecb0')),(86,-10,7.0,P('8a3a08 c8640c f4921c ffc050 ffecb0')),(132,-10,6.8,RED),(101,-11,8.6,RED)):s.fruit(at(u,v),R,pl)
        s.flower(at(110,-4),4.4,WHITE,10,line='4c3a56');s.flower(at(138,3),4.0,WHITE,30,line='4c3a56');s.leaf(at(37,-6),AX+60,11,3.8);s.fruit(at(36,-10),4.4)
    if k==5:
        for u,a,n in((84,-58,13),(113,-58,14),(136,-52,13),(148,18,12)):s.leaf(side(u,-1 if a>0 else 1),AX+a,n,n*.38,GOLDLEAF,'4a2404')
        for u,v,R in((86,-13,6.0),(121,-12,6.6),(108,12,6.4),(145,-8,5.2)):s.fruit(at(u,v),R,EMER,'06281f')
        for u,v,R in((102,-16,15.),(136,-14,11.5),(130,11,8.6)):s.star(at(u,v),R,SHINE,'4a2404')
        s.fruit(at(102,-15.4),3.4,EMER,'06281f');s.star(at(36,-9),8.0,SHINE,'4a2404')
        for x,y,n in((24,52,3),(40,24,2),(66,10,3),(104,6,2),(152,52,2),(112,112,3),(92,136,2),(18,92,2),(148,118,3),(80,34,1),(54,60,1),(100,92,1)):s.spark((x,y),n)
    bobber(s,k,tip);return s.im
CUT=(12,12,148,148)      # 게임 그림은 136×136만 쓴다: 화면 34칸에 폰 한 도트씩, 68칸에 두 도트씩 딱 떨어진다
def main():
    out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True);sheet=Image.new('RGBA',(136*6,136))
    for k in range(6):im=Image.fromarray(rod(k));sheet.paste(im.crop(CUT),(136*k,0));(im.save(out/('rod_%d.png'%k)) if '--big' in sys.argv else None)
    sheet.save(out/'rods_pass.png')
if __name__=='__main__':main()
