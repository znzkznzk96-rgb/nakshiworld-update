"""2.38 마을 상점: 가게 안 장면(벽·바닥), 천막 술, 가게마다 다른 틀.
사람·건물·물건은 원래 있던 마을 그림(game/art/town 등)에서 떼어 쓰고, 벽·바닥·빛만 여기서 그린다.
사용: python3 automation/shop_art/make.py <전체 프로젝트 폴더> [이름…]   → game/art/shops/*.png
"""
import sys,pathlib,random
import numpy as np
from PIL import Image,ImageDraw
P=pathlib.Path(sys.argv[1]);OUT=pathlib.Path(__file__).resolve().parents[2]/'game/art/shops';OUT.mkdir(parents=True,exist_ok=True)
W,H=400,150            # 장면 크기(1칸 = 화면 1). 화면에는 가운데 270이 보이고 넓은 화면에서 양옆이 더 보인다
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0
def rgb(h):return tuple(int(h[i:i+2],16) for i in (0,2,4))
def art(p):return Image.open(P/'art'/p).convert('RGBA')
def cut(im,box=None,poly=None):
    if poly:
        xs=[p[0] for p in poly];ys=[p[1] for p in poly];box=(min(xs),min(ys),max(xs)+1,max(ys)+1);m=Image.new('L',im.size,0);ImageDraw.Draw(m).polygon(poly,fill=255);a=im.copy();a.putalpha(Image.fromarray(np.minimum(np.array(im)[:,:,3],np.array(m))));return a.crop(box)
    return im.crop(box)
