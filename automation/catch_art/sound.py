"""잡은 뒤 연출의 소리(v2.43). 모두 이 파일이 수식으로 만든다(남의 소리를 쓰지 않는다).
사용: python3 sound.py <저장할 폴더> [이름들]"""
import sys,os,subprocess,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.join(HERE,'..','shop_sound'))
from make_shop import SR,noise,band,room,T,bell,put,thump,ding
def swish(d,lo,hi,seed,shape):t=T(d);return noise(d,band(lo,hi),seed)*np.interp(t,[d*k for k,_ in shape],[v for _,v in shape])
def buf(s):return np.zeros(int(s*SR))
def tone(d,f,dec,parts=((1,1.),),att=.002):t=T(d);return sum(a*np.sin(2*np.pi*f*k*t) for k,a in parts)*np.minimum(1,t/att)*np.exp(-t/dec)
def drip(f0,f1,d=.10,dec=.030):      # 물방울: 음이 휙 올라간다
    t=T(d);f=f0+(f1-f0)*np.clip(t/(d*.55),0,1)**1.5;return np.sin(2*np.pi*np.cumsum(f)/SR)*np.minimum(1,t/.003)*np.exp(-t/dec)
def sprinkle(x,at,n,span,seed,g=.18,lo=700,hi=2600):
    r=np.random.default_rng(seed)
    for i in range(n):a=at+span*r.random()**1.4;f=r.uniform(lo,hi);put(x,drip(f,f*r.uniform(1.25,1.8),.08,r.uniform(.012,.028))*g*r.uniform(.4,1),a)
def slap(big,seed):      # 젖은 물고기가 판에 철퍽
    x=buf(.95+.35*big);put(x,swish(.10+.05*big,260,2600-700*big,seed,((0,1),(.25,.75),(1,0)))*(.95),.012);put(x,thump(.20+.22*big,210-90*big,64-24*big,.045+.05*big)*(.75+.45*big),.012);put(x,swish(.30+.25*big,700,5200,seed+1,((0,0),(.12,1),(.45,.4),(1,0)))*(.42+.2*big),.02);sprinkle(x,.10,int(9+12*big),.45+.2*big,seed+2,.16)
    return room(x,.13+.06*big,.5+.5*big)
def slap_s():x=buf(.42);put(x,swish(.05,600,4200,11,((0,1),(1,0)))*.5,.005);put(x,thump(.08,330,190,.016)*.5,.005);sprinkle(x,.03,7,.24,12,.30,1100,3200);return room(x,.10,.4)
def slap_m():return slap(.25,21)
def slap_l():return slap(1.,31)
def flop():x=buf(.30);put(x,swish(.055,380,3000,14,((0,1),(1,0)))*.8,.004);put(x,thump(.09,240,120,.022)*.6,.004);sprinkle(x,.03,4,.14,15,.14);return room(x,.08,.3)
def tape():      # 쇠 줄자가 드르르 풀린다
    x=buf(.78);r=np.random.default_rng(3);t0=.0
    while t0<.64:put(x,noise(.022,band(2300,8200),40+int(t0*500))*np.exp(-T(.022)/.004)*(.30+.25*r.random())+tone(.022,2900+900*t0,.004)*.20,t0);t0+=.0135-.0045*np.clip(t0/.5,0,1)
    put(x,swish(.66,1500,6500,41,((0,.1),(.7,.5),(.95,.7),(1,0)))*.22,0);put(x,tone(.10,1500,.014,((1,1),(2.7,.5)))*.55+thump(.10,300,170,.02)*.4,.655);return room(x,.06,.35)
def latch():      # 쇠 걸쇠가 딸깍
    x=buf(.24);put(x,tone(.05,3300,.0035)*.55+thump(.05,430,270,.009)*.45,0);put(x,tone(.07,2050,.008,((1,1),(2.76,.5),(4.1,.2)))*.75+thump(.07,310,180,.013)*.7,.042);return room(x,.05,.2)
def gate():x=buf(.9);ding(x,.0,1318.5,.55);put(x,tone(.05,3900,.006)*.25,0);put(x,drip(900,1500,.09,.02)*.25,.01);return room(x,.18,.9)
def line():      # 지난 기록 줄이 툭 끊긴다
    x=buf(.55);t=T(.30);put(x,np.sin(2*np.pi*np.cumsum(np.interp(t,[0,.02,.30],[980,1500,420]))/SR)*np.exp(-t/.055)*.6,0);put(x,swish(.05,2400,9000,45,((0,1),(1,0)))*.6,0);ding(x,.05,1760.,.22);return room(x,.12,.6)
