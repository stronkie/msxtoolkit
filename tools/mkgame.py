#!/usr/bin/env python3
"""mkgame.py out.dsk game.bin loading.png [--banks build/game (= game.b4-.b7, all that exist) | --bank build/game.b4 ...] [--file x:NAME.EXT ...] [--save NAME.EXT:2000] [--dither 14] [--prev shot.png] [--norom]
Finished game: out.dsk (720K disk that starts by itself) and out.rom (cartridge, ASCII8 mapper), both with the Stronkie Soft intro and the loading picture.
Every name like GAME.SAV in the program that is not a file gets room for 2044 bytes on the disk."""
import sys,os,re,subprocess,tempfile
T=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,T+'/tools')
from msxgfx import *
RASM=os.environ.get('RASM','/home/claude/ext/rasm/rasm.exe')
def asm(f,*d):
    o=tempfile.mktemp(); r=subprocess.run([RASM,f'{T}/sys/{f}.asm','-ob',o,*d],capture_output=True,text=True)
    if not os.path.exists(o): sys.exit(r.stdout)
    return open(o,'rb').read()
def loading(png,dither=14,prev=None):
    """the packed picture must fit in 16K (the loader's buffer): less dither, then a little softer, until it does"""
    from PIL import ImageFilter
    im=(Image.open(png) if isinstance(png,str) else png).convert('RGB')
    for d,r in [(d,0) for d in range(dither,1,-3)]+[(2,r/10) for r in range(3,21,2)]:
        i,p=fit(im.filter(ImageFilter.GaussianBlur(r)) if r else im,h=198,dither=d,fixed=[(0,0,0),(7,7,7)]); i=np.vstack([i,np.zeros((14,256),int)]); stamp(i,'LOADING...  CREATED BY MARK STRONKS',None,201,1); z=pal(p)+strips(i)
        if len(z)<=16384: break
    else: sys.exit('the loading picture does not fit in 16K')
    if (d,r)!=(dither,0): print('loading picture: dither',d,'blur',r,len(z),'bytes')
    if prev: preview(i,p,prev)
    return z
def table(files,start):
    t=b''; b=start
    for n,d,s in files: t+=n.encode().ljust(12,b'\0')+b.to_bytes(2,'little')+len(d).to_bytes(2,'little')+bytes([s]); b+=blocks(d)
    return t+b'\0'
def blocks(d): return -(-len(d)//1024)*2
def dsk(files,out):
    import datetime
    k=asm('ssys'); size=len(k)+17*len(files)+1; ks=-(-size//512); ker=k+table(files,14+-(-ks//2)*2); assert len(ker)<=2048,'too many files'
    img=bytearray(b'\0'*720*1024); img[:512]=asm('boot',f'-DKSEC={ks}'); fat=bytearray(3*512); fat[:3]=b'\xF9\xFF\xFF'; cl=2; root=b''; n0=datetime.date.today(); dt=((n0.year-1980)<<9)|(n0.month<<5)|n0.day
    for n,d,_ in [('SSYS.BIN',ker,0)]+files:
        c=blocks(d)//2; o=(14+(cl-2)*2)*512
        if o+len(d)>len(img): sys.exit('the disk is full')
        img[o:o+len(d)]=d; a,e=(n.split('.')+[''])[:2]
        root+=a.ljust(8).encode()+e.ljust(3).encode()+bytes(13)+dt.to_bytes(2,'little')+cl.to_bytes(2,'little')+len(d).to_bytes(4,'little')
        for i in range(c):
            v=0xFFF if i==c-1 else cl+1; p=cl*3//2
            if cl&1: fat[p]|=(v&15)<<4; fat[p+1]=v>>4
            else: fat[p]=v&255; fat[p+1]|=v>>8
            cl+=1
    img[512:512+1536]=fat; img[2048:2048+1536]=fat; img[3584:3584+len(root)]=root; open(out,'wb').write(img); print(f'{out}: {len(files)} files, {(cl-2)}K used of 713K')
def rom(files,out):
    files=[f for f in files if not f[2]]; k=asm('ssys')+table(files,16); assert len(k)<=2048; h=asm('rom')+k; img=h.ljust(8192,b'\0')
    for n,d,_ in files: img+=d.ljust(blocks(d)*512,b'\0')
    s=32768
    while s<len(img): s*=2
    open(out,'wb').write(img.ljust(s,b'\xFF')); print(f'{out}: {s//1024}K, ASCII8 mapper')
def build(out,game,png,banks=(),files=(),saves=(),dither=14,prev=None,norom=False):
    g=open(game,'rb').read(); f=[('SSINTRO.BIN'[:12],open(T+'/intro/ssintro.bin','rb').read(),0),('LOADING.SCR',loading(png,dither,prev),0),('GAME.BIN',g,0)]
    for i,b in enumerate(banks): d=open(b,'rb').read(); assert len(d)<=16384,'bank too big'; f.append((f'GAME.B{4+i}',d,0))
    f+=[(n,d,0) for n,d in files]; have={x[0] for x in f}; sv=dict(saves)
    for d in [g]+[d for _,d in files]:
        for m in re.findall(rb'(?<![A-Z0-9_])([A-Z][A-Z0-9_]{0,7}\.(?:[A-Z][A-Z0-9]{2}|HI))\0',d):
            n=m.decode()
            if n not in have and not n.endswith('.BIN') and not n.replace('.','').isdigit(): sv.setdefault(n,2044)
    f+=[(n,bytes(s+4),1) for n,s in sv.items()]
    if sv: print('save files:',sv)
    if not out.endswith('.dsk'): out+='.dsk'
    dsk(f,out)
    if not norom: rom(f,out[:-4]+'.rom')
if __name__=='__main__':
    a=sys.argv[1:]
    def many(o):
        r=[]
        while o in a: i=a.index(o); r.append(a[i+1]); del a[i:i+2]
        return r
    bk=many('--bank')+[f'{b}.b{i}' for b in many('--banks') for i in range(4,8) if os.path.exists(f'{b}.b{i}')]; fl=[(p.split(':')[1],open(p.split(':')[0],'rb').read()) for p in many('--file')]; sv=[(p.split(':')[0],int(p.split(':')[1])) for p in many('--save')]
    dt=many('--dither'); pv=many('--prev'); nr='--norom' in a
    if nr: a.remove('--norom')
    if len(a)>3: del a[1]                 # CPC build.sh: out NAME game loading
    if dt: dt=[min(14,int(dt[0]))]
    build(a[0],a[1],a[2],bk,fl,sv,int(dt[0]) if dt else 14,pv[0] if pv else None,nr)
