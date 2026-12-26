# Leva a arte da pasta do Aseprite para o jogo e gera cenario, fonte e itens.
# Rode de novo sempre que exportar os sprites: python3 ferramentas/arte.py
import sys,os,json,math,random
import numpy as np
from PIL import Image
AQUI=os.path.dirname(os.path.abspath(__file__)); D=os.path.join(AQUI,'..','arte'); SRC='/media/shadys/aseprite/faroleiro'
sys.path[:0]=[SRC+'/cordel/fonte',SRC+'/estudos/cordel']; sys.dont_write_bytecode=True
import sprites as sp, cordel as co, bichos
from sprites import S,K,N,P,R,A,PAL,noite,smooth,rgba,flat
W,H=480,270; PAD=4; MX,MY=48,40   # a tela e o quanto ela passa do mundo original (384x216) a esquerda e em cima
co.W,co.H=W,H; co.yy,co.xx=np.mgrid[0:H,0:W]
suave=lambda seed,cell: co.smooth(seed,cell,H,W)
class Larga(co.S):   # o estudo foi feito em 384x216: aqui ele e entalhado deslocado na prancha maior
    e=staticmethod(lambda p:[(x+MX,y+MY) for x,y in p])
    def poly(s,p,c,o=None): super().poly(s.e(p),c,o)
    def el(s,x,y,rx,ry,c,o=None): super().el(x+MX,y+MY,rx,ry,c,o)
    def ln(s,p,c,w=1): super().ln(s.e(p),c,w)
    def arc(s,x,y,rx,ry,a,b,c,w=1): super().arc(x+MX,y+MY,rx,ry,a,b,c,w)
class PontoLargo:
    def __init__(s,d): s.d=d
    def __getattr__(s,n): return getattr(s.d,n)
    def point(s,p,fill): s.d.point(Larga.e([p] if isinstance(p,tuple) else p),fill=fill)
_ini=Larga.__init__
def _larga(s,w,h): _ini(s,w,h); s.d=PontoLargo(s.d)
Larga.__init__=_larga; co.S=Larga
def dil(m,n):
    for _ in range(n): m=m|np.roll(m,1,0)|np.roll(m,-1,0)|np.roll(m,1,1)|np.roll(m,-1,1)
    return m
def halo(im,cor,n=3):
    a=np.array(im.convert('RGBA')); a=np.pad(a,((PAD,PAD),(PAD,PAD),(0,0))); m=a[...,3]>0; a[dil(m,n)&~m]=tuple(PAL[cor])+(255,); return Image.fromarray(a)
