# Build

`make_data.py` turns pictures, music and tables into `data.c` + bank files. Then:

```sh
cc.sh build/game.bin [-DDEMO] main.c data.c            # prints the free memory, stops when it is too big
mkgame.py ../Game_MSX2_V0.1.dsk build/game.bin loading.png [--bank build/game.b4 ...] [--file build/game2.bin:GAME2.BIN] [--save NAME.SAV:2000] [--norom]
```
Makes the .dsk (720K) and the .rom next to it. On the disk: SSYS.BIN (loader), SSINTRO.BIN, LOADING.SCR, GAME.BIN, GAME.B4-B7, save files.
Changed `lib/` or `sys/`? Build the intro again with `intro/build.sh`.
