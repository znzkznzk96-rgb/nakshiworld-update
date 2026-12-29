import random
# AI가 정한 여섯: 날마다 같은 시간, 두 번에 나눠, 낭비 없음. 실제 사람 같은 여섯: 들쭉날쭉
AI=[dict(name='하루 20분',m=20,hand='mid'),dict(name='하루 40분',m=40,hand='good'),dict(name='하루 1시간',m=60,hand='good'),dict(name='하루 1시간 반',m=90,hand='good',exped=True),dict(name='하루 2시간',m=120,hand='good',exped=True),dict(name='하루 3시간',m=180,hand='good',exped=True)]
MAN=[
 dict(name='심심할 때 3~5분씩 켜는 분',hand='slow',slow=9,give=.6,tidy=.6,mind=.8,waste=.3,exped=False),
 dict(name='출퇴근길 직장인',hand='mid',slow=6,give=.75,tidy=.7,mind=.85,waste=.25,exped=True,gapx=5),
 dict(name='교대근무자',hand='good',slow=5,give=.85,tidy=.85,mind=.9,waste=.2,exped=True,gapx=3),
 dict(name='아이 재우고 밤에 하는 분',hand='mid',slow=7,give=.75,tidy=.8,mind=.85,waste=.2,exped=True,gapx=4),
 dict(name='푹 빠진 낚시 팬',hand='good',slow=4,give=.95,tidy=.95,mind=.95,waste=.1,exped=True,gapx=2),
 dict(name='쉬었다 돌아오는 분',hand='mid',slow=6,give=.7,tidy=.7,mind=.8,waste=.25,exped=True,gapx=5)]
LAG=dict(slow=(.52,.13),mid=(.38,.08),good=(.30,.05),fast=(.20,.02))
def day_of(i,d,r):
    """그날 켠 때와 분: [(시각, 분), …]"""
    wd=(d-1)%7;u=r.uniform
    if i<6:m=AI[i]['m'];return [(12,m/2),(21,m/2)]
    k=i-6;new=1.6 if d<=3 else 1.0      # 처음 사흘은 누구나 더 한다
    if k==0:
        if r.random()<.18:return []
        return [(t+u(0,1.5),u(2.5,5.5)*new) for t in sorted(r.sample([8,10,12,14,16,19,21,23],r.randint(2,5)))]
    if k==1:
        if r.random()<.12:return []
        if wd<5:a=[(7.7,u(5,11)*new),(18.4,u(5,12)*new)];return a+([(22.6,u(6,16)*new)] if r.random()<.5 else [])
        return [(u(10,15),u(8,25)*new)]+([(21.5,u(8,20))] if r.random()<.5 else [])
    if k==2:
        c=(d-1)%8
        if c<6:return [] if r.random()<.15 else [(u(11,12),u(6,12)*new)]+([(u(20,23),u(8,20)*new)] if r.random()<.7 else [])
        return [(u(10,13),u(15,35)*new),(u(15,18),u(10,30)),(u(21,23),u(15,30))][:r.randint(2,3)]
    if k==3:return [] if r.random()<.28 else [(u(21.5,22.5),u(15,38)*new)]
    if k==4:
        a=[(7.8,u(8,15)),(12.5,u(10,18)),(u(18,19),u(10,20)),(u(21,22),u(18,35)*new)]
        if wd>=5:a.append((u(14,16),u(25,55)))
        return [x for x in a if r.random()>.1]
    c=(d-1)%26
    if c>=12 and d>12:return [] if c<24 else [(20,u(5,15))]
    return [] if r.random()<.1 else [(u(18,20),u(10,25)*new)]+([(u(22,23),u(8,20)*new)] if r.random()<.6 else [])
def plan(i,days,seed):
    r=random.Random(seed*1000+i);at=[]
    for d in range(1,days+1):
        for t,m in sorted(day_of(i,d,r)):at.append((d,t,m))
    out=[]
    for a,(d,t,m) in enumerate(at):
        nx=at[a+1] if a+1<len(at) else (d+1,t,m);gap=(nx[0]-d)*24+nx[1]-t-m/60;out.append([d,round(m,1),round(max(.1,gap),2)])
    return out
def person(i,days,seed):
    p=dict((AI+MAN)[i]);h=p.pop('hand');p.pop('m',None);p['lag'],p['miss']=LAG[h];p['fast']='/tmp/pads/hand_%s.json'%h;p['cards']=True;p.setdefault('slow',5 if h=='mid' else 4);p.setdefault('exped',False);p['rest']=300
    if i>=6:p['trip2']=22
    p['sess']=plan(i,days,seed);p['days']=days;p['seed']=seed;p['minutes']=1;return p
if __name__=='__main__':
    for i in range(12):
        q=[plan(i,120,s) for s in range(1,5)];t=sum(sum(x[1] for x in z) for z in q)/4;n=sum(len(z) for z in q)/4;dd=sum(len({x[0] for x in z}) for z in q)/4;print(i+1,(AI+MAN)[i]['name'],'하루 평균 %.0f분 (켠 날만 %.0f분), 켠 날 %.0f%%, 한 번에 %.0f분, 하루 %.1f번, 120일 %.0f시간'%(t/120,t/dd,dd/1.2,t/n,n/dd,t/60))
