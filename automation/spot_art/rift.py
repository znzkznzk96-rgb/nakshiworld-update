# 4번 균열 해협
import sys,cv2,io,base64
from spot import *
SRC=(1080,2640);W,H=270,660;WL=329;HZ=273;DROP=40
def source():
    b=Image.open(ART+'rift/base.png').convert('RGBA');b.alpha_composite(Image.open(io.BytesIO(base64.b64decode(open(ART+'rift/sky_clean.json').read()))).convert('RGBA'));return b.convert('RGB')   # 하늘 균열은 움직이는 효과가 따로 그린다
def main(out):
    im=source();a=np.asarray(im).astype(int);Y,X=np.mgrid[0:2640,0:1080]
    # 섬: 노을빛 하늘보다 뚜렷이 어두운 곳. 수평선에 닿은 덩어리만 남기고 조각난 틈을 메운다
    L=a@LW;bg=np.sort(L,1)[:,-260:-60].mean(1)[:,None];isl_s=(Y>955)&(Y<1096)&(L<bg*.80)&(L<78+(Y-955)*.10);isl_s=cv2.morphologyEx(isl_s.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((9,9),np.uint8));isl_s=cv2.morphologyEx(isl_s,cv2.MORPH_OPEN,np.ones((5,5),np.uint8));n,lb=cv2.connectedComponents(isl_s);isl_s=np.isin(lb,[k for k in np.unique(lb[1070:1094]) if k])
    fl_s=(Y>1326)&~flood_sky(im,[(540,1500),(540,2000),(300,1600),(800,1600),(540,2300)],2)|(Y>2436)
    R=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None];isl=cover(isl_s,W,H)&(R<HZ);sky=(R<HZ)&~isl;sea=(R>=HZ)&(R<WL);floor=cover(fl_s,W,H)&(R>WL+2)
    qi,pi_=redot(im,W,H,20,mask=isl_s,dark=1.1);qb,pb=redot(im,W,H,40,mask=fl_s,dark=1.25)
    lum=np.asarray(im.resize((W,H),Image.BOX)).astype(float)@LW;rel=np.clip((lum-blur(lum,9))/26,-.5,.7);rel[~sea]=0
    S=dict(i=3,W=W,H=H,WL=WL,HZ=HZ,sky=sky,sky_h=HZ,sea=sea,rel=rel)
    S['SKY']=[[(0,'1c1e58'),(.3,'3a3a86'),(.58,'7c62b0'),(.8,'d68cc0'),(.93,'ffc0b4'),(1,'ffe6c6')],[(0,'2b2c9a'),(.35,'5a4cd0'),(.65,'8f7cf0'),(.86,'c9b2ff'),(1,'ffe0f4')],
              [(0,'1a1050'),(.3,'44187a'),(.58,'93247e'),(.8,'e23f6e'),(.93,'ff8a50'),(1,'ffd07a')],[(0,'06051e'),(.4,'150f48'),(.72,'2c1a70'),(.92,'5a2a96'),(1,'8a3cae')]]
    S['SEA']=[[(0,'ffc4b8'),(.16,'c884bc'),(.5,'6a5aa8'),(1,'403c86')],[(0,'d8c0ff'),(.15,'9c84f0'),(.5,'6656cc'),(1,'4838a8')],
              [(0,'ff9e5e'),(.16,'d64a78'),(.5,'7a2482'),(1,'3e186a')],[(0,'6a34a0'),(.2,'3a2080'),(.6,'22145c'),(1,'180e46')]]
    S['DEEP']=[[(0,'7a70c0'),(.1,'5a52a4'),(.4,'403a86'),(.75,'2c2866'),(1,'1f1c4e')],[(0,'7a68ea'),(.1,'5e4ed4'),(.4,'4436b0'),(.75,'30248a'),(1,'221868')],
               [(0,'9a3a92'),(.1,'6e2a86'),(.4,'4c1c72'),(.75,'341456'),(1,'240e40')],[(0,'38228a'),(.1,'2a1a70'),(.4,'1c1254'),(.75,'130c3e'),(1,'0d082e')]]
    S['LINE']=['ffdce8','eee2ff','ffb88c','a070f0']
    S['land']=[dict(q=qi,p=pi_,m=isl,tone=[('8088c8','ffd0d0',1.25,.8),('a8a4ff','ffffff',1.55,.9),('6a3a90','ff9a6a',1.15,.9),('5048a0','a080f0',.85,.9)],fog=smooth(HZ-36,HZ,R)*.8,fogcol=['f0b0c0','cdb8ff','f0586a','5a2c98'],fogk=(.6,.5,.45,.5))]
    S['floor']=dict(q=qb,p=pb,m=floor,tone=[('7a80c8','e8c8f0',1.1,.75),('a0a0ff','ffffff',1.42,.85),('b060a8','ffb0b0',1.02,.9),('6058c0','b090ff',.86,.95)],drop=DROP,clear=640,span=300,k=.42,k0=.06)
    def on_sky(t,rgb,c):
        m=c['R']<HZ+1
        if t==NIGHT:stars(rgb,m,300,91,('7a6ad8','c0b0ff','ffffff','ffc8f0'))
        if t in(DAWN,DUSK):stars(rgb,c['R']<120,70,92,('9a8ad8','d8c8ff','ffffff','ffe0f0'),fade=.6)
        sx=157;g=[(100,60,'ffe8d8',5),(120,70,'ffffff',5),(130,90,'ffd890',7),(90,44,'d070f0',4)][t];glow(rgb,m,sx,HZ,g[0],g[1],g[2],g[3])
        d=np.hypot(c['C']-sx,c['R']-HZ)<(11,13,15,9)[t];rgb[d&m]=hx(('fff4dc','ffffff','fff0b0','f0a0ff')[t])
        cc=[('ffd8dc','c08cc0','7a64a8'),('ffffff','d8c8ff','a890f4'),('ffb070','c23c78','6a1c70'),('8a5cd0','4a2c92','2c1a66')][t]
        for i,(x,y,w,h) in enumerate(((60,236,60,5),(210,232,64,6),(120,214,44,4),(246,206,40,5))):cloud(rgb,m,x,y,w,h,cc,100+i,.9)
    S['on_sky']=on_sky
    S['on_sea']=lambda t,rgb,c:glitter(rgb,sea,157,HZ,WL,('fff0dc','ffffff','ffe090','d888ff')[t],20+t,2,(4,15),.7)
    # 배: 물 위 배도 같은 도트로 다시 찍고 시간대 색을 입힌다
    b=Image.open(ART+'rift/boat.png').convert('RGBA');bw,bh=b.width//4,b.height//4;al=np.asarray(b)[...,3]>128;bg=Image.new('RGBA',b.size,(20,12,40,255));bg.alpha_composite(b);q,p=redot(bg,bw,bh,48,mask=al,dark=1.4);ba=cover(al,bw,bh)
    Yb,Xb=np.mgrid[0:bh,0:bw];bt=[('7078b8','ffd8c8',.95,.85),('f4f0ff','ffffff',1.06,1.08),('7a4a98','ffb070',1.04,1.),('4a4aa4','a090e8',.70,.8)]
    for t in range(4):
        f=tone(p,*bt[t])[q];wm=tone(p,'b8743c','ffe2a0',1.1,1.1)[q];d=np.hypot((Xb-31)/52,(Yb-42)/44);k=np.floor(np.clip((1.1-d)*3,0,3)+bayer(bh,bw)*.8)/3*(.5,0,.75,1.)[t];save(mix(f,wm,np.clip(k,0,1)[...,None]),ba,f'{out}/3_boat_{t}.png')
    # 구름층: 밝기 네 단계로만 찍고 색은 게임에서 시간대별로 입힌다
    c=Image.open(ART+'rift/cloud_bank.png').convert('RGBA');ca=np.asarray(c).astype(float);cl=ca[...,:3]@LW;am=ca[...,3]>110;lo,hi=np.percentile(cl[am],[6,97])
    for i,w in enumerate((182,155,150,162)):
        h=round(w*c.height/c.width);sm=np.asarray(Image.fromarray(np.clip((cl-lo)/(hi-lo)*255,0,255).astype('uint8')).resize((w,h),Image.BOX)).astype(float)/255;v=np.floor(np.clip(sm,0,.999)*5+bayer(h,w)*.35)/5;save(np.repeat(np.clip(v,0,1)[...,None]*255,3,2),cover(am,w,h),f'{out}/3_bank_{i}.png')
    for i,(k,n) in enumerate(((0,32),(1,21),(2,27),(0,18))):   # 떠다니는 바위
        r=Image.open(ART+f'rift/rock_{k}.png').convert('RGBA');ra=np.asarray(r)[...,3]>120;bg=Image.new('RGBA',r.size,(30,14,60,255));bg.alpha_composite(r);q,p=redot(bg,n,n,14,mask=ra,dark=1.3);save(p[q],cover(ra,n,n),f'{out}/3_rock_{i}.png')
    return compose(S,out)
if __name__=='__main__':sheet(main(sys.argv[1]),sys.argv[1]+'/3.png')
