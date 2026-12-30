#!/usr/bin/env python3
"""msxweb.py game.dsk|game.rom script.txt [--machine MSX2E] - second test, in WebMSX 6 (headless Chrome): it has a real MSX disk system, so this tests
the start from disk, save and load. Script lines: wait N (1/50 s) | tap key [frames] | down / up key | shot file.png | peek addr n | pc | reset (the disk stays in) | watch seconds addr:n .. (prints changes) | echo text"""
import sys,os,subprocess,functools,threading,http.server,shutil,tempfile,json
EXT=os.environ.get('EXT','/home/claude/ext'); W=EXT+'/webmsx/release/stable/6.0/embedded'
CODE={**{chr(97+i):'Key'+chr(65+i) for i in range(26)},**{str(i):'Digit'+str(i) for i in range(10)},'space':'Space','return':'Enter','esc':'Escape','up':'ArrowUp','down':'ArrowDown','left':'ArrowLeft','right':'ArrowRight','ctrl':'ControlLeft','shift':'ShiftLeft','graph':'AltLeft','f1':'F1','f2':'F2','f3':'F3','f4':'F4','f5':'F5'}
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(s,*a): pass
def run(game,script,machine='MSX2E'):
    from playwright.sync_api import sync_playwright
    if not os.path.isdir(W): subprocess.run(['git','clone','-q','--depth','1','https://github.com/ppeccin/WebMSX',EXT+'/webmsx'],check=True)
    t=tempfile.mkdtemp(); shutil.copy(W+'/wmsx.js',t); rom=game.endswith('.rom'); shutil.copy(game,t+'/'+('g.rom' if rom else 'g.dsk'))
    media='CARTRIDGE1_URL="g.rom";WMSX.CARTRIDGE1_FORMAT="ASCII8"' if rom else 'DISKA_URL="g.dsk"'
    open(t+'/index.html','w').write(f'<html><body style="margin:0;background:#000"><div id="wmsx" style="text-align:center"><div id="wmsx-screen"></div></div><script src="wmsx.js"></script><script>WMSX.MACHINE="{machine}";WMSX.{media};WMSX.SCREEN_FILTER_MODE=0;WMSX.ALLOW_URL_PARAMETERS=false;</script></body></html>')
    srv=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(H,directory=t)); threading.Thread(target=srv.serve_forever,daemon=True).start(); out=[]
    exe=next((p for p in('/usr/bin/google-chrome','/usr/bin/chromium') if os.path.exists(p)),None)
    with sync_playwright() as p:
        b=p.chromium.launch(executable_path=exe,args=['--no-sandbox','--autoplay-policy=no-user-gesture-required']); pg=b.new_page(viewport=dict(width=900,height=640)); pg.on('pageerror',lambda e:out.append('page error: '+str(e)[:200]))
        pg.goto(f'http://127.0.0.1:{srv.server_port}/index.html'); pg.wait_for_function('window.WMSX&&WMSX.room&&WMSX.room.machine',timeout=60000)
        for l in script.splitlines():
            q=l.split('#')[0].split()
            if not q: continue
            c,a=q[0],q[1:]
            if c=='wait': pg.wait_for_timeout(int(a[0])*20)
            elif c=='tap': pg.keyboard.down(CODE[a[0]]); pg.wait_for_timeout(20*int(a[1]) if len(a)>1 else 100); pg.keyboard.up(CODE[a[0]]); pg.wait_for_timeout(80)
            elif c in('down','up'): (pg.keyboard.down if c=='down' else pg.keyboard.up)(CODE[a[0]])
            elif c=='shot': pg.screenshot(path=a[0])
            elif c=='peek': out.append(f'{a[0]}: '+pg.evaluate('([a,n])=>{const r=[];for(let i=0;i<n;i++)r.push(WMSX.room.machine.bus.read(a+i).toString(16).padStart(2,"0"));return r.join(" ")}',[int(a[0],16),int(a[1])]))
            elif c=='watch':          # watch seconds addr:n ... : prints every change, looked at 200 times a second
                r=pg.evaluate('''([sec,w])=>new Promise(ok=>{const b=WMSX.room.machine.bus,o=[],t0=Date.now();let l='';const h=setInterval(()=>{const s=w.map(([a,n])=>{let r='';for(let i=0;i<n;i++)r+=b.read(a+i).toString(16).padStart(2,'0');return r}).join(' ');if(s!=l){o.push(((Date.now()-t0)/20|0)+': '+s);l=s}if(Date.now()-t0>sec*1000){clearInterval(h);ok(o)}},5)})''',[int(a[0]),[[int(x.split(':')[0],16),int(x.split(':')[1])] for x in a[1:]]]); out+=r[:400]
            elif c=='pc': out.append(pg.evaluate('()=>{const s=WMSX.room.machine.cpu.saveState();return `pc ${s.PC.toString(16)} sp ${s.SP.toString(16)} hl ${s.HL.toString(16)} iff ${s.IFF1}`}'))
            elif c=='reset': pg.evaluate('()=>WMSX.room.machine.reset()')
            elif c=='echo': out.append(' '.join(a))
        b.close()
    srv.shutdown(); return '\n'.join(out)
if __name__=='__main__':
    a=sys.argv[1:]; m='MSX2E'
    if '--machine' in a: i=a.index('--machine'); m=a[i+1]; del a[i:i+2]
    print(run(a[0],open(a[1]).read() if os.path.exists(a[1]) else a[1].replace(';','\n'),m))
