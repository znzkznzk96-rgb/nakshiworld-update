"""탐험 전투 소리(v2.37). 모두 이 파일이 수식으로 만든다(남의 소리를 쓰지 않는다).
사용: python3 make_battle.py <저장할 폴더> [이름들]"""
import sys,os,subprocess,numpy as np
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','weather_sound'))
from make import SR,noise,band,room
def T(sec):return np.arange(int(sec*SR))/SR
def tone(t,f,shape=None):
    """시간마다 바뀌는 높이의 소리"""
    ph=2*np.pi*np.cumsum(np.broadcast_to(f,t.shape))/SR;return np.sin(ph) if shape is None else shape(ph)
def saw(ph):return 2*((ph/(2*np.pi))%1)-1
def bell(t,f,d,P=((1,1.),(2.76,.45),(5.4,.22),(8.9,.10))):return sum(a*np.sin(2*np.pi*f*m*t+m)*np.exp(-t/(d/m**.6)) for m,a in P)
def put(x,y,at):i=int(at*SR);k=min(len(y),len(x)-i);x[i:i+k]+=y[:k];return x
def thump(sec,f0,f1,d):t=T(sec);return tone(t,f1+(f0-f1)*np.exp(-t/.035))*np.exp(-t/d)*np.minimum(1,t/.0015)
def hit():
    t=T(.34);return room(np.tanh(thump(.34,230,78,.07)*1.2+noise(.34,band(500,3200),1)*np.exp(-t/.020)*.55),.10,.4)
def slash():
    t=T(.42);w=noise(.42,band(1400,5200,1.6),2)*np.interp(t,[0,.05,.11,.22],[0,1,.7,0]);w+=noise(.42,band(4200,9000),3)*np.interp(t,[0,.06,.16],[0,.7,0]);return room(w*.5+bell(np.maximum(0,t-.07),2350,.16)*(t>.07)*.16,.14,.6)
def heavy():
    t=T(.75);x=np.tanh(thump(.75,165,40,.20)*1.9);x+=noise(.75,band(140,1500),4)*np.exp(-t/.055)*.62+noise(.75,band(1800,5200),5)*np.exp(-t/.018)*.45;r=np.random.default_rng(6)
    for i in range(9):put(x,noise(.05,band(700,3400),20+i)*np.exp(-T(.05)/.010)*r.uniform(.08,.22),r.uniform(.09,.42))
    return room(x,.20,.9)
def shot():
    t=T(.26);return room(noise(.26,band(1800,7200),7)*np.exp(-t/.022)*.6+tone(t,260+760*np.exp(-t/.03))*np.exp(-t/.045)*.55,.12,.4)
def throw():
    t=T(.28);return noise(.28,band(700,2600,1.4),8)*np.interp(t,[0,.09,.27],[0,1,0])**1.4
