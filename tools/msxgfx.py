#!/usr/bin/env python3
"""msxgfx.py - pictures -> MSX2 screen 5 (256 x 212, 16 of 512 colours, 2 pixels per byte). A colour is (r,g,b), each 0-7.
  i,p = fit(img,w,h)        RGB picture -> pixel numbers + the best 16 colours (fixed=[...] first, pal=[...] use these)
  strips(i)                 full width picture -> packed, for pic() / picat();  titlepic() does everything for a title
  pack(i)                   pixel numbers -> bytes for blit() (width = units x 3);  cells(i): 24 bytes per 6 x 8 cell
  Banks().add / .sheet      data / sprite sheets in the extra 64K of video memory"""
import sys,os,subprocess,tempfile
import numpy as np
from PIL import Image
W=np.array([.30,.59,.11])**.5
ALL=np.array([(r,g,b) for r in range(8) for g in range(8) for b in range(8)])
def rgb(p): return np.asarray(p,float)*255/7
def near(px,pal):
    d=(((np.asarray(px,float)[...,None,:]-rgb(pal))*W)**2).sum(-1); return d.argmin(-1)
def hexcol(s): v=int(s.lstrip('#'),16); return tuple(int(round(((v>>k)&255)*7/255)) for k in(16,8,0))
def pal(p): """16 colours -> 32 bytes for setpaln()"""; p=(list(p)+[(0,0,0)]*16)[:16]; return bytes(x for r,g,b in p for x in(int(r)*16+int(b),int(g)))
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.47
def best(px,n,fixed=()):
    """n colours out of 512 for these pixels"""
    px=px.reshape(-1,3); px=px[np.random.RandomState(1).choice(len(px),min(6000,len(px)),False)]
    D=(((px[:,None,:]-rgb(ALL)[None])*W)**2).sum(-1); idx=[int(r*64+g*8+b) for r,g,b in fixed]
    while len(idx)<n:
        cur=D[:,idx].min(1) if idx else np.full(len(px),1e9); c=np.minimum(cur[:,None],D).sum(0); c[idx]=1e18; idx.append(int(c.argmin()))
    for _ in range(3):
        for i in range(len(fixed),n): rest=idx[:i]+idx[i+1:]; c=np.minimum(D[:,rest].min(1)[:,None],D).sum(0); c[rest]=1e18; idx[i]=int(c.argmin())
    return [tuple(int(v) for v in ALL[k]) for k in idx]