T={k:art('town/%s.png'%k) for k in('market','tackle','forge','aquarium','hall','museum','pet_hut','passenger_ferry')}
PROP={
 'ice':cut(T['market'],poly=[(20,118),(23,110),(30,107),(40,107),(46,110),(50,117),(50,120),(48,121),(48,131),(18,131),(18,118)]),
 'shrimp':cut(T['market'],poly=[(79,117),(83,110),(90,107),(95,107),(95,98),(105,97),(107,99),(107,110),(110,117),(110,121),(108,122),(110,124),(110,132),(93,132),(93,130),(79,130)]),
 'barrel':cut(T['market'],(1,104,18,131)),'barrel2':cut(T['market'],(112,106,128,131)),
 'fishsign':cut(T['market'],poly=[(40,51),(89,51),(91,54),(91,73),(89,76),(39,76),(37,73),(37,54)]),
 'rods':cut(T['tackle'],(81,74,106,129)),'box':cut(T['tackle'],poly=[(20,110),(23,106),(29,104),(36,104),(41,108),(41,118),(39,120),(37,122),(37,128),(23,128),(23,121),(19,118)]),
 'rodsign':cut(T['tackle'],poly=[(36,45),(87,45),(89,48),(89,73),(87,75),(36,75),(34,73),(34,48)]),'buoy':cut(T['tackle'],(105,92,114,109)),'crate':cut(T['tackle'],(104,110,122,130)),'window':cut(T['tackle'],(21,78,42,106)),
 'furnace':cut(T['forge'],(45,75,85,128)),'tools':cut(T['forge'],(38,80,50,121)),'rack':cut(T['forge'],(25,101,39,127)),'pot':cut(T['forge'],(84,102,101,129)),'anvil':cut(T['forge'],(111,102,138,129)),'anvilsign':cut(T['forge'],poly=[(46,50),(91,50),(92,53),(92,74),(90,77),(46,77),(44,74),(44,53)]),'fbarrel':cut(T['forge'],(3,96,23,129)),
 'fossil':cut(T['museum'],(20,73,63,119)),'notice':cut(T['museum'],(94,78,109,97)),'board':cut(T['museum'],(107,97,122,121)),'bonesign':cut(T['museum'],poly=[(48,38),(90,38),(91,40),(91,65),(89,67),(48,67),(47,65),(47,40)]),
 'arch':cut(T['aquarium'],poly=[(76,86),(76,74),(80,66),(88,58),(98,54),(108,53),(118,54),(128,58),(136,66),(140,74),(140,86)]),'tank':cut(T['aquarium'],poly=[(22,141),(22,90),(26,84),(33,80),(48,80),(55,84),(60,90),(60,141)]),'tank2':cut(T['aquarium'],poly=[(155,141),(155,90),(159,84),(166,80),(180,80),(187,84),(191,90),(191,141)]),'flag':cut(T['aquarium'],(6,78,21,110)),'bush':cut(T['aquarium'],poly=[(57,125),(60,119),(64,114),(69,112),(73,114),(77,119),(79,125),(77,131),(76,144),(61,144),(60,131)]),
 'helm':cut(T['hall'],(58,72,83,100)),'hwindow':cut(T['hall'],(22,100,39,123)),'hbush':cut(T['hall'],poly=[(20,131),(22,126),(26,122),(31,121),(35,123),(39,128),(40,132),(38,135),(37,146),(22,146),(21,135)]),'bell':cut(T['hall'],poly=[(68,34),(72,34),(74,37),(75,42),(76,44),(74,46),(66,46),(64,44),(65,42),(66,37)]),
 'paw':cut(T['pet_hut'],(47,50,91,72)),'cathole':cut(T['pet_hut'],(60,27,77,45)),'pwindow':cut(T['pet_hut'],(33,76,50,99)),'doghouse':cut(T['pet_hut'],(116,89,140,122)),'basket':cut(T['pet_hut'],(0,101,23,125)),'basket2':cut(T['pet_hut'],(86,108,110,123)),'bird':cut(T['pet_hut'],(91,47,101,58)),
}
LAMP={'market':cut(T['market'],(4,77,13,104)),'dark':cut(T['tackle'],(6,75,13,97))}
def icon(n,s=24):return art('tools_clean/%s_%d.png'%(n,s))
class Scene:
    def __init__(s,w=W,h=H,base='000000'):s.w=w;s.h=h;s.im=Image.new('RGBA',(w,h),rgb(base)+(255,));s.d=ImageDraw.Draw(s.im)
    def paste(s,im,x,y,flip=False):
        if flip:im=im.transpose(Image.FLIP_LEFT_RIGHT)
        s.im.alpha_composite(im,(max(0,int(x)),max(0,int(y))),(max(0,-int(x)),max(0,-int(y))))
    def prop(s,n,x,base,flip=False):
        im=PROP[n] if isinstance(n,str) else n;s.paste(im,x,base-im.height,flip)
    def shade(s,x,y,w,h,k):
        """점무늬로 어둡게(그림자)"""
        a=np.array(s.im).astype(float);x0,y0,x1,y1=max(0,x),max(0,y),min(s.w,x+w),min(s.h,y+h)
        yy,xx=np.mgrid[y0:y1,x0:x1];a[y0:y1,x0:x1,:3]*=np.where(BAY[yy%4,xx%4]<k,0.62,0.86)[...,None];s.im=Image.fromarray(a.clip(0,255).astype('uint8'));s.d=ImageDraw.Draw(s.im)
