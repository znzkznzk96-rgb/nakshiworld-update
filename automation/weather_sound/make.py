"""낚시터 날씨·이벤트·겨루기 반전 소리(v2.36). 모두 이 파일이 수식으로 만든다(남의 소리를 쓰지 않는다).
사용: python3 make.py <저장할 폴더> [이름들]    되돌이 소리는 끝과 처음이 저절로 이어진다."""
import sys,os,subprocess,numpy as np
SR=32000
def noise(sec,shape,seed):
    """원하는 빛깔의 잡음. 주파수에서 만들어 끝과 처음이 이어진다. shape(f)=세기"""
    n=int(sec*SR);f=np.fft.rfftfreq(n,1/SR);r=np.random.default_rng(seed);s=shape(np.maximum(f,1.))*np.exp(2j*np.pi*r.random(len(f)));s[0]=0;x=np.fft.irfft(s,n);return x/np.std(x)
def band(lo,hi,p=2.):return lambda f:1/(1+(lo/f)**(2*p))**.5/(1+(f/hi)**(2*p))**.5/np.sqrt(f)
def wave(sec,k,ph=0.):t=np.arange(int(sec*SR))/SR;return np.sin(2*np.pi*(k/sec*t+ph))
def env(n,a,d):t=np.arange(n)/SR;return np.minimum(1,t/a)*np.exp(-np.maximum(0,t-a)/d)
def room(x,wet=.25,sec=1.4,seed=9,loop=False):
    n=int(sec*SR);r=np.random.default_rng(seed);h=r.standard_normal(n)*np.exp(-np.arange(n)/SR/(sec/5.5));h=np.convolve(h,np.ones(5)/5,'same');h/=np.sqrt((h**2).sum());m=len(x) if loop else len(x)+n
    y=np.fft.irfft(np.fft.rfft(x,m)*np.fft.rfft(h,m),m) if not loop else np.fft.irfft(np.fft.rfft(x)*np.fft.rfft(np.pad(h,(0,max(0,len(x)-n)))[:len(x)]),len(x));z=np.zeros(m);z[:len(x)]=x;return z*(1-wet)+y*wet
def wind():
    L=12.;a=noise(L,band(90,420),1);b=noise(L,band(420,1100,3.),2);c=noise(L,band(1500,4200),3);g=.55+.30*wave(L,2,.1)+.15*wave(L,5,.6);h=.5+.32*wave(L,3,.4)+.18*wave(L,7,.2);t=np.arange(int(L*SR))/SR
    f=560+150*wave(L,2,.3)+70*wave(L,5,.8);ph=2*np.pi*np.cumsum(f-f.mean()+round(f.mean()*L)/L)/SR;whistle=np.sin(ph)*np.clip(h,0,1)**3*(1+.5*noise(L,band(2,14),4))*.16
    return a*g*.62+b*np.clip(h,0,1)**1.6*.42+c*np.clip(h,0,1)**2*.10+whistle
def starfall():
    L=10.;n=int(L*SR);x=np.zeros(n);r=np.random.default_rng(7);S=[0,2,4,7,9]
    for i in range(120):
        f=1318.5*2**((S[r.integers(5)]+12*r.integers(0,2))/12);k=int(r.uniform(.35,1.1)*SR);t=np.arange(k)/SR;q=(np.sin(2*np.pi*f*t)+.45*np.sin(2*np.pi*f*2.76*t+.4)*np.exp(-t*9)+.2*np.sin(2*np.pi*f*5.4*t)*np.exp(-t*22))*np.exp(-t/r.uniform(.10,.30))*np.minimum(1,t*600)*r.uniform(.05,.24);p=r.integers(n);idx=(p+np.arange(k))%n;np.add.at(x,idx,q)
    return room(x,.42,1.8,loop=True)+noise(L,band(3000,8000),8)*.018
