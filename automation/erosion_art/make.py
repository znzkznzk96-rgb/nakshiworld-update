"""3번 낚시터 물고기 20종에서 침식(수영장 타일)과 오류(백룸 벽지) 모습을 만든다.
   python3 automation/erosion_art/make.py  → game/art/fish/l6_00~19.png(침식), l7_00~19.png(오류)
   원본 그림을 그대로 쓰고 색과 칸만 바꾼다. 다시 돌려도 같은 그림이 나온다."""
from PIL import Image
import random,os
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','game','art','fish')
L,R,T,B=8,12,4,4
EYES=[(23,21),(23,23),(22,23),(35,17),(27,25),(29,23),(24,23),None,(27,28),(22,28),(29,29),(23,27),(38,20),(22,24),(23,26),(27,24),(27,31),(22,30),(27,24),(23,28)]   # 왼쪽 14, 위 6칸 여백을 둔 그림에서 잰 자리
TILE=[(28,92,108),(70,160,170),(140,214,212),(206,244,236),(244,255,250)]
WALL=[(74,54,22),(142,112,44),(196,164,72),(230,204,112),(250,236,168)]
lum=lambda p:(p[0]*3+p[1]*6+p[2])/10
def fish(i):
    g=Image.open(os.path.join(D,'l2_%02d.png'%i)).convert('RGBA');g=g.crop(g.getbbox())
    o=Image.new('RGBA',(g.width+L+R,g.height+T+B));o.paste(g,(L,T));return o
def tile(p,x,y):
    l=lum(p)
    if l<34:return (16,52,66,255)
    i=min(4,int(l/255*4.2)+1);return TILE[max(0,i-1) if x%6==0 or y%6==0 else i]+(255,)
def wall(p,x,y):
    l=lum(p)
    if l<34:return (40,28,16,255)
    i=min(4,int(l/255*4.2)+1);v=x%8
    if v in(0,1) or v==4 and y%6 in(1,2):i=max(0,i-1)
    return WALL[i]+(255,)
def eroded(i):
    """꼬리부터 몸이 타일로 바뀌고, 끝이 네모 조각으로 떨어져 나간다. 머리와 눈은 그대로."""
    r=random.Random(40+i);g=fish(i);w,h=g.size;a=g.load();o=g.copy();q=o.load();span=w-L-R;n={}
    for y in range(h):
        for x in range(w):
            if a[x,y][3]<128:continue
            k=(x//3,y//3);n.setdefault(k,r.random())
            if (x-L)/span>.39+.22*n[k]:q[x,y]=tile(a[x,y],x,y)
    for k,v in sorted(n.items()):
        u=(k[0]*3-L)/span
        if u>.74 and v<(u-.68)*1.5:
            dx,dy=r.randint(3,10),r.randint(-4,4);cell=[(x,y,q[x,y]) for x in range(k[0]*3,k[0]*3+3) for y in range(k[1]*3,k[1]*3+3) if x<w and y<h and q[x,y][3]>0]
            for x,y,c in cell:q[x,y]=(0,0,0,0)
            for x,y,c in cell:
                if 0<=x+dx<w and 0<=y+dy<h:q[x+dx,y+dy]=c
    return o
def error(i):
    """온몸이 벽지가 되고 가로줄 몇 개가 어긋난다. 빈칸 몇 개와 청록·자홍 잔상. 눈은 원래 그대로."""
    r=random.Random(43+i);g=fish(i);w,h=g.size;a=g.load();b=Image.new('RGBA',(w,h));q=b.load()
    for y in range(h):
        for x in range(w):
            if a[x,y][3]>=128:q[x,y]=wall(a[x,y],x,y)
    e=EYES[i] and (EYES[i][0]-14+L,EYES[i][1]-6+T);ex,ey=e or (-99,-99);miss=t=0
    while miss<4 and t<400:
        t+=1;x=r.randrange(L+20,w-R-6)//4*4;y=r.randrange(T+3,h-T-4)//4*4
        if q[x,y][3] and abs(x-ex)+abs(y-ey)>12:
            for m in range(r.choice((4,8))):
                for k in range(4):
                    if x+m<w and y+k<h and q[x+m,y+k][3]:q[x+m,y+k]=(8,22,34,255)
            miss+=1
    c=b.copy();rows=[y for y in range(T+2,h-T-2) if abs(y-ey)>7];used=[]
    for dx in(6,-5,7,-4):
        for _ in range(60):
            if not rows:break
            y=r.choice(rows);n=r.choice((3,4,5))
            if all(abs(y-u)>6 for u in used) and all(k in rows for k in range(y,y+n)):
                used.append(y);c.paste(Image.new('RGBA',(w,n)),(0,y));c.paste(b.crop((0,y,w,y+n)),(dx,y));break
    z=c.load()
    if e:
        for y in range(-5,6):
            for x in range(-5,6):
                if x*x+y*y<=21 and 0<=ex+x<w and 0<=ey+y<h and a[ex+x,ey+y][3]>=128:z[ex+x,ey+y]=a[ex+x,ey+y]
    o=Image.new('RGBA',(w,h));al=c.getchannel('A').point(lambda v:255 if v>127 else 0)
    for col,dx,dy in(((255,64,150),-2,0),((40,240,255),2,1)):o.paste(Image.new('RGBA',(w,h),col+(255,)),(dx,dy),al)
    o.alpha_composite(c);return o
if __name__=='__main__':
    for i in range(20):
        eroded(i).save(os.path.join(D,'l6_%02d.png'%i));error(i).save(os.path.join(D,'l7_%02d.png'%i))
