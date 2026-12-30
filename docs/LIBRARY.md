# Library (lib/msx.h has every function)

**Memory:** &0100 program and variables (limit &B800 = 46K, `cc.sh` checks it) | &B800 `bbuf`, 2048 bytes | &C100 `PASS`, 128 bytes that stay when
another program part is started | &C400 loader (`sys/ssys.asm`) | stack below &D000 | above that: MSX-DOS. All of &0000-&BFFF is RAM; no BIOS calls.

**Video memory:** page 0 = screen (lines 212-255 = work space for sprites), page 1 (y 256-511) = clean background (y 468-511 used by `ask()`),
y 512-1023 = the extra 64K = "banks" 4-7. Put data in them with `Banks` in msxgfx.py (makes GAME.B4-B7 and banks.h), read them with `bankcopy()` / `unzx0bank()`.

**Screen:** screen 5, 16 of 512 colours everywhere. The game area is 240 x 200 in the middle: **40 x 25 cells of 6 x 8 pixels**.
`blit()` and friends count x in units of 3 pixels (0-79), 2 units = 1 cell. A picture takes `SZ(w,h)` bytes. Even x and w are the fastest.
`mode()` clears the screen. Text has 5 x 7 letters, capitals and small, in any colour (`ink`, `paper`). `txt()` and `txtw()` draw a whole text in one go: write a changing line once with `txtw()` (it fills up with spaces) instead of clearing it first, that flickers.

**Colours:** `setpal()` takes CPC ink numbers 0-26, `setpaln()` real MSX colours (`msxgfx.pal()`), `split(..)` + a band number = other colours per band
(lines 0-33, 34-85, 86-137, 138-189, 190-199). The border has colour 0: keep colour 0 the same in all bands. Keep text row 17 empty at a band change.

**Sprites, two ways:**
1. `struct sp s={x,y,w,h,0}; sput(&s,x,y,data); soff(&s);` after `tobg(0,0,80,200)`. No flicker, sprite data in memory, at most 44 lines high. About 4 ms for 12 x 16.
2. Fast: a sheet in the video memory. `Banks.sheet('SPR',pixels 256 wide)`, then `vcmd(sx,SPR_Y+sy,x+8,y+6,w,h,0,V_SPR)`: the video chip draws while the program goes on.
   Put the background back with `vcmd(x+8,y+6+256,x+8,y+6,w,h,0,V_COPY)` (x and w even). Use this for games with many moving things.

3. Things that pass over each other: `-DLAYERS=12`, then `vlput(layer,x,y,w,h,sx,sy)` / `vloff(layer)` (x in pixels 0-239, layer 0 at the back). Every thing stays whole and
   an unchanged thing costs nothing. Clear `vl[i].on` after a new background. At most 44 lines high, or `-DVWORK=896 -DVWORKH=80` with the last 16K free. More than 4 moving
   things: draw half of them each frame (Ghost Zappers).
4. Hardware sprites: `-DHSPRITES`, `hs_on()`, `hs_pat(n,sprite16(..))`, `hs_col(sprite,16 pens)`, `hs_put()`, `hs_hide()`, then `hs_show(n)`; `hs_off()` before another page. 32 of 16 x 16,
   at most 8 on a line, one colour per line. Good for beams, shots and small people. They live in hidden lines 488-511 of the background page.

**Pieces:** `Pieces(B)` in msxgfx.py puts many small pictures in one sheet; show one with `SHOW(xb,y,NAME,k)`. `vblit()` is the same with your own position.
**One colour:** `setpen(band,pen,cpc ink)`, band 255 = everywhere. `vreg(7,pen)` = border colour.
**No room in the extra 64K:** pack a sheet with `strips()` and unpack it into the last 16K when it is needed (`slot()` in Ghost Zappers: Tycoon, `ovl.py --keep7`),
or give it as a file (`mkgame.py --file build/X.BIN:X.BIN`) and `load("X.BIN",buffer)`.

`vcmd()` works in real screen pixels: the game area starts at 8,6. `vdone()` waits for the last command; every library function does that itself.

**Title:** `titlepic()` in make_data.py, then `picbank=TITLE_Z_B; pic(TITLE_Z_A,title_ink,inks5);`: picture on rows 0-16, text on rows 18-24.
A full picture: `strips(i)` in a bank and `picat(bank,address,0)`.

**Sound:** `mus_play(song)`, `sfx(S_ding)`; own effects with `SEG(...)`. Music text and effects are the same as in the CPC toolkit, the pitch is corrected here.

**Files:** (names built in the program, like DEVSAVE1-3.SAV, or with a short ending: give `--save NAME:2044` to mkgame.py) `load()` / `save()` with names like GAME.SAV. `mkgame.py` finds the names in the program and keeps 2044 bytes for each on the disk. `load()` = 0: never saved.
A program bigger than 46K: `chain("GAME2.BIN")`, or overlays (`lib/overlay.h`, `tools/ovl.py`: main program up to &97FF, parts of 8K at &9800).

**SDCC 4.2 traps:** `if((x+=4)>=50)` does not store x when it is false: write `x+=4; if(x>=50)`; no chained array assignment (`a[i]=b[i]=1`), write two;
no statement expressions; a loop `i+=2` needs `<`, not `!=`. Do not give a u32 struct member as argument. Do not name your own functions `tile`, `grab`, `clean`.