def flood():
    L=8.;a=noise(L,band(38,210),11);b=noise(L,band(300,1500),12);c=noise(L,band(2200,6000),13);g=.8+.2*wave(L,3)+.1*wave(L,8,.3);return a*.85*g+b*.34*(1.05-.2*wave(L,5,.2))+c*.10
def hum():
    L=8.;x=sum(a*wave(L,round(f*L),p) for f,a,p in ((55,.5,0),(55.5,.4,.3),(82.5,.28,.1),(110,.20,.5),(165.3,.08,.2),(220.6,.05,.7)));return x*(.8+.2*wave(L,2))+noise(L,band(30,120),21)*.34+noise(L,band(500,1400,3),22)*.03*(1+wave(L,3,.5))
def siren():
    x=np.zeros(int(3.4*SR));t=np.arange(len(x))/SR
    f=np.interp(t,[0,.9,1.5,1.7,2.6,3.3,3.4],[260,560,560,300,590,560,300]);ph=2*np.pi*np.cumsum(f)/SR;v=np.interp(t,[0,.25,1.4,1.7,1.95,3.0,3.4],[0,1,1,.25,1,.9,0]);y=np.tanh((np.sin(ph)+.5*np.sin(2*ph+.3)+.33*np.sin(3*ph)+.12*np.sin(5*ph))*1.3)*v
    s=np.fft.rfft(y);q=np.fft.rfftfreq(len(y),1/SR);y=np.fft.irfft(s/(1+(q/1700)**4)**.5,len(y));return room(y,.45,2.2)
def bless():
    x=np.zeros(int(3.6*SR));S=[523.25,659.25,783.99,1046.5,1318.5,1568]
    for i,f in enumerate(S):
        k=int((3.4-i*.13)*SR);p=int(i*.13*SR);t=np.arange(k)/SR;q=sum(a*np.sin(2*np.pi*f*m*t+i) for m,a in ((1,1),(2,.4),(3,.16),(4.2,.07)))*np.minimum(1,t/.02)*np.exp(-t/1.0);x[p:p+k]+=q*.26
    return room(x,.40,2.4)
def tear():
    n=int(2.8*SR);t=np.arange(n)/SR;f=70+240*np.clip(t/1.1,0,1)**2;ph=2*np.pi*np.cumsum(f)/SR;v=np.interp(t,[0,.9,1.15,2.8],[.1,1,.55,0]);rip=noise(2.8,band(700,5200),31)*np.interp(t,[0,.8,1.12,1.5,2.8],[0,.35,1,.18,0])*(1+.8*np.sign(np.sin(2*np.pi*47*t)));boom=np.sin(2*np.pi*np.cumsum(np.interp(t,[0,1.1,1.12,2.8],[0,0,92,34]))/SR)*np.interp(t,[0,1.1,1.13,2.8],[0,0,1,0])**1.4
    return room(np.sin(ph+2.2*np.sin(ph*.5))*v*.34+rip*.30+boom*.95,.30,1.8)
def blackout():
    n=int(2.4*SR);t=np.arange(n)/SR;r=np.random.default_rng(5);x=np.zeros(n)
    for p,a in ((0,.8),(.16,.5),(.42,.9),(.52,.4),(.80,1.)):
        k=int(.09*SR);i=int(p*SR);q=r.standard_normal(k)*np.exp(-np.arange(k)/SR/.012)*a;x[i:i+k]+=np.diff(q,prepend=0)
    f=np.interp(t,[0,.8,2.4],[120,118,22]);ph=2*np.pi*np.cumsum(f)/SR;v=np.interp(t,[0,.05,.8,2.2,2.4],[0,.6,.7,.12,0]);x+=np.tanh(np.sin(ph)*2+.8*np.sin(2*ph))*v*.42;k=int(.5*SR);i=int(.80*SR);x[i:i+k]+=np.sin(2*np.pi*np.interp(np.arange(k)/SR,[0,.5],[96,38])*np.arange(k)/SR)*np.exp(-np.arange(k)/SR/.13)*1.1
    return room(x,.26,1.5)
