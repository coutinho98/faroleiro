# Sintetiza os sons do jogo (tudo original). python3 ferramentas/sons.py
import numpy as np,wave,os
SR=32000; D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','som'); r=np.random.RandomState(1)
def grava(n,x,pico=.8):
    x=x/np.abs(x).max()*pico; w=wave.open(f'{D}/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
t_=lambda s: np.arange(int(s*SR))/SR
def lp(x,k): return np.convolve(x,np.ones(k)/k,'same')
def ruido(s): return r.rand(int(s*SR))*2-1
t=t_(12); z=np.fft.rfft(ruido(12)); f=np.fft.rfftfreq(len(t),1/SR); z*=1/(1+(f/500)**1.6); m=np.fft.irfft(z,len(t)); grava('mar',m*(.55+.3*np.sin(2*np.pi*t/6)+.15*np.sin(2*np.pi*t/4)),.5)
t=t_(2); c=ruido(2)*(np.repeat(r.rand(400),160)>.86)+lp(ruido(2),6)*.5; grava('queima',c,.5)
t=t_(.35); grava('morde',np.sin(2*np.pi*(150*np.exp(-t*9)+45)*t)*np.exp(-t*9)+ruido(.35)*np.exp(-t*45)*.8)
t=t_(.7); grava('cinza',lp(ruido(.7),4)*np.exp(-t*5)+.4*np.sin(2*np.pi*(600-500*t)*t)*np.exp(-t*7),.6)
def flauta(f,s,v=1):
    t=t_(s); vib=1+.006*np.sin(2*np.pi*5.5*t)*np.minimum(t*4,1); ph=2*np.pi*np.cumsum(f*vib)/SR
    return v*(np.sin(ph)+.28*np.sin(2*ph)+.12*np.sin(3*ph)+.05*lp(ruido(s),3)[:len(t)])*np.minimum(t/.025,1)*np.minimum((s-t)/.05,1)
hz=lambda n: 440*2**((n-69)/12)
grava('coroa',np.concatenate([flauta(hz(n),.09) for n in(79,83,86,91)]),.5); grava('barril',np.concatenate([flauta(hz(n),.1) for n in(67,71,74)]),.5); grava('fecha',flauta(hz(55),.18)*np.exp(-t_(.18)*9),.5)
# baiao noturno: zabumba, triangulo e pifano (sol mixolidio com quarta aumentada)
b=60/92; bars=8; total=int(bars*2*b*SR); mix=np.zeros(total)
def poe(x,beat,v):
    i=int(beat*b*SR)%total; n=min(len(x),total-i); mix[i:i+n]+=x[:n]*v
    if n<len(x): mix[:len(x)-n]+=x[n:]*v
t=t_(.4); grave=np.sin(2*np.pi*(52+40*np.exp(-t*30))*t)*np.exp(-t*8); t=t_(.08); bac=ruido(.08)*np.exp(-t*60)
def tri(ab): t=t_(.35 if ab else .06); return sum(np.sin(2*np.pi*f*t) for f in(5230,7410,9120))*np.exp(-t*(9 if ab else 60))
for k in range(bars):
    for q in(0,.75): poe(grave,k*2+q,1.0 if q==0 else .75)
    poe(bac,k*2+1.5,.35); poe(grave,k*2+1.5,.3)
    for q in range(8): poe(tri(q%4==2),k*2+q*.25,.055 if q%4==2 else .035)
    raiz=(43,43,41,43,43,46,48,43)[k]; poe(flauta(hz(raiz),1.9*b)*.6,k*2,.35); poe(flauta(hz(raiz+7),1.9*b)*.4,k*2,.3)
mel=[(0,67,.5),(.5,71,.5),(1,74,.75),(1.75,73,.25),(2,74,1.5),(4,77,.5),(4.5,76,.5),(5,74,.5),(5.5,72,.5),(6,71,1.5),(8,67,.5),(8.5,71,.5),(9,74,.5),(9.5,77,.5),(10,79,1),(11,77,.5),(11.5,74,.5),(12,76,.75),(12.75,74,.25),(13,73,.5),(13.5,71,.5),(14,67,1.75)]
for q,n,d in mel: poe(flauta(hz(n),d*b*.95),q,.32); poe(flauta(hz(n),d*b*.95),q+.75,.07)
grava('baiao',mix,.6)
# acoes do faroleiro
t=t_(.22); v=lp(ruido(.22),5)*np.sin(np.pi*t/.22)**2; grava('remo',v,.5)
t=t_(.25); grava('pancada',np.sin(2*np.pi*(240*np.exp(-t*20)+90)*t)*np.exp(-t*16)+lp(ruido(.25),3)*np.exp(-t*50),.8)
t=t_(.16); grava('martelo',(np.sin(2*np.pi*820*t)+.6*np.sin(2*np.pi*1370*t))*np.exp(-t*38)+ruido(.16)*np.exp(-t*120),.5)
