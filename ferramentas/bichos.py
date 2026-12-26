# Bichos desenhados so para o jogo, com as mesmas goivas do sprites.py: piaba, peixao (o Rei-Peixe sem coroa) e o Rei do Mar.
# Cada funcao devolve (claros, escuros, tags, duracoes, extra). Quem chama e o arte.py.
import math,random
import numpy as np
import sprites as sp
from sprites import K,N,P,R,A,noite,smooth,flat,olho

class G(sp.S):
    """Prancha com escala: desenha em unidades pequenas e entalha em tamanho f."""
    def __init__(s,w,h,names=('x',),f=1.): s.f,s.w0,s.h0=f,w,h; super().__init__(round(w*f),round(h*f),names)
    def e(s,p): return [(x*s.f,y*s.f) for x,y in p]
    def g(s,w): return w if w<2 else max(1,round(w*s.f))
    def poly(s,p,c,o=None): super().poly(s.e(p),c,o)
    def el(s,x,y,rx,ry,c,o=None): super().el(x*s.f,y*s.f,rx*s.f,ry*s.f,c,o)
    def ln(s,p,c,w=1): super().ln(s.e(p),c,s.g(w))
    def arc(s,x,y,rx,ry,a,b,c,w=1): super().arc(x*s.f,y*s.f,rx*s.f,ry*s.f,a,b,c,s.g(w))
    def pt(s,p,c): super().pt(s.e(p),c)
    def dentro(s,forma,draw):
        t=G(s.w0,s.h0,f=s.f); t.L['x'].paste(s.L[s.n]); draw(t); m=G(s.w0,s.h0,f=s.f); m.poly(forma,255); s.L[s.n].paste(t.L['x'],mask=m.L['x'])

def escuro(a,seed,acende=('olho',)):
    F=flat(a); D=noite(F,smooth(seed,3,*F.shape))
    for n in acende: o=a[n]; D[o>0]=o[o>0]
    return D