def planks(s,x,y,w,h,pal,bw=14,vertical=True,seed=1,knots=.35):
    r=random.Random(seed);dark,mid,lite,seam=[rgb(c) for c in pal];im=Image.new('RGB',(w,h),mid);d=ImageDraw.Draw(im);L=w if vertical else h;S=h if vertical else w;p=0
    def rect(a,b,c,e,col):
        d.rectangle((a,b,c,e) if vertical else (b,a,e,c),fill=col)
    while p<L:
        b=bw+r.randint(-3,3);t=r.uniform(-.10,.10);base=tuple(int(c*(1+t)) for c in mid);q=-r.randint(0,40)
        while q<S:
            ln=r.randint(46,110);tt=r.uniform(-.05,.05);bb=tuple(int(c*(1+tt)) for c in base);rect(p,q,p+b-1,q+ln-1,bb)
            rect(p+1,q+1,p+1,q+ln-2,tuple(int((a+c)/2) for a,c in zip(bb,lite)))
            for _ in range(int(ln*b/60)):      # 결
                gx=p+r.randint(2,max(2,b-3));gy=q+r.randint(1,ln-4);gl=r.randint(4,16);rect(gx,gy,gx,min(gy+gl,q+ln-2),tuple(int(a*.55+c*.45) for a,c in zip(bb,dark if r.random()<.65 else lite)))
            if r.random()<knots and b>9 and ln>50:
                kx=p+b//2;ky=q+r.randint(12,ln-14)
                rect(kx-2,ky-1,kx+1,ky+1,dark);rect(kx-1,ky-2,kx,ky+2,dark);rect(kx-1,ky,kx,ky,seam)
            rect(p,q+ln-1,p+b-1,q+ln-1,seam)
            for nx in(p+2,p+b-4):
                if 0<q+3<S:rect(nx,q+3,nx,q+3,seam)
            q+=ln
        rect(p+b-1,0,p+b-1,S,seam);p+=b
    s.im.paste(im,(x,y));s.d=ImageDraw.Draw(s.im)
