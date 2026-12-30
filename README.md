# Stronkie Soft MSX2 toolkit

Everything a new chat needs to make, build and test an MSX2 game (or an MSX2 port of a CPC / C64 / Amiga game)
for Mark Stronks / Stronkie Soft. Nothing has to be downloaded or worked out again.

## Start

Clone `stronkie/msxtoolkit` to `/home/claude/msxtoolkit`.

```sh
. /home/claude/msxtoolkit/setup.sh     # SDCC, rasm, ZX0 packer, openMSX with the free C-BIOS
cp -r $MSXTK/templates/game <game repo>/MSX2/src ; cd <game repo>/MSX2/src ; ./build.sh
```
`build.sh` makes the full game and the free demo, each as a **disk** (`.dsk`, starts by itself) and a **cartridge** (`.rom`, ASCII8 mapper),
with the Stronkie Soft intro and a loading picture in front.

## What is in here

| | |
|---|---|
| `intro/` | the Stronkie Soft intro (logo drops in, rainbow bars, jingle; SPACE / fire skips). `ssintro.bin` is ready to use |
| `lib/` | `crt0.s` (start-up, interrupts, colour bands, pictures, sprites, keys, PSG music and effects, packed data), `util.c` (text, menus, save / load, dev mode), `msx.h` |
| `sys/` | the loader that stays in memory (`ssys.asm`), the boot sector and the cartridge start |
| `tools/` | `cc.sh` compile, `mkgame.py` disk + cartridge, `msxgfx.py` pictures, `msxmusic.py` music, `msxrun.py` / `msxweb.py` test in two emulators |
| `templates/game/` | a small complete game to start from (title, menu, tiles, 2 kinds of sprites, music, save, demo) |
| `docs/` | `CONVENTIONS.md`, `LIBRARY.md`, `PORTING.md` (CPC game -> MSX2), `BUILD.md`, `TESTING.md`, `PORT_LIST.md` (17 games) |

Created By Mark Stronks, Stronkie Soft
