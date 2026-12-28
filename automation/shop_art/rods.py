"""자라는 낚싯대 여섯 단계(만선 패스). 64×64 도트, 게임 속 캐릭터와 같은 굵기의 도트로 찍는다.
    python3 rods.py <내보낼 곳>   → rods_pass.png(64×64 여섯 칸)"""
import sys,pathlib
from PIL import Image
N=64;X0,Y0=7,57      # 손잡이 끝. 대는 정확히 45도로 올라가 계단이 고르다
INK='1c1016'
def at(i,k):      # 대를 따라 i칸, 옆으로 k(반 칸씩. 아래쪽이 +)
    return (X0+i+(k+1)//2,Y0-i+k//2)
class Pic:
    def __init__(s):s.p={}
    def dot(s,x,y,c):
        if 0<=x<N and 0<=y<N:s.p[(x,y)]=c
    def slice(s,i,cols,k0):      # 대를 가로지르는 한 줄
        for j,c in enumerate(cols):
            if c:s.dot(*at(i,k0+j),c)
    def art(s,rows,x,y,pal={},flip=False,under=False):      # x,y는 그림의 왼쪽 위
        w=max(map(len,rows))
        for b,row in enumerate(rows):
            for a,ch in enumerate(row):
                if ch in '. ':continue
                q=(x+(w-1-a if flip else a),y+b)
                if under and q in s.p:continue
                s.dot(*q,pal.get(ch,PAL.get(ch)))
    def image(s):
        im=Image.new('RGBA',(N,N))
        for (x,y),c in s.p.items():im.putpixel((x,y),tuple(int(c[i:i+2],16) for i in(0,2,4))+(255,))
        return im
PAL={'k':INK,'L':'a8e05a','G':'4fae3c','D':'256b34','p':'ffc2d6','P':'f5739f','Q':'c23a72','W':'ffffff','w':'dfe6f2','Y':'ffd23e','y':'f0962a','R':'ee4a3a','r':'a81f34','H':'ffb08c','O':'ffa32e','o':'d2641c','S':'ffe45c','s':'f2ae2c','z':'b8701c','F':'c4ffe6','E':'2fd09a','e':'12806a','M':'d9dfe8','m':'8a94a8'}
# 위를 보는 그림. 맨 아랫줄 가운데가 대에 붙는 자리
LEAF=['...k...','..kLk..','.kLLGk.','.kLGGk.','kLLGGDk','kLGGDDk','.kGGDk.','..kkk..']
WIDE=['....kkk.','..kkLLLk','.kLLLGGk','kLLGGGDk','kLGGGDk.','kGGDDk..','.kkkk...']      # 넓은 잎: 오른쪽 위로 눕고, 왼쪽 아래가 붙는 자리
BUD=['...k...','..kpk..','.kpPPk.','kpPPPQk','kpPPQQk','kPPPQQk','kGPPQDk','.kGGDk.','..kGk..']
BLOOM=['..kkk.kkk..','.kppPkpPPk.','kppPPkPPPQk','kpPPPYPPPQk','kPPPYYYPPQk','.kkYYyYYkk.','kpPPYYYPPQk','kPPPPYPPQQk','kPPPQkPPQQk','.kPQQkQQQk.','..kkk.kkk..']
BLOOMS=['..kk.kk..','.kpPkPPk.','kpPPYPPQk','kPPYYYPQk','.kYYyYYk.','kPPYYYPQk','kPPPYPQQk','.kPQkQQk.','..kk.kk..']
DAISY=['.kk.kk.','kWWkWWk','kWWYWwk','.kYyYk.','kWWYWwk','kWwkwwk','.kk.kk.']
APPLE=['....kkk..','...kGLLk.','..kzkkk..','.kRzkRRk.','kRHRRRRrk','kHHRRRRrk','kRRRRRRrk','kRRRRRrrk','.kRRrrrk.','..kkkkk..']
ORANGE=['...kkkk..','..kGLLk..','.kkzkkk..','kOOzOOok.','kYYOOOook','kYOOOOook','kOOOOoook','.kOOoook.','..kkkkk..']
CHERRY=['.kkkk.','kHRRRk','kRRRrk','kRRrrk','.kkkk.']
STAR=['......k......','.....kSk.....','.....kSk.....','....kSSsk....','kkkkkSSskkkkk','kSSSSSSsssssk','.kSSWSSSsszk.','..kSSSSsszk..','..kSSSSsszk..','.kSSSskSsszk.','.kSSkk.kkszk.','kSkk.....kkzk','kk.........kk']
STARS=['...k...','..kSk..','kkkSkkk','kSSSssk','.kSSsk.','kSskszk','kk...kk']
GEM=['..kkk..','.kFFEk.','kFFEEek','kFEEeek','.kEeek.','..kek..','...k...']
FLOAT=['..k..','.kMk.','.kAk.','kAAak','kAAak','kWWwk','kWWwk','.kwk.','..k..']
REEL=['...kkkkk.....','..kBBBbbk....','.kBBkkkbbk...','kBBkCCckbbk..','kBkCCCcckbk..','kBkCCkkkkkk..','kBkcckMMMMMkk','kbbkcckkkkMMk','.kbbkkkbkkNNk','..kbbbbbk.kNk','...kkkkk...k.']
RING=['.kk.','kMMk','kMmk','.kk.']
STAGE=[
 dict(name='새싹',wood=('f0cf8e','c08a4a','8a5a2c'),grip=('8ed060','4f9a3c'),ring=('e8d9a8','a8864a'),reel=('d8a45e','9a6430','f2ead2','b8a878','e2483c'),flt=('f0503e','b0282c')),
 dict(name='덩굴',wood=('d8a868','9c6634','664020'),grip=('b8834a','7a4e28'),ring=('a8e05a','3f8a34'),reel=('7cc04c','3a7a34','e8f2c8','a8c078','f2b632'),flt=('6fc83e','2f7a34')),
 dict(name='꽃봉오리',wood=('dba47c','a0644a','683c34'),grip=('ffb8cc','d8648c'),ring=('f2f4fa','98a2b8'),reel=('f090b0','b84a78','fff0f4','d8b0c0','ffd23e'),flt=('f5739f','b83468')),
 dict(name='활짝 핀 꽃',wood=('b8705c','7c4040','4e262e'),grip=('ffd6e2','ee7ca4'),ring=('ffe27a','d8962e'),reel=('ffb0c8','e0608e','fff6fa','f0c0d0','ffd23e'),flt=('ff9abc','d84a80')),
 dict(name='열매',wood=('a8683c','6e3e22','442414'),grip=('d84a34','8e2430'),ring=('ffd85c','c07a24'),reel=('e8553c','982430','ffe8b8','e0b060','ffd23e'),flt=('ee4a3a','a81f34')),
 dict(name='황금 나무',wood=('fff0a0','f2b632','b46a18'),grip=('2fc094','12705e'),ring=('fff6cc','f2b632'),reel=('ffd84a','c07a1e','d0fff0','4fc8a4','2fd09a'),flt=('ffe45c','d8902a'))]
def turn(rows):      # 대를 축으로 뒤집는다: 위로 뻗은 그림이 오른쪽으로 뻗는다
    w=max(map(len,rows));h=len(rows);out=[['.']*h for _ in range(w)]
    for y,row in enumerate(rows):
        for x,ch in enumerate(row):out[w-1-x][h-1-y]=ch
    return [''.join(r) for r in out]
def thick(i):return 4 if i<16 else 5 if i<21 else 3 if i<34 else 2 if i<43 else 1
def mix(a,b,t):return ''.join('%02x'%round(int(a[i:i+2],16)*(1-t)+int(b[i:i+2],16)*t) for i in(0,2,4))
def rod(s):
    c=STAGE[s];P=Pic();hi,mid,lo=c['wood'];g1,g2=c['grip'];r1,r2=c['ring'];tx,ty=at(47,0)
    # 늘어진 줄과 찌는 대보다 뒤에
    for y in range(ty,ty+18):P.dot(tx+3,y,'eef4fb')
    P.art(FLOAT,tx+1,ty+16,{'A':c['flt'][0],'a':c['flt'][1]})
    for i in range(-1,48):      # 대: 손잡이는 굵고 끝으로 갈수록 가늘다
        n=thick(max(i,0));body=[]
        for k in range(-n,n+1):
            t=(k+n)/(2*n)
            if i<16:q=(i*2+k)%8;base=g1 if q<4 else g2;col=mix(base,'ffffff',.35) if t<.2 else (mix(base,INK,.35) if t>.8 else base)      # 비스듬히 감은 손잡이
            elif i<21:col=mix(r1,'ffffff',.3) if t<.15 else r1 if t<.45 else r2 if t<.8 else mix(r2,INK,.35)
            else:col=hi if t<.3 else mid if t<.72 else lo
            body.append(col)
        P.slice(i,[INK]+body+[INK],-n-1)
    P.slice(-1,[INK]+[r1]*3+[r2]*4+[INK],-4);P.slice(-2,[INK]*7,-3);P.slice(0,[INK]+[r1]*4+[r2]*5+[INK],-5);P.slice(21,[INK]*11,-5);P.slice(16,[INK]*11,-5)
    for i in(28,37):n=thick(i);P.slice(i,[r1]*n+[r2]*(n+1),-n);x,y=at(i,n+3);P.art(RING,x-1,y-1)      # 마디와 줄이 지나는 고리
    P.art(RING,tx,ty-2)
    b=c['reel'];x,y=at(18,7);P.art(REEL,x-3,y-2,{'B':b[0],'b':b[1],'C':b[2],'c':b[3],'N':b[4]})
    def up(a,i,sink=2,pal={},dx=0):      # 위쪽에 붙인다
        x,y=at(i,-thick(i)-1);w=max(map(len,a));P.art(a,x-w//2+dx,y-len(a)+sink,pal)
    def down(a,i,sink=2,pal={},dy=0):      # 아래쪽에 붙인다(오른쪽으로 뻗는다)
        a=turn(a);x,y=at(i,thick(i)+1);P.art(a,x+1-sink,y-len(a)//2+dy,pal)
    def on(a,i,k=0,dx=0,dy=0,pal={}):      # 대 위에 얹는다
        x,y=at(i,k);P.art(a,x-max(map(len,a))//2+dx,y-len(a)//2+dy,pal)
    def hang(a,i,drop=1,dx=0):      # 아래로 매단다
        x,y=at(i,thick(i)+1);[P.dot(x,y+q,'5a3a1c') for q in range(drop)];P.art(a,x-max(map(len,a))//2+dx,y+drop-1)
    def pair(i,pal={}):      # 마주난 잎 한 쌍
        x,y=at(i,-thick(i)-1);P.art(WIDE,x,y-7,pal);P.art(WIDE,x-7,y-7,pal,True);P.dot(x,y,INK);P.dot(x,y-1,pal.get('G',PAL['G']))
    if s==0:pair(25);up(LEAF,41)
    if s==1:
        for i in range(22,47):      # 대를 감고 오르는 덩굴
            n=thick(i);q=(i-22)%9
            if q<7:k=round(-n+2*n*q/6);x,y=at(i,k);P.dot(x,y,'8ee04e');P.dot(x+1,y,'3f9a3c') if k<n else None
        for i in(24,33,42):up(LEAF,i)
        for i in(28,37,44):down(LEAF,i)
        pair(5)
    if s==2:
        for i in(24,35):up(BUD,i)
        for i in(30,41):down(BUD,i)
        up(BUD,45);up(LEAF,29);down(LEAF,25);down(LEAF,36);up(LEAF,40)
    if s==3:
        for i in(23,36):up(LEAF,i)
        for i in(24,33,44):down(LEAF,i)
        on(DAISY,43,-4);on(DAISY,33,6,1,1);on(BLOOMS,41,4,1,1);on(BLOOM,28,-3,-1,-2);on(BLOOMS,36,-3,-1,-2);on(DAISY,47,1,-1,0);on(DAISY,7,-5,-1,-1)
        for x,y,q in((14,18,'ffc2d6'),(15,18,'f5739f'),(7,31,'f5739f'),(8,31,'ffc2d6'),(47,46,'ffc2d6'),(48,47,'f5739f'),(24,9,'ffc2d6'),(39,56,'f5739f'),(40,56,'ffc2d6')):P.dot(x,y,q)
    if s==4:
        for i in(23,32,43):up(LEAF,i)
        for i in(25,36,45):down(LEAF,i)
        hang(APPLE,39,1,1);hang(APPLE,29,1,2);on(ORANGE,38,-4,-1,-3);on(APPLE,28,-4,-1,-4);on(CHERRY,46,-3,-1,-1);on(CHERRY,33,-5,-2,-1);on(CHERRY,6,-6,-1,0)
    if s==5:
        gold={'L':'fff6b8','G':'f6bc34','D':'b8701c'}
        pair(24,gold);up(LEAF,33,2,gold);up(LEAF,40,2,gold)
        for i in(25,35,42):down(LEAF,i,2,gold)
        on(GEM,30,4,2,2);on(GEM,29,-5,-1,-2);on(GEM,37,-4,-2,-2);on(STARS,38,6,2,2);on(STAR,46,0,-1,-1);on(STARS,5,-6,-1,-1)
        for x,y in((10,22),(52,45),(26,6)):
            for a,b in((0,0),(1,0),(-1,0),(0,1),(0,-1)):P.dot(x+a,y+b,'fffbe0' if (a,b)==(0,0) else 'ffe45c')
        for x,y in((19,13),(43,54),(5,33)):P.dot(x,y,'fff8d0')
    return P.image()
if __name__=='__main__':
    out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True);sheet=Image.new('RGBA',(N*6,N))
    for k in range(6):sheet.paste(rod(k),(N*k,0))
    sheet.save(out/'rods_pass.png')