def plaster(s,x,y,w,h,pal,seed=2):
    """회벽: 부드러운 얼룩을 네 단계 점무늬로"""
    r=np.random.RandomState(seed);n=np.zeros((h,w))
    for k,a in((46,.6),(20,.4)):
        g=Image.fromarray((r.rand(h//k+3,w//k+3)*255).astype('uint8')).resize((w,h),Image.BICUBIC);n+=a*np.array(g)/255.0
    c=[np.array(rgb(p),float) for p in pal];c=[c[0],(c[0]+c[1])/2,c[1],c[2]];yy,xx=np.mgrid[0:h,0:w];q=np.clip((n-.30)/.42*3+(BAY[yy%4,xx%4]-.5)*.75,0,3).round().astype(int)
    out=np.array(c)[q];s.im.paste(Image.fromarray(out.astype('uint8')),(x,y));s.d=ImageDraw.Draw(s.im)
    m=random.Random(seed)
    for _ in range(w*h//2600):      # 벗겨진 자국
        px=x+m.randint(4,w-12);py=y+m.randint(12,h-8);l=m.randint(3,8);s.d.line((px,py,px+l,py),fill=tuple(int(v*.86) for v in c[0]));s.d.line((px+1,py+1,px+l-2,py+1),fill=tuple(int(v) for v in c[3]))
def stones(s,x,y,w,h,pal,seed=3,bh=9):
    r=random.Random(seed);dark,mid,lite,seam=[rgb(c) for c in pal];s.d.rectangle((x,y,x+w-1,y+h-1),fill=seam);yy=y;row=0
    while yy<y+h:
        hh=bh+r.randint(-1,2);xx=x-r.randint(0,14)
        while xx<x+w:
            ww=r.randint(11,22);t=r.uniform(-.16,.14);c=tuple(int(v*(1+t)) for v in mid);x0,y0,x1,y1=max(x,xx),yy,min(x+w-1,xx+ww-2),min(y+h-1,yy+hh-2)
            if x1>x0 and y1>y0:
                s.d.rectangle((x0,y0,x1,y1),fill=c);s.d.line((x0,y0,x1,y0),fill=tuple(int((a+b)/2) for a,b in zip(c,lite)));s.d.line((x0,y1,x1,y1),fill=tuple(int((a+b)/2) for a,b in zip(c,dark)))
                for _ in range(ww//4):px=r.randint(x0,x1);py=r.randint(y0,y1);s.d.point((px,py),fill=tuple(int(a*.7+b*.3) for a,b in zip(c,dark if r.random()<.6 else lite)))
            xx+=ww
        yy+=hh;row+=1
WOOD=('3b1f10','6f3f20','a3653a','1d0e07')
def beam(s,x,y,w,h,bolts=True,pal=WOOD):
    dark,mid,lite,seam=[rgb(c) for c in pal];s.d.rectangle((x-1,y-1,x+w,y+h),fill=seam);s.d.rectangle((x,y,x+w-1,y+h-1),fill=mid);r=random.Random(x*7+y)
    if w>=h:
        s.d.line((x,y,x+w-1,y),fill=lite);s.d.line((x,y+h-1,x+w-1,y+h-1),fill=dark)
        for _ in range(w//7):gx=x+r.randint(1,max(1,w-10));gy=y+r.randint(1,max(1,h-2));s.d.line((gx,gy,min(x+w-1,gx+r.randint(4,14)),gy),fill=dark if r.random()<.6 else tuple(int((a+b)/2) for a,b in zip(mid,lite)))
    else:
        s.d.line((x,y,x,y+h-1),fill=lite);s.d.line((x+w-1,y,x+w-1,y+h-1),fill=dark)
        for _ in range(h//7):gy=y+r.randint(1,max(1,h-10));gx=x+r.randint(1,max(1,w-2));s.d.line((gx,gy,gx,min(y+h-1,gy+r.randint(4,14))),fill=dark if r.random()<.6 else tuple(int((a+b)/2) for a,b in zip(mid,lite)))
def bolt(s,x,y):s.d.rectangle((x-1,y-1,x+5,y+5),fill=rgb('1d0e07'));s.d.rectangle((x,y,x+4,y+4),fill=rgb('b0562a'));s.d.line((x,y,x+4,y),fill=rgb('e08a4c'));s.d.line((x,y,x,y+4),fill=rgb('e08a4c'));s.d.point((x+2,y+2),fill=rgb('ffd9a0'))
def shelf(s,x,y,w,goods=(),pal=WOOD):
    """선반: 물건은 (그림, x)"""
    s.shade(x+1,y+5,w-2,7,.55)
    for bx in(x+6,x+w-10):s.d.polygon([(bx,y+4),(bx+4,y+4),(bx,y+11)],fill=rgb(pal[0]))
    for im,gx in goods:s.paste(im,x+gx,y-im.height+1)
    beam(s,x,y,w,4,pal=pal)
def light(s,spots,amb,tint=(1.0,.86,.62),floor=.0):
    """어둑한 바탕에 등불만 단계로 밝힌다(점무늬 경계)"""
    a=np.array(s.im).astype(float);yy,xx=np.mgrid[0:s.h,0:s.w];g=np.full((s.h,s.w),amb,float)
    for cx,cy,r,k in spots:g+=k*np.clip(1-np.hypot((xx-cx),(yy-cy)*1.15)/r,0,1)**1.15
    q=(g*7+(BAY[yy%4,xx%4]-.5)*.9).round()/7;q=np.clip(q,floor,1.22);warm=np.clip((q-amb)/(1.1-amb),0,1)[...,None];a[...,:3]*=q[...,None]*(1-warm*.55+warm*.55*np.array(tint)*1.16);s.im=Image.fromarray(a.clip(0,255).astype('uint8'));s.d=ImageDraw.Draw(s.im)
def small(im,k):return im.resize((max(1,round(im.width*k)),max(1,round(im.height*k))),Image.NEAREST)
# 화면에 보이는 곳은 대개 아래 110칸이다. 왼쪽(80~140)에는 주인이 서고 가운데 위에는 말풍선이 뜬다
def wall_market():
    s=Scene();planks(s,0,0,W,H,('43220f','70401f','9d6236','26120a'),15,seed=11);beam(s,0,56,W,7)
    for x in(62,204,330):beam(s,x,0,9,H);bolt(s,x+2,57)
    s.prop('fishsign',148,100);shelf(s,222,96,98,[(icon('bucket'),3),(icon('ice'),36),(icon('net'),70)])
    s.prop('ice',214,H);s.prop('shrimp',256,H+1);s.prop('barrel2',300,H);s.prop('barrel',186,H);s.prop('barrel',36,H);s.prop('barrel',348,H);s.prop('crate',12,H);s.prop('crate',372,H);s.prop('ice',338,60)
    light(s,[(150,40,130,.62),(300,50,130,.66),(240,140,90,.30)],.58);return s
def wall_tackle():
    s=Scene();plaster(s,0,0,W,H,('d2ab72','e6c48c','f6deb0'),21);planks(s,0,112,W,38,('3a2112','65391d','93592f','2a150b'),13,seed=22);beam(s,0,107,W,6);beam(s,0,0,W,8)
    for x in(62,330):beam(s,x,0,9,H);bolt(s,x+2,107)
    s.prop('rodsign',150,100);s.prop('window',80,104);s.prop('rods',216,H-1);s.prop('buoy',206,H-16);shelf(s,246,92,80,[(icon('reel'),1),(icon('line'),27),(icon('float'),54)]);s.prop('box',250,H);s.prop('crate',278,H);s.prop('crate',302,H);s.paste(icon('hook'),280,H-43);s.paste(icon('worm'),303,H-42)
    s.prop('window',22,98);s.prop('window',352,98);s.prop('rods',366,H);s.prop('crate',8,H);s.prop('box',36,H)
    light(s,[(96,90,90,.40),(290,40,130,.46),(170,40,100,.34)],.62);return s
def wall_forge():
    s=Scene();stones(s,0,0,W,H,('3a3438','6b6166','96898c','211c20'),31);beam(s,0,44,W,8)
    for x in(62,330):beam(s,x,0,10,H);bolt(s,x+2,45)
    s.d.rectangle((228,0,280,H-46),fill=rgb('2b2529'));stones(s,230,0,49,H-52,('332d31','5a5156','80757a','1b1619'),32,8);s.prop('furnace',235,H);s.prop('tools',215,H-6);s.prop('anvil',288,H);s.prop('fbarrel',192,H);s.prop('rack',84,98);s.prop('rack',99,98);s.prop('anvilsign',148,100);s.prop('pot',352,H);s.prop('fbarrel',30,H);s.prop('tools',376,H-10)
    light(s,[(255,112,160,.92),(150,60,90,.30)],.42,(1.0,.66,.36));return s
def wall_aqua():
    c=('0f3a42','23707a','5fb9b4','07222a');s=Scene();plaster(s,0,0,W,H,('3b8790','56a4a8','84ccc6'),41);planks(s,0,122,W,28,('123f49','1c5c66','2f8088','0a262e'),16,seed=42);beam(s,0,117,W,6,pal=c);beam(s,0,0,W,8,pal=c)
    s.prop('arch',150,104);s.prop('flag',134,88);s.prop('flag',216,88);s.prop('tank',236,H+4);s.prop('tank2',278,H+4);s.prop('bush',316,H+3);s.prop('tank',342,H+4);s.prop('tank2',20,H+4);s.prop('bush',58,H+3);s.prop('flag',0,88)
    light(s,[(182,86,90,.40),(256,110,80,.40),(296,110,80,.38),(362,110,70,.3),(38,110,70,.3)],.66,(.80,1.0,1.06));return s
def wall_hall():
    s=Scene();plaster(s,0,0,W,H,('d8b27c','eacb98','fae9c6'),51);planks(s,0,112,W,38,('2f3a22','4c5a34','72824c','1c2414'),15,seed=52);beam(s,0,107,W,6);beam(s,0,0,W,9)
    for x in(62,208,330):beam(s,x,0,9,H);bolt(s,x+2,107)
    s.prop('helm',162,102);s.prop('hwindow',78,104);s.prop('hwindow',112,104);shelf(s,224,96,98,[(icon('book'),3),(icon('coin'),36),(icon('bucket'),70)]);s.prop('board',226,H-1);s.prop('hbush',256,H);s.prop('board',284,H-1);s.prop('hbush',304,H);s.prop('hwindow',26,100);s.prop('hbush',352,H);s.prop('hbush',38,H);s.prop('board',376,H-1)
    light(s,[(104,86,90,.40),(280,40,130,.46),(174,50,90,.30)],.64);return s
def wall_museum():
    s=Scene();plaster(s,0,0,W,H,('5a2036','74304a','8f435f'),61);planks(s,0,116,W,34,('3a1f16','6a3a22','99603a','200f09'),18,seed=62);beam(s,0,111,W,6);beam(s,0,0,W,9,pal=('6b4a1c','a87b32','e3bd66','2e1d08'))
    for x in(58,326):s.d.rectangle((x-2,0,x+15,H),fill=rgb('3a2a1c'));s.d.rectangle((x,0,x+13,H),fill=rgb('d9c8a4'));s.d.line((x+3,8,x+3,H),fill=rgb('f6ead0'));s.d.line((x+7,8,x+7,H),fill=rgb('b39e76'));s.d.line((x+11,8,x+11,H),fill=rgb('b39e76'))
    s.prop('bonesign',152,96);s.prop('fossil',222,H-1);s.prop('fossil',272,H-1,True);s.prop('notice',222,88);s.prop('notice',248,92);s.prop('notice',278,88);s.prop('notice',302,92);s.prop('fossil',8,H-1);s.prop('fossil',350,H-1)
    light(s,[(244,110,80,.44),(294,110,80,.40),(174,60,100,.40)],.62);return s
def wall_harbor():
    s=Scene();a=np.zeros((H,W,3));top=np.array(rgb('6fb4e6'),float);bot=np.array(rgb('d6f0f4'),float);yy,xx=np.mgrid[0:H,0:W];k=np.clip(((yy-20)/70.0*6+(BAY[yy%4,xx%4]-.5)).round()/6,0,1)[...,None];a[...]=top*(1-k)+bot*k;s.im=Image.fromarray(a.astype('uint8')).convert('RGBA');s.d=ImageDraw.Draw(s.im)
    s.paste(art('refresh52/water_native.png').crop((0,0,W,60)),0,96);r=art('refresh52/ridge_native.png').crop((0,0,W,80));s.paste(r,0,18);return s
def wall_pet():
    s=Scene();planks(s,0,0,W,H,('70401f','ab7040','dca068','43230f'),17,vertical=False,seed=71,knots=.5);beam(s,0,0,W,9);beam(s,0,116,W,5)
    for x in(62,330):beam(s,x,0,10,H)
    s.prop('paw',152,96);s.prop('pwindow',88,104);s.prop('pwindow',112,104);shelf(s,224,92,98,[(PROP['bird'],6),(icon('book'),30),(icon('bucket'),62)]);s.prop('cathole',204,88);s.prop('doghouse',298,H);s.prop('basket',216,H);s.prop('basket2',246,H);s.prop('pwindow',26,100);s.prop('basket',350,H);s.prop('doghouse',30,H)
    light(s,[(104,90,90,.42),(290,50,120,.46),(170,60,90,.30)],.66);return s
WALL={'work':wall_market,'up':wall_tackle,'forge':wall_forge,'aqua':wall_aqua,'hall':wall_hall,'museum':wall_museum,'harbor':wall_harbor,'pet':wall_pet}
FLOOR={'work':('2e1a10','4d2d1a','6e4527','1a0d07'),'up':('4a2a15','774623','a86c3b','2a160b'),'forge':None,'aqua':('123f49','1f6570','3a8f96','0a262e'),'hall':('4a2a15','7d4a26','b27640','2a160b'),'museum':('3a1c12','6a3820','96572f','1f0e07'),'harbor':'quay','pet':('6b3f20','a56a3c','d59c66','3e210f')}
def floor(k):
    s=Scene(W,190);p=FLOOR[k]
    if p=='quay':
        q=art('town/timber_quay.png').crop((60,0,60+W,116));s.paste(q,0,0);s.paste(art('refresh52/water_native.png').crop((100,20,100+W,110)),0,112);return s
    if p is None:stones(s,0,0,W,190,('2c272b','4c454a','6a6064','171317'),33,13)
    else:planks(s,0,0,W,190,p,15,vertical=False,seed=80+len(k),knots=.4)
    yy,xx=np.mgrid[0:190,0:W];a=np.array(s.im).astype(float);d=np.clip(1-yy/26.0,0,1)*.62+np.clip((yy-60)/130.0,0,1)*.34;q=((1-d)*7+(BAY[yy%4,xx%4]-.5)*.9).round()/7;a[...,:3]*=np.clip(q,.25,1)[...,None]*.80;s.im=Image.fromarray(a.clip(0,255).astype('uint8'));return s
CLOTH={'work':('e8611c','f8e2b4','8f2c0b'),'up':('2f7a4a','f3e4bd','12402a'),'forge':('7a2f1a','b8552a','35120a'),'aqua':('128a98','d8f4ee','06434e'),'hall':('1f6a5a','e6b94e','0b352c'),'museum':('8a2443','e2b85a','3f0c1d'),'harbor':('27508c','f6f1e0','10264a'),'pet':('d86f7e','fdeccf','7c2d3c')}
def cloth(k):
    """천막 술 한 무늬(32×24): 두 줄무늬와 물결 끝"""
    a,b,o=[rgb(c) for c in CLOTH[k]];im=Image.new('RGBA',(32,24));d=ImageDraw.Draw(im)
    for i,c in enumerate((a,b)):
        x=i*16;lo=tuple(int(v*.74) for v in c);hi=tuple(min(255,int(v*1.16+10)) for v in c)
        for px in range(16):
            e=18+[0,2,3,4,5,5,5,5,5,5,5,5,4,3,2,0][px];d.line((x+px,0,x+px,e),fill=c);d.line((x+px,e-6,x+px,e),fill=lo);d.point((x+px,e),fill=o)
            if e<23:d.point((x+px,e+1),fill=o)
        d.rectangle((x,0,x+15,2),fill=lo);d.line((x+2,3,x+2,13),fill=hi);d.line((x+3,3,x+3,9),fill=hi);d.line((x+15,0,x+15,18),fill=lo);d.line((x,0,x,18),fill=o if i==0 else lo)
    d.line((0,0,31,0),fill=o);return im
def glow():
    """등불 둘레의 빛: 단계와 점무늬로 옅어진다"""
    n=96;yy,xx=np.mgrid[0:n,0:n];d=np.clip(1-np.hypot(xx-47.5,yy-47.5)/47.5,0,1)**1.7;q=np.clip((d*7+(BAY[yy%4,xx%4]-.5)*.9).round()/7,0,1);a=np.full((n,n,4),255,'uint8');a[...,3]=(q*255).astype('uint8');return Image.fromarray(a)
def cat():
    """낚시터 고양이(앉기 16, 두리번 12, 폴짝 12)를 작은 한 장으로 옮긴다."""
    import base64,io
    a=Image.open(io.BytesIO(base64.b64decode((P/'art/angler_b/cat-atlas.png.b64.txt').read_text()))).convert('RGBA');o=Image.new('RGBA',(512,320))
    for i,n in enumerate([k*3 for k in range(16)]+list(range(48,72))):
        f=a.crop((n%8*256,n//8*256,n%8*256+256,n//8*256+256)).resize((64,64),Image.NEAREST);v=np.array(f);k=v[...,3]>120;v[~k]=0;v[k,3]=255;e=np.zeros_like(k)
        for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)):e|=np.roll(k,(dy,dx),(0,1))
        v[e&~k]=(74,44,24,255);o.paste(Image.fromarray(v),(i%8*64,i//8*64))      # 밝은 마루에서도 보이게 테두리를 두른다
    return o
def main():
    only=sys.argv[2:]
    for k in WALL:
        if only and k not in only:continue
        WALL[k]().im.convert('RGB').save(OUT/('wall_%s.png'%k));floor(k).im.convert('RGB').save(OUT/('floor_%s.png'%k));cloth(k).save(OUT/('cloth_%s.png'%k))
    LAMP['market'].save(OUT/'lamp.png');glow().save(OUT/'glow.png');PROP['crate'].save(OUT/'crate.png');cat().save(OUT/'cat.png');print('ok',len(list(OUT.glob('*.png'))))
if __name__=='__main__':main()
