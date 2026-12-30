#!/usr/bin/env python3
"""msxrun.py game.dsk|game.rom script.txt [--map build/game.map] - run a finished game in openMSX (free C-BIOS, MSX2, 50 Hz) without a screen.
Script lines (time = 1/50 s): wait N | tap key [frames] | keys a b c | down k.. | up k.. | joy up fire .. (joystick, "joy" = let go) | shot file.png |
peek addr|@name n | poke addr|@name xx.. | waitmem addr|@name xx timeout | vram addr n | pc | echo text | savedsk file
Keys: letters, digits, space return esc up down left right f1-f5 ctrl shift graph tab stop bs select del ins home"""
import sys,os,subprocess,tempfile,re,shutil,glob,hashlib
from PIL import Image
KEY={**{str(i):(i>>3,i&7) for i in range(10)},**{chr(97+i):((22+i)>>3,(22+i)&7) for i in range(26)}}
KEY.update({'-':(1,2),'[':(1,5),']':(1,6),';':(1,7),',':(2,2),'.':(2,3),'/':(2,4)})
for r,l in((6,'shift ctrl graph caps code f1 f2 f3'),(7,'f4 f5 esc tab stop bs select return'),(8,'space home ins del left up down right')):
    for i,k in enumerate(l.split()): KEY[k]=(r,i)
KEY['copy']=KEY['graph']
def machine(home):
    """C-BIOS MSX2 (Europe) + the C-BIOS disk ROM on a Philips disk controller"""
    d=home+'/share/machines'; os.makedirs(d); s=open('/usr/share/openmsx/machines/C-BIOS_MSX2_EU.xml').read()
    fdc='''<secondary slot="1"><WD2793 id="FDC"><connectionstyle>Philips</connectionstyle><mem base="0x0000" size="0x10000"/><rom><sha1>'''+hashlib.sha1(open('/usr/share/cbios/cbios_disk.rom','rb').read()).hexdigest()+'''</sha1><filename>cbios_disk.rom</filename></rom><drives>1</drives></WD2793></secondary>'''
    s=s.replace('<secondary slot="2">',fdc+'<secondary slot="2">',1); open(d+'/Stronkie_MSX2.xml','w').write(s)
    os.makedirs(home+'/share/systemroms'); [shutil.copy(f,home+'/share/systemroms/') for f in glob.glob('/usr/share/cbios/*.rom')]