def eclipse():
    n=int(4.2*SR);t=np.arange(n)/SR;x=np.zeros(n)
    for f,a,d in ((65.4,.8,0),(98,.55,.1),(130.8,.45,.2),(196,.30,.5),(311.1,.20,.9),(466.2,.12,1.3)):x+=a*np.sin(2*np.pi*f*t+np.sin(2*np.pi*.7*t)*.4)*np.clip((t-d)/1.6,0,1)*np.exp(-np.maximum(0,t-2.6)/.7)
    return room(x+noise(4.2,band(40,160),41)*np.clip(t/2,0,1)*np.exp(-np.maximum(0,t-2.5)/.6)*.25,.42,2.6)
def surge():
    n=int(2.6*SR);t=np.arange(n)/SR;v=np.interp(t,[0,.9,1.3,2.6],[0,.55,1,0]);return room(noise(2.6,band(45,260),51)*v*.8+noise(2.6,band(500,3600),52)*v**2*.34+np.sin(2*np.pi*np.cumsum(np.interp(t,[0,1.2,1.3,2.6],[30,58,64,28]))/SR)*v*.7,.22,1.6)
# ── 겨루기 반전
def rush():
    n=int(1.0*SR);t=np.arange(n)/SR;v=np.interp(t,[0,.55,.72,1.],[0,.7,1,0])**1.6;return room(noise(1.,band(60,320),61)*v*.8+noise(1.,band(700,3000),62)*v**2*.35+np.sin(2*np.pi*np.cumsum(np.interp(t,[0,.7,1],[38,120,60]))/SR)*v*.6,.16,1.)
def chomp():
    n=int(1.3*SR);t=np.arange(n)/SR;r=np.random.default_rng(3);x=np.sin(2*np.pi*np.cumsum(np.interp(t,[0,.05,.4],[190,70,36]))/SR)*np.exp(-t/.12)*1.2
    for p,a in ((0,1.),(.018,.7),(.041,.5)):
        k=int(.05*SR);i=int(p*SR);q=r.standard_normal(k)*np.exp(-np.arange(k)/SR/.008)*a;x[i:i+k]+=np.convolve(q,np.ones(3)/3,'same')
    return room(x+noise(1.3,band(300,1800),64)*np.exp(-t/.10)*.35,.20,1.2)
def swallow():
    n=int(.9*SR);x=np.zeros(n)
    for p,f0,f1,d,a in ((.0,330,120,.13,1.),(.17,260,88,.17,.9)):
        k=int(d*SR);t=np.arange(k)/k;f=f0*(f1/f0)**(t**.7);ph=2*np.pi*np.cumsum(f)/SR;q=(np.sin(ph)+.5*np.sin(2*ph)*np.exp(-t*3)+.25*np.sin(3*ph)*np.exp(-t*5))*np.sin(np.pi*np.minimum(1,t*1.02))**.6*a;i=int(p*SR);x[i:i+k]+=q
    return room(np.tanh(x*1.4),.18,.8)
def whale():
    n=int(3.6*SR);t=np.arange(n)/SR;f=np.interp(t,[0,.5,1.5,2.2,3.2,3.6],[92,118,150,96,74,70])*(1+.012*np.sin(2*np.pi*5.2*t));ph=2*np.pi*np.cumsum(f)/SR;v=np.interp(t,[0,.4,1.6,2.8,3.6],[0,.9,1,.5,0]);x=(np.sin(ph)+.5*np.sin(2*ph+.4)+.32*np.sin(3*ph)+.12*np.sin(5*ph))*v
    return room(x*.7+noise(3.6,band(28,110),71)*v*.35,.55,3.)
