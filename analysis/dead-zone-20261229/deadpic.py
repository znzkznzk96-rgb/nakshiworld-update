import sys;sys.path.insert(0,'/tmp/pads')
from dead_an import *
from PIL import Image,ImageDraw,ImageFont
K=2;f=lambda s,b=False:ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSansCJK-%s.ttc'%('Bold' if b else 'Regular'),s*K,index=1)
R=load('dead');W=1080;L=36;OK='#a9c3e6';BAD='#d64a2c';INK='#191919';SOFT='#666666'
# 위: 한 시간에 새로 나오거나 살 것
Q=[]
for sp in range(1,7):
    for q in range(4):
        v=[]
        for i in range(7,13):
            for d in R[i]:
                r=[b for b in d['r']['BK'] if b[0]==sp]
                if len(r)<4 or sp<6 and str(sp+1) not in d['r']['ri']:continue
                s=r[len(r)*q//4:len(r)*(q+1)//4];v.append(sum(A(b)+B(b) for b in s)/(len(s)/12))
        Q.append(sum(v)/len(v))
H=1290;im=Image.new('RGB',(W*K,H*K),'#ffffff');d=ImageDraw.Draw(im);t=lambda x,y,s,z,c=INK,b=False,a='la':d.text((x*K,y*K),s,font=f(z,b),fill=c,anchor=a)
t(L,22,'어디서 할 게 끊기나',36,b=True);t(L,76,'한 시간 놀 때 새로 나오거나 살 것이 몇 개인지 (실제 사람 같은 여섯)',23,SOFT)
base=430;top=150;mx=62;bw=36;x=L+6;gx=[]
for sp in range(6):
    x0=x
    for q in range(4):
        v=Q[sp*4+q];h=max(2,(base-top)*v/mx);bad=v<5;c=BAD if bad else OK
        d.rounded_rectangle([x*K,(base-h)*K,(x+bw)*K,base*K],radius=(4*K if h>8 else 0),fill=c,corners=(True,True,False,False));t(x+bw/2,base-h-6,('%.0f' if v>=9.95 else '%.1f')%v,19,BAD if bad else SOFT,bad,'ms');x+=bw+3
    t((x0+x-3)/2,base+10,'%d번'%(sp+1),24,b=True,a='ma');gx.append((x0,x-3));x+=17
d.line([L*K,base*K,(W-L)*K,base*K],fill='#bbbbbb',width=K)
t(L,base+48,'막대 네 개는 그 낚시터에 머무는 동안을 넷으로 나눈 것이에요.',21,SOFT)
# 아래: 사람마다 언제
y=560;t(L,y,'사람마다 끊기는 때',30,b=True);d.rectangle([L*K,(y+56)*K,(L+26)*K,(y+76)*K],fill=OK);t(L+36,y+66,'새로 할 게 나오는 때',22,SOFT,a='lm');d.rectangle([(L+280)*K,(y+56)*K,(L+306)*K,(y+76)*K],fill=BAD);t(L+316,y+66,'할 게 끊긴 때 (띠 안 숫자는 낚시터)',22,SOFT,a='lm')
X0=290;X1=1040;X=lambda day:X0+(X1-X0)*min(day,120)/120;y+=100
for dd in (0,30,60,90,120):d.line([X(dd)*K,(y+34)*K,X(dd)*K,(y+34+72*6+6)*K],fill='#e8e8e8',width=K);t(X(dd),y,'%d일'%dd,22,SOFT,a='ma')
y+=44;names={7:'3~5분씩 켜는 분',8:'출퇴근길 직장인',9:'교대근무자',10:'아이 재우고 밤에',11:'푹 빠진 낚시 팬',12:'쉬었다 돌아온 분'};out={}
for i in (7,8,9,10,11,12):
    t(L,y+26,names[i],25,a='lm');last=120
    en=[med([(e['r']['ri'][str(s)][1] if str(s) in e['r']['ri'] else 999) if s>1 else 0 for e in R[i]]) for s in range(1,7)]
    fin=med([e['r']['표지'].get('할 게 없음',[999])[0] for e in R[i]]);en.append(fin)
    for s in range(1,7):
        a=en[s-1];b=min(en[s],120)
        if a>=120:break
        D=[]
        for e in R[i]:
            r=[q for q in e['r']['BK'] if q[0]==s]
            if len(r)<6 or s<6 and str(s+1) not in e['r']['ri'] and en[s]<120:continue
            T=sum(A(q)+B(q) for q in r[:-1]);c=0;k=len(r)-1
            for k,q in enumerate(r):
                c+=A(q)+B(q)
                if c>=.9*T:break
            D.append((r[k][1]-r[0][1]+0.0)/max(1,r[-1][1]-r[0][1]))
        fr=med(D) if D else 1;m=a+(b-a)*fr
        if s in(1,):m=b
        d.rectangle([(X(a)+(1 if s>1 else 0))*K,y*K,(X(b)-1)*K,(y+52)*K],fill=OK)
        if b-m>=1.5:d.rectangle([X(m)*K,y*K,(X(b)-1)*K,(y+52)*K],fill=BAD);out[(i,s)]=(round(a),round(m),round(b))
        if X(b)-X(a)>24:
            if b-m>=1.5 and X(b)-X(m)>70:t((X(m)+X(b))/2,y+26,'%d번'%s,23,'#ffffff',True,'mm')
            else:t((X(a)+X(b))/2 if b-m<1.5 or X(m)-X(a)<22 else (X(a)+X(m))/2,y+26,str(s),21,INK if b-m<1.5 or X(m)-X(a)>=22 else '#ffffff',True,'mm')
    if fin<120:t(X(fin)+10,y+26,'다 끝남',21,SOFT,a='lm')
    y+=72
t(L,y+22,'가상 손님이라 실제로 나간 곳은 아니고, 할 게 끊기는 곳이에요. 백룸은 빼고 쟀어요.',21,SOFT)
im=im.crop((0,0,W*K,int((y+66)*K)));im.save(sys.argv[1]);print(im.size,[round(q,1) for q in Q]);print(out)
