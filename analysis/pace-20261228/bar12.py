"""손님마다 며칠에 어느 낚시터에 있었나. 가로 띠 한 줄이 한 사람. python3 bar12.py 나올파일 제목 묶음1 [묶음2: 고친 뒤]"""
import sys;sys.path.insert(0,'/tmp/pads')
from tab12 import load,med
from PIL import Image,ImageDraw,ImageFont
out,title=sys.argv[1],sys.argv[2];T=[load(t) for t in sys.argv[3:]];K=2
f=lambda s,b=False:ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSansCJK-%s.ttc'%('Bold' if b else 'Regular'),s*K,index=1)
R=['#84b9f3','#5fa5ef','#338ced','#2370cd','#1757ac','#0e3d7e'];INK=['#191919']*3+['#ffffff']*3;END='#e4e4e4'
W=1080;L=36;X0=290;X1=1040;rows=[1,2,3,4,5,6,7,8,9,10,11,12];two=len(T)>1;RH=(92 if two else 62);H=196+RH*12+2*54+80
im=Image.new('RGB',(W*K,H*K),'#ffffff');d=ImageDraw.Draw(im);t=lambda x,y,s,z,c='#191919',b=False,a='la':d.text((x*K,y*K),s,font=f(z,b),fill=c,anchor=a)
X=lambda day:X0+(X1-X0)*day/120
t(L,24,title,36,b=True);t(L,76,'띠 안의 숫자가 낚시터예요. 회색은 다 끝내고 백룸만 남은 때.',24,'#666666')
y=140
for dd in (0,30,60,90,120):d.line([X(dd)*K,(y+30)*K,X(dd)*K,(H-76)*K],fill='#e8e8e8',width=K);t(X(dd),y,'%d일'%dd,22,'#666666',a='ma')
y+=34
names={1:'하루 20분',2:'하루 40분',3:'하루 1시간',4:'하루 1시간 반',5:'하루 2시간',6:'하루 3시간',7:'3~5분씩 켜는 분',8:'출퇴근길 직장인',9:'교대근무자',10:'아이 재우고 밤에',11:'푹 빠진 낚시 팬',12:'쉬었다 돌아온 분'}
def bar(L_,y,h):
    a=[0]
    for s in '23456':
        v=med([dd['r']['ri'][s][1] if s in dd['r']['ri'] else 999 for dd in L_]);a.append(min(v,120))
    e=med([dd['r']['표지']['할 게 없음'][0] if '할 게 없음' in dd['r']['표지'] else 999 for dd in L_]);a.append(min(e,120))
    for i in range(6):
        if a[i]>=120:break
        x0,x1=X(a[i])+(1 if i else 0),X(a[i+1])-1;d.rectangle([x0*K,y*K,x1*K,(y+h)*K],fill=R[i])
        if x1-x0>17:t((x0+x1)/2,y+h/2,str(i+1),20,INK[i],True,'mm')
    if a[6]<120:d.rectangle([(X(a[6])+1)*K,y*K,X(120)*K,(y+h)*K],fill=END);t(X(a[6])+(12 if a[6]<108 else 9),y+h/2,('%d일에 끝' if a[6]<102 else '%d일')%round(a[6]),20,'#444444',True,'lm')
for g,ids in (('AI가 정한 여섯 (날마다 같은 시간)',rows[:6]),('실제 사람 같은 여섯 (들쭉날쭉)',rows[6:])):
    d.rectangle([L*K,(y+8)*K,(L*K+d.textlength(g,font=f(24,True))+12),(y+48)*K],fill='#ffffff');t(L,y+14,g,24,b=True);y+=54
    for i in ids:
        t(L,y+(RH-10)/2,names[i],25,a='lm')
        if two:
            for k,TT in enumerate(T[:2]):
                if i in TT:t(X0-10,y+k*39+17,['전','후'][k],18,'#666666',a='rm');bar(TT[i],y+k*39,34)
        elif i in T[0]:bar(T[0][i],y+4,RH-18)
        y+=RH
t(L,H-46,'손님마다 운을 바꿔 3~8번 돌린 가운데 값. 광고와 패스는 안 쓴 걸로 봤어요.',22,'#666666')
im.save(out);print(im.size)