def stamp():      # 커다란 도장이 쾅
    x=buf(1.1);put(x,swish(.10,400,2600,51,((0,0),(1,1)))*.22,0);put(x,thump(.42,150,44,.085)*1.15,.09);put(x,swish(.09,240,2300,52,((0,1),(1,0)))*.85,.09);put(x,tone(.12,300,.016)*.4,.09);put(x,swish(.30,120,900,53,((0,.6),(1,0)))*.30,.11);return room(x,.16,.9)
def crack():      # 나무판이 우지끈
    x=buf(1.3);r=np.random.default_rng(6)
    for i in range(26):a=.35*r.random()**1.8;put(x,noise(.018,band(700,5200),70+i)*np.exp(-T(.018)/.004)*(1-.6*a/.35)*r.uniform(.4,1)*.9,a);put(x,tone(.05,r.uniform(220,640),.010,((1,1),(2.3,.5)))*.35,a)
    put(x,thump(.40,120,46,.09)*.9,.02);put(x,swish(.34,160,1500,58,((0,1),(.3,.5),(1,0)))*.45,.03);return room(x,.16,.9)
def lens():x=buf(1.1);ding(x,0,2637.,.30);ding(x,.09,3136.,.22);put(x,swish(.18,2500,8000,61,((0,0),(.5,1),(1,0)))*.12,0);return room(x,.25,1.0)
def wash():      # 물결이 화면을 덮고 빠진다
    x=buf(1.35);put(x,swish(1.2,140,1300,62,((0,0),(.16,1),(.34,.8),(1,0)))*.85,0);put(x,swish(1.1,1400,7200,63,((0,0),(.18,1),(.4,.55),(1,0)))*.42,.02);put(x,thump(.34,96,46,.09)*.45,.13);sprinkle(x,.42,16,.75,64,.10);return room(x,.18,.9)
def pillar():      # 금빛 물기둥이 솟는다
    x=buf(2.4);put(x,swish(1.5,70,520,65,((0,0),(.18,1),(.6,.7),(1,0)))*1.0,0);put(x,swish(1.5,900,6800,66,((0,0),(.25,.9),(.65,.6),(1,0)))*.40,.03);t=T(1.0);put(x,np.sin(2*np.pi*np.cumsum(np.interp(t,[0,.8,1.],[70,210,220]))/SR)*np.interp(t,[0,.2,.7,1.],[0,.6,.45,0])*.5,0)
    for i,f in enumerate((587.3,740,880,1174.7,1480,1760)):ding(x,.36+i*.085,f,.30-.02*i)
    for f in (293.7,440,587.3):put(x,tone(1.3,f,.55,((1,1),(2,.4),(3,.15)),.06)*.16,.95)
    return room(x,.28,1.6)
def night():      # 별이 하나씩 켜지고 이어진다
    x=buf(3.0)
    for i,f in enumerate((783.99,987.77,1174.7,1318.5,1567.98,1975.5,2349.3,2637.)):ding(x,.16+i*.115,f,.20+.012*i)
    for f,a in ((196,.26),(293.7,.22),(392,.16),(587.3,.10)):t=T(2.6);put(x,np.sin(2*np.pi*f*t+.5*np.sin(2*np.pi*.8*t))*np.interp(t,[0,.9,1.5,2.6],[0,.8,1,0])*a,.05)
    put(x,swish(2.4,3000,9000,67,((0,0),(.5,.6),(.62,1),(1,0)))*.05,0)
    for f in (1174.7,1567.98,2349.3):ding(x,1.18,f,.28)
    return room(x,.42,2.2)
def crystal():      # 수정이 자라난다
    x=buf(1.7);r=np.random.default_rng(8)
    for i in range(15):a=.72*i/15;f=1500*2**(r.choice([0,2,4,7,9,12])/12.);put(x,bell(T(.6),f,.16,((1,1.),(2.76,.5),(5.4,.25)))*np.minimum(1,T(.6)/.001)*(.10+.10*r.random()),a);put(x,noise(.012,band(3500,9500),90+i)*np.exp(-T(.012)/.003)*.16,a)
    for f in (739.99,1108.7,1480.):ding(x,.74,f,.26)
    return room(x,.30,1.5)