meta={}
for nome in('faroleiro','farol','peixe-voador','faroleiro-acoes'):
    J=json.load(open(f'{SRC}/cordel/{nome}/{nome}.json')); fr=J['frames']; w,h=fr[0]['sourceSize']['w'],fr[0]['sourceSize']['h']; W2,H2=w+2*PAD,h+2*PAD
    for v,c in(('luz',P),('escuro',K)):
        im=Image.open(f'{SRC}/cordel/{nome}/{nome}-{v}.png').convert('RGBA')
        if v=='escuro' and nome.startswith('faroleiro'): z=np.array(im); z[(z[...,:3]==PAL[N]).all(-1)&(z[...,3]>0),:3]=PAL[P]; im=Image.fromarray(z)  # o jogador precisa se ver no escuro
        o=Image.new('RGBA',(W2*8,H2*-(-len(fr)//8)))
        for k in range(len(fr)): o.paste(halo(im.crop((k%8*w,k//8*h,k%8*w+w,k//8*h+h)),c),(k%8*W2,k//8*H2))
        o.save(f'{D}/{nome}-{v}.png')
    meta[nome]=dict(w=W2,h=H2,tags={t['name']:[t['from'],t['to']] for t in J['meta']['frameTags']},dur=[f['duration']/1000 for f in fr])
for nome in('piaba','peixao','rei'):
    F,E,tags,dur,extra=getattr(bichos,nome)(); h,w=F[0].shape; W2,H2=w+2*PAD,h+2*PAD
    for v,fs,c in(('luz',F,P),('escuro',E,K)):
        o=Image.new('RGBA',(W2*8,H2*-(-len(fs)//8)))
        for k,a in enumerate(fs): o.paste(halo(rgba(a),c),(k%8*W2,k//8*H2))
        o.save(f'{D}/{nome}-{v}.png')
    meta[nome]=dict(w=W2,h=H2,tags=tags,dur=dur,**extra)
def par(nome,s,rim=9,brilho=(),halo_=True):
    F=flat(s.arr()); E=noite(F,smooth(rim,3,s.h,s.w))
    for c in brilho: E[F==c]=c
    for v,a,c in(('luz',F,P),('escuro',E,K)): (halo(rgba(a),c) if halo_ else rgba(a)).save(f'{D}/{nome}-{v}.png')
# itens
s=S(24,28); s.poly([(5,3),(18,3),(22,9),(22,19),(18,25),(5,25),(1,19),(1,9)],P,K)
for x in(7,12,17): s.ln([(x,3),(x+(x-12)*.4,14),(x,25)],K)
s.poly([(2,7),(21,7),(22,10),(1,10)],R,K); s.poly([(1,18),(22,18),(21,21),(2,21)],R,K); s.poly([(12,11),(15,15),(12,17),(9,15)],A,K); par('barril',s,brilho=(A,))
s=S(24,20); s.poly([(4,17),(1,4),(7,9),(11,1),(16,9),(22,4),(20,17)],A,K); s.ln([(4,14),(20,14)],K); s.pt([(8,12),(12,12),(16,12)],R); par('coroa',s,brilho=(A,R))
s=S(20,14); sp.olho(s,10,7,9,6,1,0,R); par('olho',s,brilho=(P,R))
# ceu, ilha
np.random.seed(0); c=co.ceu(); q=random.Random(11)
for _ in range(40):   # estrelas na faixa nova do ceu
    x,y,z=q.randint(16,W-16),q.randint(16,110),q.choice((2,3))
    if (x<64 or y<56) and (c[max(0,y-9):y+10,max(0,x-9):x+10]!=P).all():
        c[y,x-z:x+z+1]=P; c[y-z:y+z+1,x]=P
rgba(c).save(f'{D}/ceu-escuro.png')
i=np.roll(co.ilha(),6,0); i[:6]=0; m=dil(i>0,2)&(i==0); L=i.copy(); L[m]=P; rgba(L).save(f'{D}/ilha-luz.png'); rgba(noite(i,suave(9,3))).save(f'{D}/ilha-escuro.png')
# sol do amanhecer
s=S(150,150); c=75
for q in range(24):
    a=q*math.pi/12; r=72 if q%2 else 58; s.poly([(c+40*math.cos(a-.09),c+40*math.sin(a-.09)),(c+r*math.cos(a),c+r*math.sin(a)),(c+40*math.cos(a+.09),c+40*math.sin(a+.09))],R if q%2 else A,K)
s.el(c,c,36,36,A,K); s.el(c,c,32,32,P,K); sp.olho(s,62,68,8,4,1,0,A); sp.olho(s,88,68,8,4,-1,0,A)
s.poly([(75,66),(80,82),(71,82)],P,K); s.arc(75,84,14,10,25,155,K,2); s.poly([(66,91),(84,91),(75,95)],R,K); s.el(56,82,4,3,R); s.el(94,82,4,3,R); rgba(flat(s.arr())).save(f'{D}/sol.png')
# ondas: 4 faixas que se repetem em x
ON=[]
for k,(y,w,h) in enumerate(((178,20,9),(187,26,12),(197,34,15),(208,42,18))):
    n=(W//w+3)*w
    for lit in(1,0):
        o=S(n,40); base=P if lit else K
        for q in range(-1,n//w+2):
            x=q*w; o.el(x,h+3,w*.62,h,base,K if lit else N)
            for z in(.72,.46): o.arc(x,h+4,w*.62*z,h*z,190,350,(R if z<.5 else K) if lit else N,2 if lit and z>.5 else 1)
        o.rect(0,h+8,n,40,base); a=o.arr()['x']; rgba(a).save(f"{D}/onda{k}-{'luz' if lit else 'escuro'}.png")
    ON.append([y,w,n])
meta['ondas']=ON
c=np.zeros((H,W),int); co.moldura(c); rgba(c).save(f'{D}/moldura.png')
# tremor da impressao: R,G = deslocamento (0,1,2 -> -1,0,1), B = falha de tinta
T=Image.new('RGB',(W*3,H)); fl=np.array(Image.fromarray((np.random.RandomState(8).rand(H,W//9)*255).astype(np.uint8)).resize((W,H),0))/255.
for k in range(3):
    a=np.zeros((H,W,3),np.uint8)
    for ch in(0,1): a[...,ch]=(np.clip(np.round((suave(20+k+ch*10,14)-.5)*2.6),-1,1)+1)*100
    a[...,2]=np.where((fl>.985)&(suave(4,2)>.45),200,np.where(fl<.015,100,0)); T.paste(Image.fromarray(a),(k*W,0))
T.save(f'{D}/tremor.png')
# fonte talhada 5x7
G={'A':'0E11111F111111','B':'1E11111E11111E','C':'0E11101010110E','D':'1E11111111111E','E':'1F10101E10101F','F':'1F10101E101010','G':'0E11101711110F','H':'1111111F111111','I':'0E04040404040E','J':'0702020202120C','K':'11121418141211','L':'1010101010101F','M':'111B1515111111','N':'11191513111111','O':'0E11111111110E','P':'1E11111E101010','Q':'0E11111115120D','R':'1E11111E141211','S':'0F10100E01011E','T':'1F040404040404','U':'1111111111110E','V':'11111111110A04','W':'1111111515150A','X':'11110A040A1111','Y':'1111110A040404','Z':'1F01020408101F',
'0':'0E11131519110E','1':'040C040404040E','2':'0E11010204081F','3':'1F02040201110E','4':'02060A121F0202','5':'1F101E0101110E','6':'0608101E11110E','7':'1F010204080808','8':'0E11110E11110E','9':'0E11110F01020C','.':'00000000000C0C',',':'000000000C0408','!':'04040404040004','?':'0E110102040004','-':'0000001F000000','/':'01010204081010',':':'000C0C000C0C00','+':'0004041F040400'}
AC={'Ã':('A','~'),'Á':('A','/'),'À':('A','`'),'Â':('A','^'),'É':('E','/'),'Ê':('E','^'),'Í':('I','/'),'Ó':('O','/'),'Ô':('O','^'),'Õ':('O','~'),'Ú':('U','/'),'Ç':('C',',')}
AR={'`':['.#...','..#..'],'~':['.##.#','#..#.'],'/':['...#.','..#..'],'^':['..#..','.#.#.']}
ch=list(G)+list(AC); im=np.zeros((12,len(ch)*8,4),np.uint8); larg={}
for k,x in enumerate(ch):
    b,ac=AC.get(x,(x,None)); hx=G[b]; g=np.zeros((12,8),bool)
    for r in range(7):
        v=int(hx[r*2:r*2+2],16)
        for q in range(5): g[r+3,q]=v>>(4-q)&1
    if ac==',': g[10,2]=g[11,2]=g[11,1]=1
    elif ac: 
        for r,l in enumerate(AR[ac]):
            for q,z in enumerate(l): g[r,q]|=z=='#'
    cols=np.where(g.any(0))[0]; g=np.roll(g,-cols[0],1); larg[x]=int(cols[-1]-cols[0]+1); im[:,k*8:k*8+8][g]=255
Image.fromarray(im).save(f'{D}/fonte.png'); meta['fonte']=dict(ordem=''.join(ch),larg=larg)
json.dump(meta,open(f'{D}/arte.json','w'),ensure_ascii=False)
ic=Image.open(f'{D}/farol-luz.png').crop((92*4+14,8,92*4+78,72)).convert('RGBA'); b=Image.new('RGBA',(64,64),tuple(PAL[P])+(255,)); b.alpha_composite(ic); b.resize((128,128),0).save(f'{D}/icone.png')
