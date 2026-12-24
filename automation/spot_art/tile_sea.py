# 3번 타일 바다
import sys,cv2
from spot import *
SRC=(801,1962);W,H=270,661;WL=329;HZ=279;DROP=42
def main(out):
    im=Image.open(ART+'bg/tile_sea_approved_20261107.png').convert('RGB');a=np.asarray(im).astype(int);Y,X=np.mgrid[0:1962,0:801]
    sky_s=(np.abs(a-np.array([139,252,240])).max(2)<30)&(Y<828);n,lb,st,_=cv2.connectedComponentsWithStats(sky_s.astype(np.uint8),connectivity=4);sky_s&=np.isin(lb,np.nonzero(st[:,4]>60)[0])
    fl_s=(Y>1500)&~flood_sky(im,[(400,1200),(60,1300),(740,1300),(400,1560)],2)
    sky=cover(sky_s,W,H);R=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None]
    deck=polymask(SRC,[(0,0),(330,0),(330,870),(322,905),(262,950),(262,977),(0,977)]);sea_s=(Y>=828)&(Y<977)&(~deck|flood_sky(im,[(600,900),(420,850),(330,850)],3))
    sea=cover(sea_s,W,H)&(R>=HZ)&(R<WL);land=(R<WL)&~sky&~sea
    ql,pl=redot(im,W,H,76,mask=(Y<977)&~sky_s&~sea_s,dark=1.3);qb,pb=redot(im,W,H,44,mask=fl_s&(Y>1560),dark=1.4)
    floor=cover(fl_s,W,H)&(R>505);ring=C>190;sat=(np.asarray(im.resize((W,H),Image.BOX)).astype(int));mount=(sat[...,1]>120)&(sat[...,2]>170)&(sat[...,0]>40)&(C>105)
    fog=np.clip(smooth(70,185,C)*.75,0,1);fog[ring]=.22;fog=np.where(mount&(C<200),.95,fog)
    lum=np.asarray(im.resize((W,H),Image.BOX)).astype(float)@LW;rel=np.clip((lum-np.median(lum[:,150:],1)[:,None])/90,-.4,.4);rel[~sea]=0
    S=dict(i=2,W=W,H=H,WL=WL,HZ=HZ,sky=sky,sky_h=HZ,sea=sea,rel=rel)
    S['SKY']=[[(0,'3a4d92'),(.35,'8279ba'),(.62,'dfa0be'),(.84,'ffc9b0'),(1,'fff0cc')],[(0,'4cc4f0'),(.4,'82e6ee'),(.75,'aef8ea'),(1,'e2fff2')],
              [(0,'3d2c7c'),(.3,'8a3a8a'),(.55,'e2607a'),(.78,'ff9e62'),(1,'ffe29a')],[(0,'081438'),(.4,'0f2c62'),(.75,'1c5088'),(1,'3a86ae')]]
    S['SEA']=[[(0,'ffd2c0'),(.16,'d8a4c0'),(.5,'7f88c0'),(1,'4a72b0')],[(0,'8ff0e4'),(.14,'3cc4c8'),(.5,'14a0b8'),(1,'0a88b0')],
              [(0,'ffc880'),(.16,'ee8a6c'),(.45,'a85a8c'),(1,'5a4490')],[(0,'4a94b8'),(.2,'256a96'),(.6,'164a7a'),(1,'103a68')]]
    S['DEEP']=[[(0,'7a9ccc'),(.1,'5684ba'),(.38,'3a62a0'),(.72,'28467c'),(1,'1c335e')],[(0,'16c4be'),(.1,'06a6b4'),(.38,'047ab0'),(.72,'06529c'),(1,'063a7c')],
               [(0,'b47c9c'),(.1,'84609e'),(.38,'56468e'),(.72,'38326e'),(1,'262450')],[(0,'1f7090'),(.1,'165a80'),(.38,'0e3e6a'),(.72,'0a2a50'),(1,'071e3c')]]
    S['LINE']=['fff0e4','e6fffa','ffe6b0','9ce4f0']
    lt=[('6a74b4','ffdcc4',.96,.85),('ffffff','fffdf4',1.05,1.08),('704a98','ffb468',1.04,.95),('345c9a','8ccbe6',.70,.8)]
    def light(t,f,L,c):   # 저녁·밤에는 등롱을 받은 낚시꾼 자리와 고리 조각이 은은하게 빛난다
        if t in(DAWN,DAY):return f
        d=np.hypot((c['C']-46)/66,(c['R']-272)/46);k=np.floor(np.clip((1.05-d)*3,0,3)+c['bay']*.8)/3*(.35 if t==DUSK else .6);f=mix(f,tone(pl,'9a6a5a','ffe2a4',1.05,.9)[ql],np.clip(k,0,1)[...,None])
        if t==NIGHT:gold=(pl[:,0]>pl[:,2]*.9)&(pl@LW>120);f=np.where((gold[ql]&(c['C']>200))[...,None],mix(f,hx('9ff6e4'),.72),f)
        return f
    S['land']=[dict(q=ql,p=pl,m=land,tone=lt,fog=fog,fogcol=['f4bdb4','a4f2ea','f8946a','3a86b0'],fogk=(.55,.35,.5,.5),light=light)]
    S['floor']=dict(q=qb,p=pb,m=floor,tone=[('5a78b4','c0d0e4',.84,.75),('e4fbff','fffff8',1.02,1.04),('6a4c98','e0a09c',.84,.75),('2a5890','84c4dc',.64,.75)],drop=DROP,clear=600,span=100,k=.7)
    def on_sky(t,rgb,c):
        m=c['R']<HZ+1
        if t==NIGHT:stars(rgb,m,210,71);glow(rgb,m,170,250,110,60,'7fe4e0',4)
        if t==DAWN:stars(rgb,c['R']<80,36,72,fade=.5);glow(rgb,m,150,262,110,80,'fffadc',6)
        if t==DUSK:glow(rgb,m,168,250,130,110,'fff2ae',7);disc=np.hypot(c['C']-168,c['R']-236)<17;rgb[disc&m]=hx('fff4c0');rgb[disc&m&(c['R']>238)&(c['R'].astype(int)%5==0)]=hx('ffc476')
        cc=[('fff0e4','ecb8c8','a99ac8'),('ffffff','e8fffb','bdeef0'),('ffe6a0','f49a6a','b05a88'),('78b4cc','3f7ca2','28588a')][t]
        for i,(x,y,w,h) in enumerate(((140,214,70,8),(222,196,48,6),(176,240,40,4),(110,190,40,5),(250,232,46,6))):cloud(rgb,m,x,y,w,h,cc,80+i,.9)
    S['on_sky']=on_sky
    def on_sea(t,rgb,c):
        if t in(DAWN,DUSK):glitter(rgb,sea,(150,168)[t==DUSK],HZ,WL,('fff4dc','fff0b0')[t==DUSK],9+t,3,(6,16),.75)
        if t==NIGHT:glitter(rgb,sea,170,HZ,WL,'9fe8e8',12,1,(8,26),.42)
    S['on_sea']=on_sea
    return compose(S,out)
if __name__=='__main__':sheet(main(sys.argv[1]),sys.argv[1]+'/2.png')