def fit(img,w=256,h=212,n=16,pal=None,dither=14,fixed=(),pins=None):
    """pins={pen:(r,g,b)}: these pens get these colours (texts on the picture)"""
    if pins:
        k=sorted(pins); i,p=fit(img,w,h,n,None,dither,[pins[q] for q in k]); rest=[q for q in range(n) if q not in pins]; m=k+rest; o=[None]*n
        for a,q in enumerate(m): o[q]=p[a]
        return np.array(m)[i],o
    im=np.asarray(img.convert('RGB').resize((w,h),Image.LANCZOS),float); p=list(pal) if pal else best(im,n,fixed)
    t=np.tile(B4,(h//4+1,w//4+1))[:h,:w,None]; return near(np.clip(im+t*dither,0,255),p),p
def pack(a):
    a=np.asarray(a).astype(int)
    if a.shape[1]&1: a=np.hstack([a,np.zeros((a.shape[0],1),int)])
    return ((a[:,0::2]<<4)|a[:,1::2]).astype(np.uint8)
def cells(a): e=pack(a); return [e[y:y+8,x:x+3].tobytes() for y in range(0,e.shape[0],8) for x in range(0,e.shape[1],3)]
def zx0(data):
    exe=os.path.join(os.path.dirname(os.path.abspath(__file__)),'bin','salvador')
    d=tempfile.mkdtemp(); open(d+'/a','wb').write(bytes(data)); subprocess.run([exe,d+'/a',d+'/b'],check=True,capture_output=True); return open(d+'/b','rb').read()
def strips(a):
    a=np.asarray(a); assert a.shape[1]==256; e=pack(a); z=[zx0(e[y:y+16].tobytes()) for y in range(0,len(e),16)]
    return bytes([len(z),len(e)-16*(len(z)-1)])+b''.join(len(x).to_bytes(2,'little') for x in z)+b''.join(z)
def c_array(name,data,static=False): return f"{'static ' if static else ''}const u8 {name}[]={{"+','.join(str(int(x)) for x in data)+'};\n'
def art(rows,keys): return np.array([[keys[c] for c in r] for r in rows])
def preview(a,p,fn,s=3): im=rgb(p)[np.asarray(a)].astype(np.uint8); i=Image.fromarray(im); i.resize((i.width*s,i.height*s),0).save(fn)
_F=None
def stamp(a,text,x,y,pen,bg=None):
    """letters of the game font on an index picture, x=None: centred"""
    global _F
    if _F is None:
        import re; _F=[int(v) for v in re.findall(r'\d+',open(os.path.dirname(os.path.abspath(__file__))+'/../lib/font6.c').read().split('={',1)[1])]
    if x is None: x=(a.shape[1]-len(text)*6)//2
    if bg is not None: a[max(0,y-1):y+8,max(0,x-2):x+len(text)*6+1]=bg
    for c in text:
        for r,v in enumerate(_F[(ord(c)-32)*8:][:8]):
            for k in range(6):
                if v>>(7-k)&1: a[y+r,x+k]=pen
        x+=6
    return a
class Banks:
    """data for the extra 64K: b.add('TILES',bytes); s=b.sheet('SPR',pixels 256 wide); b.write('build/game') -> game.b4.. + banks.h
    (NAME_B bank, NAME_A address; a sheet also NAME_Y = its first line for vcmd())"""
    def __init__(s,reserve=()): s.b=[b'',b'',b'',b'']; s.h=[]     # reserve: only the CPC needs it
    def add(s,name,data,align=1):
        for i in range(4):
            o=-(-len(s.b[i])//align)*align
            if o+len(data)<=16384:
                s.b[i]=s.b[i].ljust(o,b'\0')+bytes(data); s.h.append(f'#define {name}_B {4+i}\n#define {name}_A ((const u8*)0x{0x4000+o:04X})'); return i*16384+o
        raise SystemExit('extra 64K is full')
    def sheet(s,name,a):
        a=np.asarray(a); assert a.shape[1]==256; o=s.add(name,pack(a).tobytes(),128); s.h.append(f'#define {name}_Y {512+o//128}')
    def write(s,base,header='banks.h'):
        open(header,'w').write('\n'.join(s.h)+'\n')
        for i in range(4):
            f=f'{base}.b{4+i}'
            if any(s.b[i:]): open(f,'wb').write(s.b[i] or b'\0')
            elif os.path.exists(f): os.remove(f)
        print('banks:',[len(x) for x in s.b if x])
def sprite16(rows):
    """text rows ('.' = open) -> 32 bytes for hs_pat()"""
    r=[(x+'.'*16)[:16] for x in rows]+['.'*16]*16; b=[int(''.join('0' if c in '. ' else '1' for c in x),2) for x in r[:16]]; return bytes([v>>8 for v in b]+[v&255 for v in b])
class Pieces:
    """many small pictures in one sheet: P=Pieces(B); P.add('G_DIE',[a,b,..]) (all the same size, width a multiple of 6 is fastest); P.done()
    -> G_DIE_X / _S (line) / _W / _H in banks.h; in C: SHOW(xb,y,G_DIE,k)"""
    def __init__(s,b): s.b=b; s.p=[]
    def add(s,n,arrs):
        arrs=[np.asarray(a).astype(int) for a in arrs]; h,w=arrs[0].shape; assert w%2==0 and all(a.shape==(h,w) for a in arrs) and w*len(arrs)<=256,(n,w,h,len(arrs)); s.p.append((n,np.hstack(arrs),w,h))
    def done(s):
        s.p.sort(key=lambda t:(-t[3],-t[1].shape[1])); sh=[]           # shelves in sheets of 128 lines
        for n,a,w,h in s.p:
            for q in sh:
                f=next((r for r in q if r[2]>=h and r[1]+a.shape[1]<=256),None)
                if f is None and sum(r[2] for r in q)+h<=128: f=[sum(r[2] for r in q),0,h,[]]; q.append(f)
                if f: break
            else: f=[0,0,h,[]]; sh.append([f])
            f[3].append((n,a,w,h,f[1])); f[1]+=a.shape[1]
        for q in sh:
            z=np.zeros((sum(r[2] for r in q),256),int)
            for y,_,_,l in q:
                for n,a,w,h,x in l: z[y:y+h,x:x+a.shape[1]]=a
            o=s.b.add('SHEET',pack(z).tobytes(),128); s.b.h.pop(); L=512+o//128
            for y,_,_,l in q:
                for n,a,w,h,x in l: s.b.h.append(f'#define {n}_X {x}\n#define {n}_S {L+y}\n#define {n}_W {w}\n#define {n}_H {h}')
def wide(a): """a 160-mode picture (2:1 pixels) -> 3/2 as wide"""; a=np.asarray(a); q=[]; [q.extend([a[:,i],np.where(a[:,i+1]==0,a[:,i],np.where(a[:,i]==0,a[:,i+1],a[:,i])),a[:,i+1]]) for i in range(0,a.shape[1],2)]; return np.stack(q,1)
F35=dict(zip("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 !-'.",'25755 65656 34443 65556 74647 74644 34553 55755 72227 11152 55655 44447 57755 67555 25552 65644 25563 65655 34216 72222 55557 55552 55775 55255 55222 71247 75557 26227 71747 71717 55711 74717 74757 71122 75757 75717 00000 22202 00700 22000 00002'.split()))
def tiny(a,text,x,y,pen):
    """very small letters, 4 pixels wide, 5 high; x=None: centred"""
    if x is None: x=(a.shape[1]-len(text)*4+1)//2
    for c in text:
        for r,v in enumerate(F35[c]):
            for k in range(3):
                if int(v)>>(2-k)&1: a[y+r,x+k]=pen
        x+=4
    return a
def titlepic(im,bank=None,dither=14,prev=None,name='title',post=None,h=136,**k):
    """picture for pic(): 256 x 142, rows 0-16 -> C arrays name_ink (colours) and name_z, or NAME_Z in the bank.
    post(pixels, colours) -> pixels: draw on the finished picture"""
    i,p=fit(im,256,h+6,dither=dither,fixed=[(0,0,0)],**k); i=post(np.array(i),p) if post else i
    if prev: preview(i,p,prev)
    z=strips(i); print(name,len(z),'bytes'); o=c_array(name+'_ink',pal(p))
    if bank: bank.add(name.upper()+'_Z',z); return o
    return c_array(name+'_z',z)+o
if __name__=='__main__':
    i,p=fit(Image.open(sys.argv[1])); preview(i,p,sys.argv[2]); print(p)