def plate():x=buf(.75);put(x,thump(.22,190,78,.045)*.95,.0);put(x,tone(.30,523.25,.060,((1,1),(2.76,.4),(5.4,.2)))*.32,.0);put(x,swish(.05,500,3800,71,((0,1),(1,0)))*.45,0);return room(x,.16,.7)
def star():x=buf(1.0);ding(x,0,1567.98,.46);ding(x,.045,2349.3,.24);put(x,swish(.06,3000,9000,72,((0,1),(1,0)))*.14,0);return room(x,.26,1.0)
def pop():x=buf(.45);put(x,drip(520,1250,.12,.030)*.9,0);put(x,swish(.03,1800,7000,73,((0,1),(1,0)))*.30,.06);sprinkle(x,.06,5,.16,74,.18,1200,3200);return room(x,.12,.4)
def skip():x=buf(.42);put(x,swish(.05,900,5200,75,((0,1),(1,0)))*.55,0);put(x,drip(700,1350,.10,.022)*.65,.004);sprinkle(x,.03,4,.14,76,.16);return room(x,.12,.4)
def reel():      # 낚싯줄이 차르르 감긴다
    x=buf(.62);t0=0.
    while t0<.46:put(x,tone(.02,2100+700*t0,.0035,((1,1),(1.9,.6)))*.38+noise(.02,band(2600,8000),80+int(t0*900))*np.exp(-T(.02)/.003)*.24,t0);t0+=.018
    ding(x,.47,1760.,.24);return room(x,.10,.5)
def meteor():      # 별똥별이 쌔액 날아와 박힌다
    x=buf(1.1);t=T(.30);put(x,np.sin(2*np.pi*np.cumsum(np.interp(t,[0,.3],[2600,900]))/SR)*np.interp(t,[0,.12,.27,.3],[0,.4,1,0])*.30,0);put(x,swish(.30,1200,8000,82,((0,0),(.85,1),(1,0)))*.55,0);put(x,thump(.20,220,90,.04)*.75,.26);ding(x,.26,1318.5,.36);ding(x,.29,1975.5,.22);return room(x,.24,.9)
def seal():x=buf(.55);put(x,thump(.18,200,92,.036)*.9,.02);put(x,swish(.08,200,1700,83,((0,1),(1,0)))*.55,.02);put(x,swish(.10,900,4200,84,((0,.4),(1,0)))*.22,.10);return room(x,.12,.45)
def ribbon():      # 두루마리가 펴지며 짧은 팡파르
    x=buf(2.3);put(x,swish(.24,700,5200,85,((0,0),(.4,1),(1,0)))*.40,0)
    def horn(f,at,d,g):t=T(d);y=np.tanh(sum(a*np.sin(2*np.pi*f*k*t+.12*np.sin(2*np.pi*5.4*t)*np.clip(t-.15,0,1)) for k,a in ((1,1),(2,.62),(3,.42),(4,.22),(5,.12)))*.8)*np.interp(t,[0,.018,.06,d-.09,d],[0,1,.78,.62,0]);put(x,y*g,at)
    for f,at,d in ((587.3,.10,.13),(587.3,.24,.10),(739.99,.35,.13),(880.,.49,.62)):horn(f,at,d,.34);horn(f/2,at,d,.20)
    for f in (587.3,739.99):horn(f,.49,.62,.18)
    ding(x,.50,1760.,.24);ding(x,.58,2349.3,.18);return room(x,.24,1.3)
def gift():x=buf(.6);put(x,drip(620,1100,.08,.020)*.5,0);ding(x,.03,1975.5,.30);return room(x,.16,.6)
def plop():x=buf(.95);put(x,drip(260,620,.20,.060)*.95,.01);put(x,swish(.16,300,2600,86,((0,1),(.3,.5),(1,0)))*.45,.0);put(x,thump(.18,150,82,.04)*.35,0);sprinkle(x,.12,12,.50,87,.16,600,2000);return room(x,.16,.6)
def thud():x=buf(.6);put(x,thump(.26,140,60,.055)*1.0,.01);put(x,swish(.09,240,2200,88,((0,1),(1,0)))*.55,.01);put(x,swish(.12,900,4200,89,((0,.6),(1,0)))*.20,.05);return room(x,.10,.4)
def back():      # 물로 돌아가는 소리와 꼬리 두 번
    x=buf(1.5);put(x,swish(.45,240,3800,91,((0,1),(.2,.8),(1,0)))*.65,0);put(x,drip(230,520,.20,.06)*.6,.02)
    for a in (.55,.72):put(x,swish(.10,500,3600,92+int(a*10),((0,0),(.2,1),(1,0)))*.34,a)
    sprinkle(x,.10,14,1.0,95,.13,600,2200);return room(x,.18,.8)