def tcl(script,out,sym,dsk):
    st=[]
    def ad(x): return sym[x[1:]] if x[0]=='@' else int(x,16)
    def km(v,ks): return ';'.join(f'keymatrix{v} {KEY[k][0]} {1<<KEY[k][1]}' for k in ks)
    J=dict(up=1,down=2,left=4,right=8,fire=16,fire2=32)
    for l in script.splitlines():
        p=l.split('#')[0].split() if not l.startswith('echo') else l.split()
        if not p: continue
        c,a=p[0],p[1:]
        if c=='wait': st.append((int(a[0]),''))
        elif c=='tap': st+=[(int(a[1]) if len(a)>1 else 4,km('down',a[:1])),(4,km('up',a[:1]))]
        elif c=='keys':
            for k in a: st+=[(4,km('down',[k])),(6,km('up',[k]))]
        elif c in('down','up'): st.append((0,km(c,a)))
        elif c=='joy': v=63&~sum(J[k] for k in a); st.append((0,f'set ::joyv {v}'))
        elif c=='shot': f=f'{out}/s{sum("screenshot" in s[1] for s in st)}.png'; SH.append((f,a[0])); st+=[(1,''),(1,f'screenshot -raw {f}')]
        elif c=='peek': n=int(a[1]) if len(a)>1 else 1; st.append((0,f'say "{a[0]}: [hx memory {ad(a[0])} {n}]"'))
        elif c=='vram': st.append((0,f'say "vram {a[0]}: [hx VRAM {int(a[0],16)} {int(a[1])}]"'))
        elif c=='poke': st.append((0,';'.join(f'debug write memory {ad(a[0])+i} 0x{v}' for i,v in enumerate(a[1:]))))
        elif c=='waitmem': st.append((-int(a[2]),f'expr {{[debug read memory {ad(a[0])}]==0x{a[1]}}}'))
        elif c=='pc': st.append((0,'say "pc [format %04X [reg PC]] sp [format %04X [reg SP]]"'))
        elif c=='echo': st.append((0,'say {'+' '.join(a)+'}'))
        elif c=='savedsk': COPY.append(a[0])
        else: sys.exit('unknown: '+l)
    L='\n'.join('{%d {%s}}'%s for s in st)
    return '''set save_settings_on_exit off
set renderer SDLGL-PP
catch {set mute on}
set throttle on
set speed 1000
set maxframeskip 0
set ::joyv 63
proc say {t} {set f [open "'''+out+'''/log" a]; puts $f "@@$t"; close $f}
proc hx {d a n} {set r ""; for {set i 0} {$i<$n} {incr i} {append r [format "%02X " [debug read $d [expr {$a+$i}]]]}; return $r}
debug set_watchpoint read_io 0xA2 {([debug read "PSG regs" 15]&64)==0 && $::joyv!=63 && [reg A]>=0} {}
set ::S {'''+L+'''}
set ::i 0
set ::t 0
proc nxt {} {
 if {$::i>=[llength $::S]} {say end; exit; return}
 lassign [lindex $::S $::i] w c
 if {$w<0} { if {[eval $c]} {incr ::i; set ::t 0; after time 0.02 nxt; return}
  incr ::t; if {$::t>-$w} {say "TIMEOUT $c"; incr ::i; set ::t 0}; after time 0.02 nxt; return }
 if {[catch {eval $c} e]} {say "ERR $e"}
 incr ::i; if {$w==0} {after time 0.0001 nxt} else {after time [expr {$w*0.02}] nxt}
}
after boot nxt
after time 0.01 {if {$::i==0} nxt}
'''.replace('after boot nxt\n','').replace('debug set_watchpoint read_io 0xA2 {([debug read "PSG regs" 15]&64)==0 && $::joyv!=63 && [reg A]>=0} {}\n','')
def run(game,script,mp=None,timeout=300):
    global SH,COPY; SH=[]; COPY=[]; t=tempfile.mkdtemp(); machine(t); sym={}
    if mp: sym={m[1]:int(m[0],16)&0xFFFF for m in re.findall(r'([0-9A-F]{8})\s+_(\w+)',open(mp).read())}
    g=t+'/'+('g.rom' if game.endswith('.rom') else 'g.dsk'); shutil.copy(game,g)
    open(t+'/s.tcl','w').write(tcl(script,t,sym,g)); env=dict(os.environ,OPENMSX_HOME=t,OPENMSX_USER_DATA=t+'/share',SDL_AUDIODRIVER='dummy',LIBGL_ALWAYS_SOFTWARE='1')
    a=['xvfb-run','-a','openmsx','-machine','Stronkie_MSX2','-script',t+'/s.tcl']+(['-cart',g,'-romtype','ascii8'] if game.endswith('.rom') else ['-diska',g])
    r=subprocess.run(a,env=env,capture_output=True,text=True,timeout=timeout)
    for f,o in SH:
        if os.path.exists(f): Image.open(f).convert('RGB').resize((640,480)).save(o)
        else: print('no picture:',o)
    for o in COPY: shutil.copy(g,o)
    x=r.stderr.splitlines()+(open(t+'/log').read().splitlines() if os.path.exists(t+'/log') else []); said=[l[2:] for l in x if l.startswith('@@')]
    if not said or said[-1]!='end': said+=['--- emulator said:']+[l for l in x+r.stdout.splitlines() if not l.startswith('@@')][-15:]
    return '\n'.join(l for l in said if l!='end')
if __name__=='__main__':
    a=sys.argv[1:]; mp=None
    if '--map' in a: i=a.index('--map'); mp=a[i+1]; del a[i:i+2]
    print(run(a[0],open(a[1]).read() if os.path.exists(a[1]) else a[1].replace(';','\n'),mp))
