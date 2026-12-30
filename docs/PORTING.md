# From CPC 6128 to MSX2

The functions have the same names, so most of the C code stays as it is.

```sh
cp -r <repo>/6128/src <repo>/MSX2/src        # (or CPC6128/src)
```
1. `build.sh`: `. "${MSXTK:-/home/claude/msxtoolkit}/setup.sh"`, output names `..._MSX2_V0.1.dsk`, one `--bank` per bank file that is made. The CPC form of
   the `mkgame.py` line works too. `make_data.py` that uses `CPCTK`: set `CPCTK=$MSXTK`; `import cpcgfx` finds a version that makes MSX data. Now build and look.
2. **The art.** `cpcgfx.py` turns 2 (mode 0) or 4 (mode 1) CPC pixels into 3 MSX pixels: good enough to see the game run, not to sell. Draw it again with `msxgfx.py`:
   16 of 512 colours, 6 x 8 cells, no mode 0 / mode 1 difference any more.
3. **Sizes.** A cell is `CELL` = 24 bytes, not 16: look for `*16`, `<<4` and `tiles+n*16`. A picture of w units x h lines is `SZ(w,h)` bytes, not w*h: look at every
   `static u8 bg[...]` for `grab()`. Wrong sizes give garbled tiles, and with `grab()` overwritten variables.
4. **Colours.** `bpal[...]` stops with an error on purpose (other format): use `setpal(band,..)` / `setpaln(..)`. `bmode`, `bpens` do nothing.
   The border is always colour 0. `mode(1)` text can use all 16 colours.
5. **Screen memory.** There is none at &C000. `unzx0(...,0xC000)` with `zx0(screen(..))` data is understood; other uses need `blit()`, `vcmd()` or `vpoke()`.
6. **Letters:** changed characters in `font8` must be 6 wide (the menu cursors of Robot and Superpipes).
7. **Memory:** programs may go up to &B7FF (CPC: &9DFF), overlays are at &9800 (8K). Fixed addresses such as &9A00 or &9E00 must go: use `bbuf`.
8. **Texts:** "Amstrad CPC", "CPC 6128 V0.1", `RUN"DISC`, COPY key -> MSX2, GRAPH key. Also in the title pictures.
9. **Speed:** `sput()` costs about 4 ms for 12 x 16 pixels. Many moving things: sheets + `vcmd(..,V_SPR)`.
10. A cartridge cannot save: say so in the menu when `ONROM` is 1.
11. Give the disk version a real test with `msxweb.py`: save, `reset`, load, and the high scores.
12. Example of a finished port: Stronkie Soft Dev Tycoon, folder `MSX2/src`.
