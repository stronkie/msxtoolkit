"""cpcgfx.py for MSX2: lets make_data.py of a CPC 6128 game run unchanged. Pictures drawn for the CPC (mode 0: 2 pixels per unit, mode 1: 4)
become 3 MSX pixels per unit. Good for a first test; redraw the art with msxgfx.py for the real thing."""
import os,sys
_c=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'cpcinks.py')).read(); exec(_c)
import msxgfx as M
from msxgfx import c_array,art,Banks,np,Image
def widen(a,mode):
    a=np.asarray(a).astype(int); h,w=a.shape
    if mode==0: l,r=a[:,0::2],a[:,1::2]; m=np.where((l>0)&(r>0),l,0); m=np.where((l>0)^(r>0),np.maximum(l,r)*0+np.where(l>0,l,r),m); t=(l,m,r)
    else: p=[a[:,i::4] for i in range(4)]; t=(p[0],np.where(p[1]>0,p[1],p[2]),p[3])
    o=np.zeros((h,t[0].shape[1]*3),int)
    for i in range(3): o[:,i::3]=t[i]
    return o
def enc(a,mode): return M.pack(widen(a,mode))
def cells(a,mode): return M.cells(widen(a,mode))
class Screen(bytes): pass
def screen(a,mode):
    w=widen(a,mode)[:200]; s=Screen(M.pack(w).tobytes()); s.px=np.pad(w,((0,0),(8,8))); return s
def zx0(d): return M.strips(d.px) if isinstance(d,Screen) else M.zx0(d)
def titlepic(im,h=136,bank=None,dither=36,prev=None,name='title',post=None,**k):
    if post: print('titlepic: post is for the CPC format, left out')
    return M.titlepic(im,bank=bank,prev=prev,name=name)
