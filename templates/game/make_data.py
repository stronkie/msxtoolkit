import sys,os; T=os.environ['MSXTK']; sys.path.insert(0,T+'/tools')
from msxgfx import *; import msxmusic
from PIL import ImageDraw
B=Banks(); o='#include "msx.h"\n'
# title + loading picture: <- use your own PNG
im=Image.new('RGB',(512,424)); d=ImageDraw.Draw(im)
for y in range(424): d.line([0,y,512,y],fill=(30+y//4,40+y//5,120+y//4))
d.ellipse([176,40,336,200],fill=(255,205,60)); d.polygon([(0,300),(150,150),(300,300)],fill=(90,60,120)); d.polygon([(230,300),(400,120),(512,300)],fill=(110,75,140)); d.rectangle([0,284,512,424],fill=(40,140,60))
im.save('build/loading.png'); o+=titlepic(im.crop((0,0,512,284)),bank=B)
# game colours: pen 0 black = see-through in sprites
P=['#000000','#ffffff','#ffd820','#ff9000','#d82020','#802020','#48c840','#208030','#60b8ff','#2850d8','#a8a8a8','#585858','#c880f0','#ffb890','#905830','#103818']
o+=c_array('game_pal',pal([hexcol(c) for c in P]))
# a sprite of 4 units = 12 pixels wide, 16 lines (text art)
K={'.':0,'o':3,'O':14,'w':1,'k':11,'p':13}
cat=['..o......o..','..oo....oo..','..oooooooo..','.oOooooooOo.','.ooooooooooo','.owwooowwooo','.owkooowkooo','.oooooooooo.','..oooppooo..','..oooooooo..','.oooooooooo.','.oOooooooOo.','.oooooooooo.','.oOooooooOo.','.oo.oo.oo.o.','.oo.oo.oo.o.']
cat=art([r[:12] for r in cat],K); o+=c_array('cat',pack(cat).tobytes())
# the same sprite on a sheet in the video memory, for vcmd(..,V_SPR): the video chip draws it
s=np.zeros((16,256),int); s[:,0:12]=cat; s[:,12:24]=cat[:,::-1]; B.sheet('SPR',s)
# tiles of 6 x 8: grass, flower, stone, water
R=np.random.RandomState(4); t=[]
for n in range(4):
    a=np.full((8,6),[6,6,10,9][n]); q=R.rand(8,6); a[q<.18]=[7,7,11,8][n]
    if n==1: a[2:5,2]=a[3,1:4]=12; a[3,2]=2
    if n==2: a[7]=11; a[:,5]=11
    t.append(a)
o+=c_array('tiles',b''.join(pack(a).tobytes() for a in t))
m=np.where(R.rand(23,40)<.1,1,0); m[0]=m[-1]=2; m[:,0]=m[:,-1]=2; m[8:13,16:24]=3
B.add('MAP',m.astype(np.uint8).tobytes())
o+=msxmusic.emit('song',msxmusic.compile_song(open('song.txt').read())); B.write('build/game'); open('data.c','w').write(o)