def queimar(base,seed,passos,durs):
    """o papel do bicho arde de cima para baixo e vira cinza"""
    h,w=base['corpo'].shape; T=flat(base)>0; Y=np.mgrid[0:h,0:w][0]; r=random.Random(seed); fr,es=[],[]
    z=smooth(seed,max(5,h//9),h,w)*.6+smooth(seed+1,4,h,w)*.2+(Y/h)*.42
    for i,q in enumerate(passos):
        out={}
        for n,a in base.items():
            a=a.copy(); on=a>0; a[on&(z<q+.08)]=K; a[on&(z<q+.055)]=R; a[on&(z<q+.025)]=A; a[on&(z<q)]=0; out[n]=a
        if i>len(passos)-3: out['olho'][:]=0
        c=out['olho']; ed=np.argwhere(T&(z<q)&(z>q-.2))
        for _ in range(min(w//7,len(ed))):
            y,x=ed[r.randrange(len(ed))]; y-=r.randint(2,12); x+=r.randint(-3,3)
            if 0<=y<h-1 and 0<=x<w-1: c[y:y+1+h//90,x:x+1+(r.random()<.5)]=r.choice((K,R,A))
        F=flat(out); D=noite(F,smooth(seed,3,h,w)); m=(F>=R)&(z<q+.055); D[m]=F[m]; fr.append(F); es.append(D)
    return fr,es,list(durs)

# piaba 48x40, olha para a direita, pes em y=38
def piaba():
    fr,es=[],[]; base=None
    def um(a,mord=None):
        s=G(48,40,('perna_tras','cauda','corpo','boca','olho','perna_frente')); b=round(math.sin(2*a)) if mord is None else (0,1,-1,0)[mord]; ox=0 if mord is None else (-2,-3,4,1)[mord]
        cy=17+b; h=lambda p:[(x+ox,cy+y) for x,y in p]; t=round(math.sin(a)*2)
        def perna(hx,ph,longe):
            k=mord is None; fx=hx+math.cos(ph)*5*k; fy=36-max(0,math.sin(ph))*4*k; hx+=ox; kx=(hx+fx)/2+3; ky=(cy+7+fy)/2
            s.ln([(hx,cy+6),(kx,ky),(fx,fy)],K,5 if not longe else 4); s.poly([(fx-3,fy-1),(fx+2,fy-1),(fx+7,fy+1),(fx+7,fy+2),(fx-3,fy+2)],K)
            if not longe: s.ln([(hx,cy+7),(kx,ky),(fx,fy)],P,2); s.ln([(fx-1,fy+1),(fx+5,fy+1)],P)
        s.on('perna_tras'); perna(27,a+math.pi,1)
        s.on('cauda'); s.poly(h([(13,-1),(3,-9+t),(6,-1+t),(2,8+t),(13,3)]),R,K); s.ln(h([(12,0),(5,-6+t)]),K); s.ln(h([(12,1),(5,5+t)]),K); s.poly(h([(18,-7),(21,-14),(25,-9),(29,-13),(31,-7)]),R,K)
        c=h([(9,0),(15,-6),(24,-9),(33,-8),(40,-3),(43,1),(40,5),(33,9),(23,9),(14,5)]); s.on('corpo'); s.poly(c,P,K)
        def f(d):
            for r in range(4):
                for q in range(5): d.arc(13+q*4+(r%2)*2+ox,cy-6+r*4,2,3,0,180,K)
            d.pt([(x+ox,cy+y) for y in range(5,10) for x in range(12,30) if (x+y*2)%4<2],K); d.ln(h([(29,-10),(31,-2),(29,10)]),R,2)
        s.dentro(c,f); s.ln(c+c[:1],K)
        s.on('boca'); j=2 if mord is None else (2,7,8,2)[mord]
        if j>4: s.poly(h([(34,3),(43,0),(44,j-1),(38,j+2)]),K); [s.pt(h([(x,3),(x,4)]),P) for x in(37,39,41)]; s.pt(h([(38,j),(40,j)]),P)
        else: s.ln(h([(35,5),(39,4),(42,2)]),K); s.pt(h([(37,5),(39,5)]),K)
        s.on('olho'); olho(s,36+ox,cy-3,4.5,4,1,0,R,False)
        s.on('perna_frente'); perna(23,a,0); return s.arr()
    for i in range(6): d=um(i*math.pi/3); base=base or d; fr.append(flat(d)); es.append(escuro(d,21))
    for i in range(4): d=um(0,i); fr.append(flat(d)); es.append(escuro(d,21))
    f,e,q=queimar(base,31,(.32,.48,.64,.8,.98),(.08,.08,.08,.09,.11)); return fr+f,es+e,dict(andar=[0,5],morder=[6,9],queimar=[10,14]),[.09]*6+[.12,.18,.1,.14]+q,{}

# o Rei-Peixe de antes, agora plebeu: mesmas camadas, sem a coroa
def peixao():
    pego={}; antes=sp.save; sp.save=lambda n,f,e,t,d: pego.update(f=f,d=d)
    try: sp.peixe()
    finally: sp.save=antes
    for a in pego['f']: a['coroa'][:]=0
    andar=pego['f'][:13]; f,e,q=queimar(andar[0],12,(.3,.42,.54,.66,.78,.9,1.05),pego['d'][13:])
    es=[]
    for i,a in enumerate(andar):
        D=escuro(a,2)
        if i==10: D[a['boca']==P]=P
        es.append(D)
    return [flat(a) for a in andar]+f,es+e,dict(andar=[0,7],morder=[8,12],queimar=[13,19]),pego['d'],{}

# Rei do Mar 112x84 vezes 1.65. As tres coroas sao desenhadas pelo jogo no ponto 'cabeca'
def rei():
    fz=1.65; fr,es,cab=[],[],[]; X=4; base=None
    names=('perna_tras','cauda','barbatana','corpo','barba','boca','olho','perna_frente','nadadeira')
    def um(a,mord=None):
        b=round(math.sin(2*a)*1.4) if mord is None else (1,2,-1,0,0)[mord]; ox=0 if mord is None else (-3,-6,6,8,3)[mord]; s=G(112,84,names,fz); cy=44+b; x0=X+ox; h=lambda p:[(x0+x,cy+y) for x,y in p]; t=round(math.sin(a)*4)
        def perna(hx,ph,longe):
            hx+=X; k=mord is None; fx=hx+math.cos(ph)*10*k; fy=79-max(0,math.sin(ph))*7*k; hx+=ox; kx=(hx+fx)/2+5; hy=cy+11; ky=(hy+1+fy)/2
            s.ln([(hx,hy),(kx,ky)],K,10); s.ln([(kx,ky),(fx,fy)],K,7); s.poly([(fx-5,fy-1),(fx+3,fy-2),(fx+12,fy+1),(fx+12,fy+4),(fx-5,fy+4)],K)
            if not longe:
                s.ln([(hx,hy),(kx,ky)],P,7); s.ln([(kx,ky),(fx,fy)],P,4); s.poly([(fx-3,fy),(fx+3,fy),(fx+10,fy+2),(fx+10,fy+3),(fx-3,fy+3)],P); s.arc(kx,ky,2.5,2.5,300,120,K); s.ln([(fx+6,fy+1),(fx+6,fy+3)],K); s.ln([(fx+8,fy+1),(fx+8,fy+3)],K)
                for q in range(6): u=(fx-kx)*q/7; v=ky+2+(fy-ky)*q/7; s.ln([(kx-3+u,v),(kx-.5+u,v)],K)
        s.on('perna_tras'); perna(38,a+math.pi,1); perna(56,a+math.pi+.6,1)
        s.on('cauda'); s.poly(h([(26,-4),(12,-17+t),(0,-24+t),(5,-13+t),(1,-9+t),(6,-3+t),(2,2+t),(7,7+t),(1,13+t),(4,23+t),(13,15+t),(26,5)]),R,K); [s.ln(h([(22,q*.7),(6,q*4.3+t)]),K) for q in range(-4,5)]
        s.on('barbatana'); w=round(math.sin(a+1)); s.poly(h([(24,-8),(25+w,-24),(32,-18),(36+w,-32),(42,-21),(47+w,-34),(52,-21),(57+w,-29),(61,-14)]),R,K); [s.ln(h([(x+w,y),(x+3,-12)]),K) for x,y in((27,-19),(31,-17),(36,-27),(40,-22),(47,-29),(51,-22),(56,-25))]
        s.on('corpo'); top=[(18+74*q/20,-19*math.sin(math.pi*(q/20)**.8)**.85) for q in range(21)]; bot=[(92-74*q/20,4+18*math.sin(math.pi*((20-q)/20)**.85)**.9) for q in range(21)]; c=h(top+bot); s.poly(c,P,K)
        def f(d):
            d.poly(h([(8,-30),(60,-30),(63,-8),(60,4),(40,8),(8,6)]),K)     # costas de tinta, escama de papel
            for r in range(10):
                for q in range(15):
                    x,y=18+q*5+(r%2)*2.5,-19+r*3.4
                    if x<59 and y<6: d.arc(x0+x,cy+y,2.4,3,10,170,P); (r%3==1 and q%2) and d.el(x0+x,cy+y+.8,.8,.8,R)
            for y in range(9,24,2): d.ln(h([(16+(y%4),y),(60,y+1)]),K)       # barriga hachurada
            d.ln(h([(61,-22),(65,-8),(64,6),(58,24)]),K,3); d.ln(h([(66,-18),(69,-6),(68,7),(63,22)]),R,2)
            d.ln(h([(70,-13),(74,1)]),R); d.ln(h([(73,-13),(76,0)]),R)         # cicatriz
        s.dentro(c,f); s.ln(c+c[:1],K)
        j=3+round(math.sin(a)*2) if mord is None else (2,9,16,2,2)[mord]
        s.on('barba')
        for q in range(8): x=67+q*2.7; y=12+j*.75-q*.6; L=11-abs(q-3)*1.3; s.poly(h([(x-1.6,y-3),(x+1.8,y-3),(x-1+math.sin(a+q)*1.3,y+L)]),K); s.ln(h([(x,y-1),(x-.6+math.sin(a+q)*1.1,y+L*.7)]),P)
        s.on('boca')
        if j>6: s.poly(h([(68,6),(74,9+j*.8),(82,12+j),(89,10+j),(91,6+j),(84,6+j*.8),(78,8)]),P,K)
        s.poly(h([(71,7),(83,4),(94,2),(93,6+j),(84,9+j),(75,10+j*.8)] if j<=6 else [(71,6),(83,4),(94,1),(92,5),(90,5+j*.5),(90,6+j),(83,8+j),(76,6+j*.7)]),K)
        if j>5: s.poly(h([(78,8+j*.7),(86,5+j*.8),(90,6+j*.7),(84,9+j*.75)]),R)
        for q in range(6): x=73.5+q*3.4; y=7-q*.85; s.poly(h([(x,y),(x+2.4,y-.5),(x+1.2,y+3+(j>6)*1.5)]),P); lo=8.5+j-q*.45-(j>6)*(5-q)*.4; s.poly(h([(x+.6,lo),(x+2.8,lo-.3),(x+1.8,lo-2.4-(j>6))]),P)
        s.on('olho'); olho(s,x0+79,cy-5,8,5.5,2,0,R); s.poly(h([(68,-13),(79,-13),(88,-8),(87,-6),(78,-10),(69,-10)] if mord is None else [(68,-15),(79,-11),(88,-5),(86,-3),(77,-8),(68,-12)]),K)
        s.on('perna_frente'); perna(34,a,0); perna(52,a+.6,0)
        s.on('nadadeira'); w=round(math.sin(a)*2); s.poly(h([(38,2),(55,0),(49,6),(53,9+w),(48,11),(50,17+w),(37,12+w)]),R,K); [s.ln(h([(41,y),(49,y+w*.5)]),K) for y in(4,7,10)]
        cab.append([round((x0+71)*fz),round((cy-15)*fz)]); return s.arr()
    def poe(d,abre=False):
        nonlocal base
        base=base or d; D=escuro(d,2)
        if abre: D[d['boca']==P]=P
        fr.append(flat(d)); es.append(D)
    for i in range(8): poe(um(i*math.pi/4))
    for i in range(5): poe(um(0,i),i in(1,2))
    f,e,q=queimar(base,41,(.3,.4,.5,.6,.7,.8,.92,1.05),(.16,.13,.12,.12,.12,.13,.14,.2)); cab+=[cab[0]]*8
    return fr+f,es+e,dict(andar=[0,7],morder=[8,12],queimar=[13,20]),[.14]*8+[.2,.4,.1,.24,.2]+q,dict(cabeca=cab)
