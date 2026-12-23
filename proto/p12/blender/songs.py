# Six short dance loops, all written here from scratch (no samples, no covers). Run: Blender -b -P songs.py
import os, numpy as np, aud
HERE=os.path.dirname(os.path.abspath(__file__))+"/"; OUT=HERE+"../snd/"; SR=32000; rng=np.random.default_rng(4)
hz=lambda m:440*2**((m-69)/12)
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(1,t/max(a,1e-4))*np.exp(-t/d)
def saw(f,n,det=0): t=np.arange(n)/SR; return 2*((f*(1+det)*t+rng.random())%1)-1
def sq(f,n,w=.5): return np.where((f*np.arange(n)/SR)%1<w,1.,-1.)
def sin(f,n): return np.sin(2*np.pi*f*np.arange(n)/SR)
def lp(x,fc):   # one pole twice, in the frequency domain (loops stay seamless)
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X/(1+(f/fc)**2)**1.0,len(x))
def hp(x,fc): X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X*(f/fc)**2/(1+(f/fc)**2),len(x))
def kick(p=1.0): n=int(.32*SR); t=np.arange(n)/SR; return np.sin(2*np.pi*(46*t+9*(1-np.exp(-t*34))))*np.exp(-t*9)*p+.25*np.exp(-t*400)
def clap(): n=int(.22*SR); t=np.arange(n)/SR; x=hp(rng.standard_normal(n),900); e=sum(np.exp(-np.maximum(0,t-d)*90)*(t>=d) for d in(0,.011,.022))+.7*np.exp(-t*20); return x*e*.30
def hat(o=False): n=int((.20 if o else .06)*SR); return hp(rng.standard_normal(n),6500)*env(n,.0005,.07 if o else .018)*.33
def shake(): n=int(.07*SR); t=np.arange(n)/SR; return hp(rng.standard_normal(n),5000)*np.sin(np.pi*np.minimum(1,t/.07))**2*.22
def rim(): n=int(.07*SR); return (sin(1700,n)+sin(2480,n)*.6)*env(n,.0005,.012)*.32
def logd(m,l=.42): n=int(l*SR); t=np.arange(n)/SR; f=hz(m); ph=2*np.pi*np.cumsum(f*(1+1.6*np.exp(-t*55)))/SR; return np.tanh(2.4*(np.sin(ph)+.35*np.sin(2*ph)*np.exp(-t*14)))*np.exp(-t*5.2)*.62
def bass(m,l,kind="saw"): n=int(l*SR); x=lp(saw(hz(m),n) if kind=="saw" else sq(hz(m),n),520 if kind=="saw" else 700); return (x+.5*sin(hz(m),n))*env(n,.004,l*.8)*np.minimum(1,(n-np.arange(n))/300)*.45
def chord(ms,l,fc=2600,d=.25,det=.006): n=int(l*SR); x=sum(saw(hz(m),n,s*det) for m in ms for s in(-1,1)); return lp(x,fc)*env(n,.004,d)*np.minimum(1,(n-np.arange(n))/300)*.085
def pluck(m,l=.25,w=.25,v=.20): n=int(l*SR); return (sq(hz(m),n,w)*.6+sin(hz(m)*2,n)*.4)*env(n,.002,l*.42)*v
def bell(m,l=.6,v=.20): n=int(l*SR); return np.sin(2*np.pi*hz(m)*np.arange(n)/SR+2.2*sin(hz(m)*3.5,n)*env(n,.001,.12))*env(n,.002,.24)*v
def hey(m,l=.24,v=.35):   # a toy crowd shout: three formants over a buzzy note
    n=int(l*SR); x=sum(saw(hz(m)*k,n) for k in(1,1.012,.988,1.5)); X=np.fft.rfft(x); f=np.fft.rfftfreq(n,1/SR); g=sum(a*np.exp(-((f-c)/b)**2) for c,b,a in((560,120,1),(1750,190,.8),(2600,260,.4))); return np.fft.irfft(X*g,n)*env(n,.012,.13)*v
def song(name,bpm,bars,fill):
    st=60/bpm/4; N=int(round(bars*16*st*SR)); mix=np.zeros(N); duck=np.ones(N)
    def put(step,x,g=1.0,bus=None):
        i=int(round(step*st*SR))%N; idx=(i+np.arange(len(x)))%N; np.add.at(bus if bus is not None else mix,idx,x*g)
    mus=np.zeros(N); fill(put,mus,st)
    k=np.zeros(N)
    for s in KS: i=int(round(s*st*SR))%N; n=int(.22*SR); k[(i+np.arange(n))%N]=np.maximum(k[(i+np.arange(n))%N],1-np.arange(n)/n)
    mus*=1-.62*k; d=int(.75*4*st*SR/4)*1; wet=lp(np.roll(mus,3*int(st*SR))*.22+np.roll(mus,6*int(st*SR))*.10,3000); x=mix+mus+wet; x=np.tanh(x*1.25/ max(.5,np.percentile(np.abs(x),99.7)))*.86
    f=OUT+"d_%s.ogg"%name; aud.Sound.buffer(x.astype(np.float32).reshape(-1,1),SR).write(f,SR,1,aud.FORMAT_S16,aud.CONTAINER_OGG,aud.CODEC_VORBIS,72000); print("SONG",name,bpm,round(N/SR,3),os.path.getsize(f))