def awaken():
    n=int(2.4*SR);t=np.arange(n)/SR;x=np.zeros(n)
    for i,f in enumerate((392,523.25,659.25,783.99,1046.5,1318.5,1568,2093)):
        p=int((.10+.13*i)*SR);k=n-p;q=np.arange(k)/SR;x[p:]+=(np.sin(2*np.pi*f*q)+.3*np.sin(4*np.pi*f*q))*np.minimum(1,q/.01)*np.exp(-q/.35)*.20
    v=np.interp(t,[0,1.25,1.3,2.4],[0,1,0,0]);x+=noise(2.4,band(1200,7000),81)*v**2*.30;b=np.maximum(0,t-1.3);x+=(t>1.3)*(np.sin(2*np.pi*np.cumsum(np.interp(b,[0,.4],[150,44]))/SR)*np.exp(-b/.22)*.9+noise(2.4,band(400,6000),82)*np.exp(-b/.10)*.4)
    return room(x,.32,2.)
def chest():
    n=int(1.8*SR);x=np.zeros(n);r=np.random.default_rng(4)
    for p,f,a in ((0,180,1.),(.07,240,.6)):
        k=int(.18*SR);q=np.arange(k)/SR;x[int(p*SR):int(p*SR)+k]+=np.sin(2*np.pi*f*q)*np.exp(-q/.03)*a+r.standard_normal(k)*np.exp(-q/.008)*.5*a
    for i in range(16):
        f=r.choice([1760,2093,2349,2637,3136]);p=int((.16+.055*i+r.uniform(0,.02))*SR);k=int(.4*SR);q=np.arange(min(k,n-p))/SR;x[p:p+len(q)]+=(np.sin(2*np.pi*f*q)+.5*np.sin(2*np.pi*f*2.41*q))*np.exp(-q/.07)*.22
    return room(x,.26,1.3)
def paw():
    n=int(.9*SR);x=np.zeros(n);r=np.random.default_rng(6)
    for p in (0.,.24):
        k=int(.22*SR);q=np.arange(k)/SR;i=int(p*SR);x[i:i+k]+=np.sin(2*np.pi*np.cumsum(np.interp(q,[0,.04,.2],[420,240,130]))/SR)*np.exp(-q/.06)+np.convolve(r.standard_normal(k),np.ones(6)/6,'same')*np.exp(-q/.016)*.9
    return room(np.tanh(x*1.2),.15,.7)
def golden():
    x=np.zeros(int(2.6*SR));r=np.random.default_rng(8)
    for i,f in enumerate((1046.5,1318.5,1568,2093,2637,3136)):
        for d in (0,.62):
            p=int((d+.06*i)*SR);q=np.arange(len(x)-p)/SR;x[p:]+=(np.sin(2*np.pi*f*q)+.35*np.sin(2*np.pi*f*2.76*q)*np.exp(-q*6))*np.minimum(1,q/.004)*np.exp(-q/.45)*.18
    return room(x,.40,2.2)
ALL={'rush':(rush,-2),'chomp':(chomp,-1),'swallow':(swallow,-2),'whale':(whale,-2),'awaken':(awaken,-2),'chest':(chest,-2),'paw':(paw,-2),'golden':(golden,-2),'wind':(wind,-3),'starfall':(starfall,-3),'flood':(flood,-3),'hum':(hum,-3),'siren':(siren,-3),'bless':(bless,-2),'tear':(tear,-2),'blackout':(blackout,-2),'eclipse':(eclipse,-2),'surge':(surge,-2)}
if __name__=='__main__':
    for k,(f,peak) in ALL.items():
        if len(sys.argv)>2 and k not in sys.argv[2:]:continue
        x=f();x=x/np.abs(x).max()*10**(peak/20.);p=subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3','%s/%s.ogg'%(sys.argv[1],k)],input=(x*32767).astype('<i2').tobytes());print(k,round(len(x)/SR,2),'초',round(20*np.log10(np.sqrt((x**2).mean())),1),'dB',os.path.getsize('%s/%s.ogg'%(sys.argv[1],k))//1024,'KB')
