# 2번 거꾸로 폭포 계곡
import sys,cv2
from spot import *
SRC=(781,2014);W,H=297,766;WL=337;DROP=36
def main(out):
    im=Image.open(ART+'bg/valley_new_781x2014.png').convert('RGB');a=np.asarray(im).astype(int);Y,X=np.mgrid[0:2014,0:781]
    sky_s=flood_sky(im,[(400,8),(500,300),(545,560),(545,640)],3)&(Y<800)
    pg=polymask(SRC,[(0,0),(182,0),(228,60),(234,150),(222,260),(208,330),(208,400),(180,470),(178,560),(212,620),(222,745),(424,770),(430,806),(395,886),(0,890)])
    near_s=pg&((a[...,2]-a[...,0]<78)|(a.sum(2)<190));near_s=cv2.morphologyEx(near_s.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((7,7),np.uint8));n,lb,st,_=cv2.connectedComponentsWithStats(near_s);near_s=lb==(1+st[1:,4].argmax())
    sky=cover(sky_s,W,H);near=cover(near_s,W,H,.45);R=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None];near&=R<WL
    ab=(R<WL);far=ab&~near&~sky
    qf,pf=redot(im,W,H,52,mask=(Y<886)&~sky_s&~near_s,dark=1.05);qn,pn=redot(im,W,H,60,mask=near_s,dark=1.35)
    lum=np.asarray(im.resize((W,H),Image.BOX)).astype(float)@LW;gh=np.zeros((H,W));d=lum-blur(lum,26);gh=np.clip(d/60,-.5,.5);gh=shift(gh,DROP);gh*=smooth(WL+DROP+16,WL+DROP+70,R)*np.maximum(smooth(78,112,abs(C-W/2)),smooth(610,650,R));gh=np.round(gh*9+bayer(H,W)*.6-.3)/9
    right=smooth(238,262,C)*smooth(160,190,R);fog=np.clip(1.-right*.75,0,1)*np.clip(.45+.55*(R-90)/(WL-90),.3,1)
    S=dict(i=1,W=W,H=H,WL=WL,sky=sky,sky_h=300)
    S['SKY']=[[(0,'23336a'),(.35,'5b5fa6'),(.62,'b98fb8'),(.82,'f6b8a4'),(1,'ffe0bc')],[(0,'0a5cf0'),(.45,'1f98ff'),(.8,'6cd0ff'),(1,'bff0ff')],
              [(0,'33246e'),(.3,'74307e'),(.55,'d0526c'),(.76,'ff8d50'),(1,'ffd98a')],[(0,'061032'),(.4,'0b2358'),(.75,'174282'),(1,'2f70b4')]]
    S['DEEP']=[[(0,'6fa0b8'),(.1,'4f86a8'),(.4,'35668f'),(.75,'264b74'),(1,'1c385e')],[(0,'1fc0cc'),(.1,'0ba2c4'),(.4,'0582b6'),(.75,'05649c'),(1,'064c80')],
               [(0,'b07a92'),(.1,'855e8c'),(.4,'574480'),(.75,'3b3268'),(1,'28244e')],[(0,'1f6a92'),(.1,'165578'),(.4,'0e3c62'),(.75,'0a2a4a'),(1,'071e38')]]
    S['ghost'],S['ghostcol']=gh,['b8d0c0','7fe0b0','d09a90','3f8a90'];S['LINE']=['ffeede','b8fff4','ffe0ac','8fd4f4']
    ft=[('5a68a8','ffd0b4',.95,.8),('ffffff','fdfff0',1.04,1.12),('6a4690','ffa25c',1.03,.95),('27508a','6fa8dc',.66,.75)]
    nt=[('5e68a4','ffdcb8',.94,.86),('ffffff','fffff0',1.06,1.1),('5f4488','ffb468',1.02,1.05),('30508e','86b4e4',.68,.75)]
    far_l=dict(q=qf,p=pf,m=far,tone=ft,fog=fog,fogcol=['eeb0a6','9fe6ff','f58a5c','2a68aa'],fogk=(.62,.30,.55,.52))
    def light(t,f,L,c):
        if t in(DAY,):return f
        d=np.hypot((c['C']-54)/70,(c['R']-268)/58);k=np.clip((1.1-d)*3,0,3);k=np.floor(k+c['bay']*.8)/3*(.35,0,.5,.8)[t];return mix(f,tone(pn,'a8683a','ffdc98',1.05,1.05)[qn],np.clip(k,0,1)[...,None])
    S['land']=[far_l,dict(q=qn,p=pn,m=near,tone=nt,light=light)]
    def on_sky(t,rgb,c):
        m=c['R']<WL
        if t==NIGHT:stars(rgb,m,230,31)
        if t==DAWN:stars(rgb,c['R']<90,40,32,fade=.55);glow(rgb,m,205,215,95,80,'fff4cc',6)
        if t==DUSK:glow(rgb,m,205,225,110,100,'fff0a4',7)
        if t==DAY:glow(rgb,m,205,235,90,70,'ffffff',4)
        cc=[('ffe6d8','e0a6b8','a886b4'),('ffffff','e6f8ff','b4e2fb'),('ffd890','f08a5c','a34a78'),('5c84bc','35588e','214078')][t]
        for i,(x,y,w,h) in enumerate(((190,196,52,7),(246,150,44,6),(150,128,36,5),(222,178,60,8))):cloud(rgb,m,x,y,w,h,cc,60+i,.92)
    S['on_sky']=on_sky
    def post(t,rgb,c):   # 계곡 틈으로 내려온 물안개
        k=smooth(WL-54,WL-2,c['R'])*smooth(182,205,c['C'])*(1-smooth(262,290,c['C']))*(c['R']<WL)*~near;rgb[:]=fogged(rgb,('ffe6d2','d8fbff','ffc48a','4f94c8')[t],k*.62,5)
    S['post']=post
    return compose(S,out)
if __name__=='__main__':sheet(main(sys.argv[1]),sys.argv[1]+'/1.png')
