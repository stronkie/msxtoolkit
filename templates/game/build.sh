#!/bin/bash
# <Game> MSX2: full game + free demo, each as disk (.dsk) and cartridge (.rom)
. "${MSXTK:-/home/claude/msxtoolkit}/setup.sh" >/dev/null; set -e; cd "$(dirname "$0")"; mkdir -p build
python3 make_data.py
cc.sh build/game.bin main.c data.c;        mkgame.py ../StronkiesGame_MSX2_V0.1.dsk build/game.bin build/loading.png --bank build/game.b4
cc.sh build/demo.bin -DDEMO main.c data.c; mkgame.py ../StronkiesGame_MSX2_Demo.dsk build/demo.bin build/loading.png --bank build/game.b4
