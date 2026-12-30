#!/bin/bash
# . setup.sh  - everything for MSX2 games: SDCC, rasm + ZX0 packer, openMSX with the free C-BIOS (test harness)
MSXTK="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; export MSXTK
{ which sdcc && which openmsx && which Xvfb && [ -d /usr/share/cbios ]; } >/dev/null || (apt-get update; apt-get install -y sdcc openmsx cbios xvfb gcc make) >/dev/null 2>&1
python3 -c "import PIL,numpy" 2>/dev/null || pip install --break-system-packages pillow numpy >/dev/null 2>&1
EXT=${EXT:-/home/claude/ext}; mkdir -p $EXT "$MSXTK/tools/bin"
[ -d $EXT/rasm ] || git clone -q --depth 1 https://github.com/EdouardBERGE/rasm $EXT/rasm
[ -x $EXT/rasm/rasm.exe ] || (cd $EXT/rasm; make >/dev/null 2>&1)
export RASM=$EXT/rasm/rasm.exe
if [ ! -x "$MSXTK/tools/bin/salvador" ]; then S=$EXT/rasm/salvador/src; D=$EXT/rasm/apultra-master/src/libdivsufsort
 gcc -O2 -w -I$S -I$S/libdivsufsort/include -I$D/include "$MSXTK/tools/zx0main.c" $S/shrink.c $S/expand.c $S/matchfinder.c $D/lib/*.c -o "$MSXTK/tools/bin/salvador"; fi
export PATH="$MSXTK/tools:$PATH"; chmod +x "$MSXTK"/tools/*.py "$MSXTK"/tools/*.sh 2>/dev/null
for t in sdcc openmsx Xvfb "$RASM" "$MSXTK/tools/bin/salvador"; do command -v "$t" >/dev/null || echo "MISSING: $t"; done
echo "MSX2 toolkit ready: $MSXTK"