KS=[]
def drums(put,kicks,claps,hats,ohats=(),bars=8,sh=False):
    global KS; KS=[b*16+s for b in range(bars) for s in kicks]
    for b in range(bars):
        [put(b*16+s,kick()) for s in kicks]; [put(b*16+s,clap()) for s in claps]; [put(b*16+s,hat(),.8+.2*(s%4==2)) for s in hats]; [put(b*16+s,hat(True)) for s in ohats]
        if sh: [put(b*16+s,shake(),1 if s%4==2 else .6) for s in range(16)]
B=8
def shuffle(put,m,st):   # melbourne bounce for the running man
    drums(put,(0,4,8,12),(4,12),(),(2,6,10,14))
    for b in range(B):
        r=[45,45,41,43][b//2%4]; [put(b*16+s,bass(r-12+(12 if s%4==3 else 0),st*1.6),1.1,m) for s in range(16) if s%4]
        for s,n in zip((0,3,6,8,11,14),(0,0,3,7,5,3)): put(b*16+s,pluck(69+n+(r-45 if b%4>1 else 0),.22,.5),1.2,m)
        if b%2: put(b*16+12,hey(64),1)
def club(put,m,st):   # house organ, hands up
    drums(put,(0,4,8,12),(4,12),(0,3,7,8,11,15),(2,6,10,14))
    for b in range(B):
        r,c=[(41,(60,65,68,72)),(44,(60,63,68,72)),(39,(58,63,67,70)),(36,(58,60,63,67))][b%4]; [put(b*16+s,chord(c,st*2.4,3400,.16),1.25,m) for s in(0,3,6,10,13)]; [put(b*16+s,bass(r,st*2,"sq"),1,m) for s in(2,6,10,14,15)]
        if b>3: [put(b*16+s,bell(c[q%4]+12,.4),1,m) for q,s in enumerate((0,3,6,9,12,14))]
        if b in(3,7): [put(b*16+s,hey(67),.9) for s in(8,12)]
def idol(put,m,st):   # bright idol pop: bells, claps, a hook to sing along
    drums(put,(0,6,8,14),(4,12),(0,2,4,6,8,10,12,14,15)); H=[76,79,83,81,79,76,74,76, 74,78,81,83,81,78,76,74]
    for b in range(B):
        r,c=[(36,(60,64,67,71)),(43,(59,62,67,71)),(45,(60,64,69,72)),(41,(60,65,69,72))][b%4]; put(b*16,chord(c,st*12,1900,.7),1.1,m); [put(b*16+s,bass(r,st*2.4),1.1,m) for s in(0,3,6,8,11,14)]
        for q,s in enumerate((0,2,4,7,8,10,12,14)): put(b*16+s,bell(H[(b%2)*8+q]+(1 if False else 0)-(2 if b%4==3 else 0),.5),1.2,m)
        if b%2: put(b*16+14,hey(72,.18),.9)
def sync(put,m,st):   # hard idol performance: stomp, brass stabs, half time clap
    drums(put,(0,3,8,10,11),(4,12),(0,2,4,6,8,10,12,13,14,15))
    for b in range(B):
        [put(b*16+s,bass(n,st*2.6,"sq"),1.25,m) for s,n in((0,33),(3,33),(6,36),(8,33),(11,38),(14,31))]; [put(b*16+s,chord((57,60,64,69),st*2,2800,.12),1.6,m) for s in((0,3,6) if b%2==0 else (0,3,6,10,12,14))]
        [put(b*16+s,pluck(n,.16,.12),1,m) for s,n in((8,81),(9,80),(10,81),(11,76))] if b%2==0 else None
        [put(b*16+s,hey(57,.2),1.1) for s in((12,) if b%4<3 else (8,10,12,14))]
def waack(put,m,st):   # disco strings
    drums(put,(0,4,8,12),(4,12),(0,1,3,4,5,7,8,9,11,12,13,15),(2,6,10,14))
    for b in range(B):
        r,c=[(45,(64,69,72,76)),(38,(65,69,74,77)),(43,(62,67,71,74)),(36,(64,67,72,76))][b%4]; [put(b*16+s,bass(r+(12 if (s//2)%2 else 0),st*1.7),1.1,m) for s in range(0,16,2)]
        [put(b*16+s,chord(c,st*1.6,4200,.10),1.1,m) for s in(2,3,6,10,11,14)]; L=[76,74,72,71,69,71,72,74] if b%2 else [69,72,76,77,76,72,74,76]; [put(b*16+2*q,pluck(n+12,.24,.5),.8,m) for q,n in enumerate(L)]
def piano(put,m,st):   # amapiano: shaker, rim, the log drum
    drums(put,(0,4,8,12),(),(),(),sh=True)
    for b in range(B):
        [put(b*16+s,rim()) for s in(3,6,11,14)]; r,c=[(33,(60,64,67,71)),(33,(59,64,67,72)),(38,(60,65,69,72)),(28,(59,62,67,71))][b%4]; [put(b*16+s,chord(c,st*3,1500,.4),1.3,m) for s in(0,6,12)]
        for s,o in((3,0),(6,0),(7,7),(10,0),(11,12),(14,5)) if b%2==0 else ((2,0),(3,0),(6,7),(8,0),(10,3),(11,0),(13,7),(14,12)): put(b*16+s,logd(r+o),1.0)
        if b%4==3: put(b*16+8,hey(64),.7)
for a in(("shuffle",128,8,shuffle),("club",126,8,club),("idol",124,8,idol),("sync",112,8,sync),("waack",118,8,waack),("piano",112,8,piano)): song(*a)
