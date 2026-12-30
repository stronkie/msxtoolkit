import sys,os; T=os.environ['MSXTK']; sys.path.insert(0,T+'/tools')
from msxgfx import *; import msxmusic
im=Image.open(T+'/art/stronkiesoft_logo.png').convert('RGBA'); a=np.array(im); op=a[...,3]>127
cols=[tuple(int(v) for v in c) for c in np.unique(a[op][:,:3],axis=0)]; p=[]; pen={}
for c in cols:
    k=hexcol('%02x%02x%02x'%c)
    if k not in p: p.append(k)
    pen[c]=p.index(k)+1                                   # pen 0 = the sky
print('logo',im.size,'colours',p); assert len(p)<=8
idx=np.zeros(op.shape,int)
for c in cols: idx[(a[...,:3]==c).all(-1)&op]=pen[c]
big=np.repeat(np.repeat(idx,4,0),3,1); h,w=big.shape; w3=-(-w//6)*6; big=np.hstack([big,np.zeros((h,w3-w),int)]); assert w3<=240,w3
z=zx0(pack(big).tobytes()); print(w3,h,len(z))
o='#include "msx.h"\n'+c_array('logo_z',z)+c_array('logo_pal',pal([(0,0,3)]+p))+f'const u8 logo_w={w3//3},logo_h={h},logo_x={((80-w3//3)//2)&~1};\n'
o+=msxmusic.emit('jingle',msxmusic.compile_song(open('jingle.txt').read())); open('data.c','w').write(o)
