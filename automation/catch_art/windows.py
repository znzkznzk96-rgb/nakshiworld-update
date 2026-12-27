"""결과 카드의 창: 낚시터 배경 그림에서 볼거리와 물속을 떼어 한 칸에 담는다. 여섯 곳 × 새벽·낮·저녁·밤(0~3). 도트 300x168."""
from kit import *
P=HERE.parents[1]/'game/art/bg/spots'
def scene(r,t):
    L=[Image.open(P/('%d_%s_%d.png'%(r,n,t))).convert('RGBA') for n in ('sky','land') if (P/('%d_%s_%d.png'%(r,n,t))).exists()];w=max(i.width for i in L);h=max(i.height for i in L);o=Image.new('RGBA',(w,h),(10,14,40,255))
    for i in L:o.alpha_composite(i)
    return o
if __name__=='__main__' and len(sys.argv)>1 and sys.argv[1]=='guide':
    o=Image.new('RGB',(6*250,630));d=ImageDraw.Draw(o)
    for r in range(6):
        a=scene(r,1);k=.6;b=a.convert('RGB').resize((int(a.width*k),int(a.height*k)));o.paste(b,(r*250,0))
        for y in range(0,a.height,100):d.line((r*250,y*k,r*250+240,y*k),fill=(255,60,60));d.text((r*250+2,y*k),str(y),fill=(255,255,0))
        for x in range(0,a.width,100):d.line((r*250+x*k,0,r*250+x*k,620),fill=(255,160,60))
    o.save('/tmp/ca/v.png')
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.
#      왼쪽, 풍경(위, 높이), 수면(위, 높이), 물금, 바닥 끝, 바닥이 비치기 시작하는 줄
CUT=[(60,226,58,330,12,446,838,40),(92,150,64,416,10,447,884,40),(55,232,60,404,12,437,856,40),(60,266,62,366,10,437,870,30),(104,296,60,500,12,572,990,34),(108,246,66,452,10,571,1001,44)]
def window(r,t,W=300,H=168):
    a=np.asarray(scene(r,t).convert('RGB')).astype(float);x0,y0,h,s0,sh,wl,bed,mix=CUT[r];a=a[:,x0:x0+W];U=H-h-sh;A=a[wl:wl+U];B=a[bed-U:bed]
    yy,xx=np.mgrid[0:U,0:W];k=np.clip((yy-mix)/34.,0,1);k=np.floor(k*6+BAY[yy%4,xx%4])/6;under=A*(1-k[...,None])+B*k[...,None]
    o=np.concatenate([a[y0:y0+h],a[s0:s0+sh],under],0);o[h+sh:h+sh+1]=o[h+sh:h+sh+1]*.35+np.array([225,245,255])*(.65 if t<3 else .38);return np.dstack([o.clip(0,255),np.full((H,W),255)]).astype(np.uint8)
ROOMS=['base','pool','store','hotel','boiler','server']      # backrooms_environment.gd THEMES 차례
def room(n,W=225,H=126):
    """백룸 창. 백룸 그림은 한 도트가 폰 4픽셀이라 창도 그 도트로 담는다(225x126)"""
    a=np.asarray(Image.open(P.parent/('rooms_%s.png'%n)).convert('RGB').resize((201,490),0)).astype(float);m=(W-201)//2;a=np.concatenate([a[:,1:m+1][:,::-1],a,a[:,-m-1:-1][:,::-1]],1)
    top=a[126:170];sea=a[268:279];U=H-len(top)-len(sea);A=a[280:280+U];B=a[490-U:490];yy,xx=np.mgrid[0:U,0:W];k=np.clip((yy-20)/22.,0,1);k=np.floor(k*5+BAY[yy%4,xx%4])/5;o=np.concatenate([top,sea,A*(1-k[...,None])+B*k[...,None]],0);r=len(top)+len(sea);o[r-1]=o[r-1]*.4+np.array([225,245,255])*.6
    return np.dstack([o.clip(0,255),np.full((H,W),255)]).astype(np.uint8)
if __name__=='__main__' and sys.argv[1:]==['rooms']:
    L=[]
    for i,n in enumerate(ROOMS):a=room(n);save(a,'win_room_%d'%i);L.append(np.kron(a,np.ones((2,2,1),np.uint8)))
    look(L,cols=3,z=1,f='/tmp/ca/v.png')
if __name__=='__main__' and len(sys.argv)==1:
    L=[]
    for r in range(6):
        for t in range(4):a=window(r,t);save(a,'win_%d_%d'%(r,t));L.append(a)
    look([L[r*4+t] for t in (1,3) for r in range(6)],cols=3,z=1,f='/tmp/ca/v.png')
if __name__=='__main__' and sys.argv[1:]==['pouch']:      # 받은 것 줄에 놓는 어혼 주머니: 원래 그림(art/items/soul_pouch_brown.png)을 도트 22칸으로 줄인다
    c=Image.open(os.environ.get('POUCH','/home/claude/p238/art/items/soul_pouch_brown.png')).convert('RGBA').crop((270,209,1122,1051));q=np.asarray(c).astype(float);f=q[...,3:]/255
    a=np.asarray(c.getchannel('A').resize((22,22),Image.BOX)).astype(float)/255;v=np.asarray(Image.fromarray((q[...,:3]*f).clip(0,255).astype(np.uint8)).resize((22,22),Image.BOX)).astype(float)/np.maximum(a,1e-3)[...,None];m=a>.45;u=v[m].mean(0);v=(v-u)*1.18+u*1.06;o=np.zeros((22,22,4),np.uint8);o[m]=np.dstack([v.clip(0,255),np.full((22,22),255)])[m].astype(np.uint8);o[...,:3]=np.asarray(Image.fromarray(o[...,:3]).quantize(18).convert('RGB'));o[~m]=0;save(o,'pouch_s')
