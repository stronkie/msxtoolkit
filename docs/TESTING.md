# Testing (no window needed)

```sh
msxrun.py game.rom script.txt [--map build/game.map]     # openMSX + the free C-BIOS, 10 x normal speed. CARTRIDGE ONLY: C-BIOS cannot start disks
msxweb.py game.dsk script.txt                            # WebMSX 6 in headless Chrome, normal speed: real MSX disk system. For start from disk, save, load
```
Script lines: `wait N` (1/50 s) | `tap key [frames]` | `down k` / `up k` | `shot file.png` | `peek C000 16` | `pc` ;
msxrun also `keys a b c`, `peek @name n`, `poke @name xx`, `waitmem @name xx timeout`, `vram 10000 16` (`@name` = a C variable) ; msxweb also `reset` (the disk stays in).

Times: with msxrun the intro starts at 320, the title is there at about 1100. With msxweb the intro starts at about 530, the title is there at about 1500.
WebMSX is only used to test (it is cloned from its own GitHub page when needed); nothing of it is in this toolkit or in a game.
Not tested here: a real MSX2. Ask a tester with a real machine before a game is sold.

**Save tests:** make sure the thing you compare is different every time (a random draw from a fixed start is always the same) and that the game has really written it (drive light) before the `reset`.
