# the 27 CPC colours, for cpcgfx.py
import numpy as np
from PIL import Image
L=[0,128,255]
INK=np.array([[L[(n//3)%3],L[n//9],L[n%3]] for n in range(27)],dtype=float)
W=np.array([.30,.59,.11])**.5
def near(rgb,pal):
    p=INK[pal]; d=(((np.asarray(rgb,float)[...,None,:]-p)*W)**2).sum(-1); return d.argmin(-1)
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.47
def fit(img,mode,w=None,h=200,n=None,pal=None,dither=40,fixed=()):
    """RGB image -> (index array, palette). pal=None picks the best n of the 27 inks."""
    n=n or (16 if mode==0 else 4); w=w or (160 if mode==0 else 320)
    im=np.asarray(img.convert('RGB').resize((w,h),Image.LANCZOS),float)
    if pal is None:
        px=im.reshape(-1,3); px=px[np.random.RandomState(1).choice(len(px),min(6000,len(px)),False)]
        D=(((px[:,None,:]-INK[None])*W)**2).sum(-1); pal=list(fixed)
        while len(pal)<n:
            cur=D[:,pal].min(1) if pal else np.full(len(px),1e9)
            pal.append(int(np.argmin([np.minimum(cur,D[:,k]).sum() if k not in pal else 1e18 for k in range(27)])))
        for _ in range(3):
            for i in range(len(fixed),n):
                rest=pal[:i]+pal[i+1:]; cur=D[:,rest].min(1)
                pal[i]=int(np.argmin([np.minimum(cur,D[:,k]).sum() if k not in rest else 1e18 for k in range(27)]))
    t=np.tile(B4,(h//4+1,w//4+1))[:h,:w,None]
    return near(np.clip(im+t*dither,0,255),pal),pal
def punch(im,color=1.6,contrast=1.25,bright=1.05):
    """the CPC has few soft colours: make a picture brighter and more colourful first"""
    from PIL import ImageEnhance as E
    im=im.convert('RGB'); im=E.Color(im).enhance(color); im=E.Contrast(im).enhance(contrast); return E.Brightness(im).enhance(bright)
def nearpen(pal,ink): return int(near(INK[ink],pal))
def preview(a,pal,mode,fn,s=2):
    im=INK[pal][np.asarray(a)].astype(np.uint8); i=Image.fromarray(im)
    i.resize((i.width*(2*s if mode==0 else s),i.height*s),0).save(fn)