def zap():
    n=int(.62*SR);t=T(.62);r=np.random.default_rng(9);g=np.repeat(r.random(n//160+1),160)[:n]>.42;x=noise(.62,band(1500,8800),10)*g*np.exp(-t/.17)*.75+np.sign(np.sin(2*np.pi*np.cumsum(92+40*np.repeat(r.random(n//400+1),400)[:n])/SR))*noise(.62,band(600,3600),11)*np.exp(-t/.13)*.5;return room(x+thump(.62,320,52,.10)*.9,.22,.9)
def splash():
    t=T(.62);x=noise(.62,band(420,2900),12)*np.interp(t,[0,.012,.10,.55],[0,1,.42,0])*.7;r=np.random.default_rng(13)
    for i in range(8):k=T(.07);put(x,tone(k,r.uniform(420,900)*(1+k*9))*np.sin(np.pi*k/.07)**2*r.uniform(.12,.3),r.uniform(.05,.42))
    return room(x+thump(.62,210,90,.05)*.5,.16,.6)
def guard():
    t=T(.80);return room(bell(t,498,.40,((1,1.),(1.48,.7),(2.31,.55),(3.47,.4),(5.2,.25)))*.5*np.minimum(1,t/.001)+noise(.80,band(2400,8000),14)*np.exp(-t/.012)*.6+thump(.8,240,120,.05)*.5,.20,.9)
def heal():
    x=np.zeros(int(1.15*SR))
    for i,f in enumerate((783.99,987.77,1318.5,1975.5)):t=T(.85-.09*i);put(x,bell(t,f,.42,((1,1.),(2,.22),(3.01,.10)))*np.minimum(1,t/.006)*.42,i*.085)
    return room(x,.32,1.3)
def charge():
    t=T(1.25);u=t/1.25;x=tone(t,72+150*u**1.6,saw)*.34+tone(t,(72+150*u**1.6)*1.504,saw)*.20;x=np.convolve(x,np.ones(14)/14,'same')*(.7+.3*np.sin(2*np.pi*(7+13*u)*t));return room((x+noise(1.25,band(300,2400),15)*u**2*.26)*np.interp(t,[0,.1,1.12,1.25],[0,.45,1,0]),.25,1.)
def roar():
    n=int(1.5*SR);t=T(1.5);r=np.random.default_rng(16);w=np.interp(t,np.linspace(0,1.5,46),r.uniform(-1,1,46));f=np.interp(t,[0,.18,.7,1.5],[78,126,96,58])*(1+.05*w);x=tone(t,f,saw)*.6+tone(t,f*.502,saw)*.5;x*=(1+.75*np.sign(np.sin(2*np.pi*27*t+2*w)));s=np.fft.rfft(x);q=np.fft.rfftfreq(n,1/SR);form=sum(a/(1+((q-c)/b)**2) for c,b,a in ((420,130,1.),(880,190,.62),(2100,420,.22),(130,90,.7)));x=np.fft.irfft(s*form,n)+noise(1.5,band(260,1700),17)*.16
    return room(np.tanh(x/np.std(x)*.62)*np.interp(t,[0,.05,.75,1.5],[0,1,.8,0]),.34,1.7)
def shatter():
    t=T(1.2);x=np.tanh(thump(1.2,150,34,.26)*1.6)*.9+noise(1.2,band(240,3600),18)*np.exp(-t/.10)*.5;r=np.random.default_rng(19)
    for i in range(20):k=T(.30);put(x,bell(k,r.uniform(1500,4600),.07)*r.uniform(.05,.16),.02+.42*r.random()**1.6)
    return room(x,.28,1.4)
def cast():
    t=T(.46);x=tone(t,430+820*(t/.46)**.7)*np.interp(t,[0,.05,.46],[0,.5,0])
    for i,f in enumerate((1568,2093,2637)):put(x,bell(T(.25),f,.10)*.16,.09+.05*i)
    return room(x,.26,.8)
def cut():
    t=T(.80);x=noise(.80,band(900,6800,1.5),21)*np.interp(t,[0,.10,.16,.50],[0,1,.35,0])*.55;put(x,bell(T(.62),1864.7,.30,((1,1.),(1.51,.5),(2.98,.4)))*.34,.12);return room(x+thump(.8,120,48,.16)*.8,.26,1.1)
def step():
    t=T(.24);return room(thump(.24,130,62,.055)+noise(.24,band(180,900),22)*np.exp(-t/.024)*.30,.10,.3)
def wave():
    t=T(1.25);return room(noise(1.25,band(170,1500),23)*np.interp(t,[0,.34,.62,1.25],[0,1,.75,0])**1.3*.75+noise(1.25,band(1800,6400),24)*np.interp(t,[0,.30,.55,1.2],[0,.35,.7,0])*.45+thump(1.25,90,42,.35)*.5,.22,1.1)
def win():
    x=np.zeros(int(2.1*SR))
    for at,L,f in ((0,.16,(523.25,659.25)),(.15,.16,(659.25,783.99)),(.30,.16,(783.99,1046.5)),(.47,1.1,(1046.5,1318.5,1568.,523.25))):
        for g in f:t=T(L+.35);y=(np.sin(2*np.pi*g*t)+.42*np.sin(4*np.pi*g*t)+.2*np.sin(6*np.pi*g*t))*np.minimum(1,t/.008)*np.exp(-t/(L*.9))*.26;put(x,y,at)
    return room(np.tanh(x*1.1),.30,1.6)
ALL={'hit':(hit,-3),'slash':(slash,-4),'heavy':(heavy,-1),'shot':(shot,-4),'throw':(throw,-6),'zap':(zap,-2),'splash':(splash,-4),'guard':(guard,-3),'heal':(heal,-4),'charge':(charge,-3),'roar':(roar,-1),'break':(shatter,-1),'cast':(cast,-6),'cut':(cut,-3),'step':(step,-6),'wave':(wave,-3),'win':(win,-3)}
if __name__=='__main__':
    for k,(f,peak) in ALL.items():
        if len(sys.argv)>2 and k not in sys.argv[2:]:continue
        x=f();x=x/np.abs(x).max()*10**(peak/20.);subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3','%s/%s.ogg'%(sys.argv[1],k)],input=(x*32767).astype('<i2').tobytes(),check=True);print('%-7s %.2f초 평균 %.1fdB'%(k,len(x)/SR,20*np.log10(np.sqrt((x**2).mean())+1e-9)))