def thunder():
    x=buf(2.4);r=np.random.default_rng(9)
    for i in range(9):put(x,noise(.05,band(500,6500),100+i)*np.exp(-T(.05)/.012)*r.uniform(.4,1)*.8,.012*i+.02*r.random())
    put(x,swish(2.2,34,260,110,((0,0),(.03,1),(.2,.62),(.45,.4),(1,0)))*1.05,.03);put(x,thump(.6,82,34,.16)*.8,.03);return room(x,.30,1.8)
def glass():      # 유리 조각이 맞춰진다
    x=buf(1.9);r=np.random.default_rng(12)
    for i in range(30):a=.02+.78*r.random()**.8;f=r.choice([1760,2093,2349.3,2793.8,3136,3520.]);put(x,bell(T(.5),f,.10,((1,1.),(2.9,.6),(5.9,.3)))*np.minimum(1,T(.5)/.0008)*r.uniform(.05,.14),a);put(x,noise(.010,band(4000,10000),120+i)*np.exp(-T(.010)/.002)*.14,a)
    for f in (880,1318.5,1760,2637.):ding(x,.98,f,.24)
    put(x,thump(.20,170,80,.04)*.5,.98);return room(x,.30,1.5)
def hole():      # 검은 구멍이 빨아들이고, 쿵 닫힌다
    x=buf(2.6);t=T(1.25);put(x,np.sin(2*np.pi*np.cumsum(np.interp(t,[0,1.25],[46,132]))/SR+1.4*np.sin(2*np.pi*7*t))*np.interp(t,[0,.3,1.1,1.25],[0,.6,1,0])*.75,0);put(x,swish(1.25,200,3600,130,((0,0),(.5,.35),(.96,1),(1,0)))*.40,0);put(x,thump(.70,92,30,.20)*1.1,1.19);put(x,swish(.7,60,900,131,((0,1),(1,0)))*.45,1.19);ding(x,1.22,311.1,.30);return room(x,.34,1.9)
def lamp():      # 불이 툭 꺼지고, 등불이 흔들린다
    x=buf(1.9);put(x,tone(.05,1400,.006)*.55+noise(.05,band(1500,7000),132)*np.exp(-T(.05)/.005)*.5,0);t=T(1.2);put(x,np.sin(2*np.pi*60*t)*np.interp(t,[0,.02,.3,1.2],[0,.35,.12,0]),.02)
    for i,a in enumerate((.42,.80,1.14)):t=T(.34);put(x,np.sin(2*np.pi*np.cumsum(520+60*np.sin(2*np.pi*3.1*t+i))/SR)*np.interp(t,[0,.12,.34],[0,1,0])*.13,a)
    return room(x,.36,1.6)
ALL={'slap_s':(slap_s,-9),'slap_m':(slap_m,-6),'slap_l':(slap_l,-3),'flop':(flop,-11),'tape':(tape,-13),'latch':(latch,-12),'gate':(gate,-10),'line':(line,-8),'stamp':(stamp,-2),'crack':(crack,-4),'lens':(lens,-11),'wash':(wash,-8),'pillar':(pillar,-4),'night':(night,-6),'crystal':(crystal,-8),'plate':(plate,-6),'star':(star,-9),'pop':(pop,-9),'skip':(skip,-10),'reel':(reel,-11),'meteor':(meteor,-6),'seal':(seal,-6),'ribbon':(ribbon,-6),'gift':(gift,-10),'plop':(plop,-6),'thud':(thud,-5),'back':(back,-7),'thunder':(thunder,-3),'glass':(glass,-7),'hole':(hole,-3),'lamp':(lamp,-8)}
if __name__=='__main__':
    os.makedirs(sys.argv[1],exist_ok=True)
    for k,(f,peak) in ALL.items():
        if len(sys.argv)>2 and k not in sys.argv[2:]:continue
        x=f();e=np.nonzero(np.abs(x)>np.abs(x).max()*.004)[0][-1];x=x[:min(len(x),e+int(.02*SR))].copy();n=int(.02*SR);x[-n:]*=np.linspace(1,0,n);x=x/np.abs(x).max()*10**(peak/20.)
        subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3','%s/%s.ogg'%(sys.argv[1],k)],input=(np.clip(x,-1,1)*32767).astype('<i2').tobytes(),check=True);print(k,round(len(x)/SR,2),end=' ')
    print()
