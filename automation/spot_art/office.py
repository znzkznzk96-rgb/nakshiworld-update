# 5번 심해 사무실. 하늘이 없으니 시간대는 건물 조명으로 나타낸다: 새벽 = 식은 형광등, 낮 = 노란 형광등, 저녁 = 주황 비상등, 밤 = 소등 뒤 남은 등
import sys,cv2
from spot import *
SRC=(804,1956);W,H=310,754;WL=431;HZ=262
LAMPS=[(155,114,206,46),(552,68,176,46),(569,272,130,23),(600,378,80,13),(619,457,54,8),(625,498,42,6)]
def main(out):
    im=Image.open(ART+'bg/office_abyss_base.png').convert('RGB');a=np.asarray(im).astype(int);Y,X=np.mgrid[0:1956,0:804]
    wat_s=(a[...,1]>a[...,0]+22)&(a[...,2]>a[...,0]+10)&(Y>650);wat_s=cv2.morphologyEx(wat_s.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5),np.uint8));n,lb,st,_=cv2.connectedComponentsWithStats(wat_s);wat_s=np.isin(lb,[k for k in range(1,n) if st[k,4]>300])
    R=np.arange(H)[:,None]*np.ones((1,W));C=np.ones((H,1))*np.arange(W)[None];wat=cover(wat_s,W,H);sea=wat&(R<WL);land=~wat&(R<WL+14)
    q,p=redot(im,W,H,84,mask=(Y<1160)&~wat_s,dark=1.35)
    lum=np.asarray(im.resize((W,H),Image.BOX)).astype(float)@LW;rel=np.clip((lum-np.median(lum[:,150:],1)[:,None])/60,-.35,.5);rel[~sea]=0
    S=dict(i=4,W=W,H=H,WL=WL,HZ=HZ,sky=np.zeros((H,W),bool),sky_h=HZ,sea=sea,rel=rel,keep=land)
    S['SKY']=[[(0,'000000'),(1,'000000')]]*4
    S['SEA']=[[(0,'8fb8b4'),(.2,'5a94a0'),(.6,'356c80'),(1,'275468')],[(0,'4e8f70'),(.2,'187468'),(.6,'0f6264'),(1,'0b5258')],[(0,'c8743c'),(.2,'8a4a48'),(.6,'573650'),(1,'3e2a48')],[(0,'2c4a64'),(.2,'183650'),(.6,'0f2840'),(1,'0a1e34')]]
    S['DEEP']=[[(0,'3c7488'),(.2,'2c5c72'),(.6,'1c4056'),(1,'122c40')],[(0,'0e6a66'),(.2,'0a5a5a'),(.6,'06454a'),(1,'033036')],[(0,'5a3850'),(.2,'442c48'),(.6,'2c1f38'),(1,'1c1428')],[(0,'12304a'),(.2,'0d243c'),(.6,'08182c'),(1,'050f20')]]
    tones=[('4a6a80','cfe6dc',.86,.42),('ffffff','fffdf0',1.04,1.06),('6a2c40','ff9a50',.92,.95),('24406a','5a86b8',.70,.48)]
    LL=np.zeros((H,W))
    for x,y,w,h in LAMPS:
        sx,sy=W/804,H/1956;cx,cy=(x+w/2)*sx,(y+h/2)*sy;s=w*sx;LL+=np.exp(-(((C-cx)/(s*1.05))**2+((R-cy)/(s*1.15))**2)*np.where(R<cy,2.2,1.))
    LL+=.55*np.exp(-(((C-96)/92)**2+((R-170)/130)**2))*(C<186)   # 앞 등이 벽에 번진 빛
    on=p@LW>170;zone=(abs(C-249)<13)&(R>98)&(R<216)   # 등 자리만 켜진 색으로 칠한다
    for x,y,w,h in LAMPS:zone|=(C>=x*W/804-2)&(C<=(x+w)*W/804+2)&(R>=y*H/1956-2)&(R<=(y+h)*H/1956+2)
    def light(t,f,L,c):
        full=tone(p,'ffffff','fffdf0',1.04,1.06)[q];lamp=on[q]&zone;k=np.floor(np.clip(LL,0,1)*4+c['bay']*.8)/4
        if t==DAWN:f=mix(f,tone(p,'8aa8a8','f0fff0',1.02,.6)[q],np.clip(k,0,1)[...,None]*.8);f[lamp]=hx('f4fff6')
        if t==DUSK:f=mix(f,tone(p,'a04a3c','ffc070',1.06,1.05)[q],np.clip(k,0,1)[...,None]*.9);f[lamp]=hx('ffe0a0')
        if t==NIGHT:f=mix(f,tone(p,'8a6a3c','ffe49a',.95,.95)[q],np.clip(k*.95,0,1)[...,None]);f[lamp]=hx('fff6cc')
        return f
    S['land']=[dict(q=q,p=p,m=land,tone=tones,light=light)]
    return compose(S,out)
if __name__=='__main__':sheet(main(sys.argv[1]),sys.argv[1]+'/4.png')
