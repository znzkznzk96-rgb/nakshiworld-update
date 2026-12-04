import json,math
from PIL import Image,ImageDraw
P='/home/claude/proj5/'
cat=json.load(open(P+'art/office/catalog.json'))['species'][14]  # 쿠키커터상어 ★3
atlas=Image.open(P+'art/office/15.png').convert('RGBA');cw,ch=cat['canvas'] if isinstance(cat['canvas'],list) else (cat['canvas']['w'],cat['canvas']['h'])
print(cat['canvas'],atlas.size,cat['frames'])
cols=atlas.size[0]//cw
def frame(i):
    i%=cat['frames'];x=(i%cols)*cw;y=(i//cols)*ch;return atlas.crop((x,y,x+cw,y+ch))
bg=Image.open(P+'art/bg/office_abyss_base.png').convert('RGB')
W,H=135,240  # low-res canvas, x4 scale
bgc=bg.resize((W*2,int(bg.size[1]*W*2/bg.size[0]))).crop((0,200,W*2,200+H*2)).resize((W,H),Image.NEAREST)
LIME=(205,255,84);CORAL=(255,113,106);VIO=(222,154,255);WHITE=(255,255,255);GOLD=(255,214,102)
def ring(d,c,r,col,w=1):
    cx,cy=c
    for a in range(0,360,3):
        x=cx+r*math.cos(math.radians(a));y=cy+r*math.sin(math.radians(a))
        d.rectangle((round(x),round(y),round(x)+w-1,round(y)+w-1),fill=col)
def fishimg(scale):
    f=frame(0);s=int(70*scale);return f.resize((s,int(s*ch/cw)),Image.NEAREST)
def base(t,pulse=1.0):
    im=bgc.copy().convert('RGBA');im=Image.alpha_composite(im,Image.new('RGBA',(W,H),(0,0,20,90)))
    f=fishimg(pulse);im.alpha_composite(f,(W//2-f.size[0]//2,110-f.size[1]//2));return im
def burst(d,c,k,col):
    for a in range(0,360,45):
        r1=4+k*10;r2=r1+3
        d.line((c[0]+r1*math.cos(math.radians(a)),c[1]+r1*math.sin(math.radians(a)),c[0]+r2*math.cos(math.radians(a)),c[1]+r2*math.sin(math.radians(a))),fill=col,width=1)
frames=[]
# A: 박자 두드리기 — 4 beats 0.75s each @12fps
fps=12;beat=9;total=beat*4+10
C=(W//2,110)
for t in range(total):
    b=t//beat;ph=(t%beat)/beat
    pulse=1.0;tapped=False
    if b<4:
        pulse=1.0+0.18*max(0,1-ph*3) if ph<.34 else 1.0
    im=base(t,1.0+ (0.12*math.sin(min(ph,1)*math.pi) if b<4 else 0));d=ImageDraw.Draw(im)
    # lane of 4 beat pips at bottom
    for i in range(4):
        col=LIME if (b>i or (b==i and ph>.85) or t>=beat*4) else (60,70,90)
        d.rectangle((W//2-30+i*16,206,W//2-30+i*16+10,214),fill=col)
    if b<4:
        r=46*(1-ph)+8;ring(d,C,round(r),LIME,2);ring(d,C,8,WHITE,1)
        if ph>.85:
            ring(d,C,8,WHITE,2)
    # hit burst at end of each beat
    if b<4 and ph<.3 and t>=beat:
        burst(d,C,ph/.3,GOLD)
    if t>=beat*4:
        k=(t-beat*4)/10;burst(d,C,k,GOLD);ring(d,C,round(10+k*30),WHITE,1)
    frames.append(im.resize((W*4,H*4),Image.NEAREST).convert('P',palette=Image.ADAPTIVE))
frames[0].save('rhythm_A_beat.gif',save_all=True,append_images=frames[1:],duration=int(1000/fps),loop=0,disposal=2)
# B: 폭풍 연타 — 2s gauge fill, taps every ~4 frames
frames=[];T=30
for t in range(T+12):
    k=min(1,t/T);shake=(1 if t%2 else -1)*(2 if t<T else 0)
    f=fishimg(1.0+0.1*(t%4<2));im=bgc.copy().convert('RGBA');im=Image.alpha_composite(im,Image.new('RGBA',(W,H),(0,0,20,90)))
    im.alpha_composite(f,(W//2-f.size[0]//2+shake,110-f.size[1]//2));d=ImageDraw.Draw(im)
    # splash flecks
    if t<T:
        for i in range(8):
            a=(t*37+i*47)%360;r=14+(t*5+i*7)%26
            x=C[0]+r*math.cos(math.radians(a));y=C[1]+r*math.sin(math.radians(a))
            d.rectangle((round(x),round(y),round(x)+1,round(y)+1),fill=WHITE if i%2 else (170,230,255))
    # gauge: segmented bar
    gx,gy,gw,gh=W//2-40,180,80,10
    d.rectangle((gx-2,gy-2,gx+gw+1,gy+gh+1),fill=(20,24,40))
    n=16;filled=int(k*n)
    for i in range(n):
        col=(60,70,90)
        if i<filled: col=LIME if k<1 else GOLD
        d.rectangle((gx+i*5,gy,gx+i*5+3,gy+gh-1),fill=col)
    if t<T and t%4==0: ring(d,C,10,LIME,1)
    if t>=T:
        kk=(t-T)/12;burst(d,C,kk,GOLD);ring(d,C,round(10+kk*34),GOLD,1)
    frames.append(im.resize((W*4,H*4),Image.NEAREST).convert('P',palette=Image.ADAPTIVE))
frames[0].save('rhythm_B_storm.gif',save_all=True,append_images=frames[1:],duration=int(1000/fps),loop=0,disposal=2)
