#!/usr/bin/env python3
"""portcpc.py <game repo> - first step of a CPC 6128 -> MSX2 port: copies 6128/src (or CPC6128/src) to MSX2/src, changes the texts, build.sh and the
README, and lists the lines that need a look (docs/PORTING.md)."""
import sys,os,re,shutil,glob,datetime
R=os.path.abspath(sys.argv[1]); C=next(d for d in('6128','CPC6128') if os.path.isdir(f'{R}/{d}/src')); S=f'{R}/{C}/src'; D=f'{R}/MSX2/src'
if os.path.exists(D) and '--force' not in sys.argv: sys.exit('MSX2/src is already there')
shutil.rmtree(R+'/MSX2',ignore_errors=True); shutil.copytree(S,D,ignore=shutil.ignore_patterns('build','__pycache__','data.c','data.h','banks.h','game_.c')); os.makedirs(D+'/build',exist_ok=True); os.makedirs(R+'/MSX2/screenshots',exist_ok=True)
def texts(s):
    for a,b in(('Amstrad CPC 6128','MSX2'),('AMSTRAD CPC 6128','MSX2'),('Amstrad CPC','MSX2'),('AMSTRAD CPC','MSX2'),('CPC 6128','MSX2'),('CPC6128','MSX2'),('CTRL + COPY','CTRL + GRAPH'),('CTRL+COPY','CTRL+GRAPH'),('CTRL COPY','CTRL GRAPH')): s=s.replace(a,b)
    s=re.sub(r'\b([Dd])is(c)(s?)\b(?!\()',lambda m:m[1]+'isk'+m[3],s); s=re.sub(r'\bDISC(S?)\b',r'DISK\1',s); return s
for f in glob.glob(D+'/*.c'):
    t=open(f).read(); t=re.sub(r'"(?:[^"\\\n]|\\.)*"',lambda m:texts(m[0]) if '.BIN' not in m[0] else m[0],t); t=re.sub(r'\A/\*.*?\*/',lambda m:texts(m[0]),t,flags=re.S); open(f,'w').write(t)
for f in glob.glob(D+'/*.py'):
    t=open(f).read(); t=t.replace("os.environ['CPCTK']","os.environ['MSXTK']").replace('/tmp/','build/'); t=re.sub(r"'(?:[^'\\\n]|\\.)*'",lambda m:texts(m[0]) if '6128/' not in m[0] else m[0],t); open(f,'w').write(t)
b=open(D+'/build.sh').read(); b=re.sub(r'(?m)^\. .*setup\.sh.*$','. "${MSXTK:-/home/claude/msxtoolkit}/setup.sh" >/dev/null; set -e; cd "$(dirname "$0")"; mkdir -p build',b); b=re.sub(r'(\.\./\S+\.dsk|\.\./\$\w+\.dsk) [A-Z0-9]+ ',r'\1 ',b); b=b.replace('CPC6128','MSX2').replace('CPC 6128','MSX2').replace('/tmp/','build/').replace(':100','').replace(':8000',''); b=re.sub(r'--bank (build/\w+)\.b\d(?: --bank build/\w+\.b\d)*',r'--banks \1',b); open(D+'/build.sh','w').write(b)
open(D+'/.gitignore','w').write('build/\n__pycache__/\ngame_.c\ndata.c\ndata.h\nbanks.h\n')
r=open(f'{R}/{C}/README.md').read(); r=texts(r).replace('## Disks','## Files')
r=re.sub(r'(?m)^- `([\w.]+)\.dsk`(.*)$',lambda m:f'- `{m[1]}.dsk`{m[2]}\n- `{m[1]}.rom` - the same as a cartridge (ASCII8 mapper)'+('' if 'emo' in m[1] else '; a cartridge cannot save'),r)
r=re.sub(r'Needs an? MSX2[^\n]*','Needs an MSX2 with 64K memory and 128K video memory. The disk starts by itself; the Stronkie Soft intro plays first, SPACE or fire skips it.',r)
r=re.sub(r'### V0\.1 \([^)]*\)',f'### V0.1 ({datetime.date.today()})',r); r=r.replace('AY music','PSG music'); open(R+'/MSX2/README.md','w').write(r)
print(b); print('--- look at these:')
P=re.compile(r'bpal|bmode|bpens|KEYDOWN|keymap|setcrtc|0x[CcAa89][0-9A-Fa-f]{3}\b|bankcopy\(|grab\(|\bblitm?\(|blitbg\(|fillb\([^;]*?0x|\bsput\(|\bsprbg\(|\btile\(|tilemap8\(|chain\(|\bsave\(|__asm|static (?:const )?u8 \w+\[\d{2,}\]|_\[\d+\]|<<4|\*16\b|setpal\(255|Xsplit\(|bankstr')
for f in sorted(glob.glob(D+'/*.c')):
    for n,l in enumerate(open(f),1):
        for m in P.finditer(l): print(f'{os.path.basename(f)}:{n}: '+l[max(0,m.start()-45):m.end()+70].strip())
