/* Stronkie Soft MSX2 toolkit - C side. See docs/LIBRARY.md. Same function names as the CPC toolkit. */
#ifndef MSX_H
#define MSX_H
typedef unsigned char u8; typedef signed char s8; typedef unsigned int u16; typedef int s16; typedef unsigned long u32; typedef long s32;
#define A0 __sdcccall(0)
#define MSX 1
/* --- crt0.s --- */
extern volatile u8 intn;                 /* 0 = frame, 2-5 = the beam is in band 1-4 (4: past line 138) */
extern volatile u16 frame; extern volatile u8 keymap[12];   /* rows 0-10 of the MSX keyboard, 11 = joystick 1 */
extern u8 bpal[160], bsplit, kbd_on, mus_on, music_vol, ink, paper, font8[768], bgbank, sprm;
extern const u8 pen0tab[16];
extern u16 seed;
void vdpreg(u8 r,u8 v) A0;                               /* write a video chip register */
void vsync(void); void wait300(void);
/* x, w in units of 3 pixels (0-79 = 240 pixels), y, h in lines (0-199). A picture has w * 3 / 2 bytes per line: SZ(w,h) bytes */
#define SZ(w,h) (((w)*3+1)/2*(h))
void blit(u8 xb,u8 y,u8 wb,u8 h,const void*p) A0;
void blitm(u8 xb,u8 y,u8 wb,u8 h,const void*p) A0;     /* pen 0 see-through */
void grab(u8 xb,u8 y,u8 wb,u8 h,void*p) A0;            /* buffer of SZ(w,h) bytes */
void fillb(u8 xb,u8 y,u8 wb,u8 h,u8 v) A0;             /* v = penb(pen) */
void pfill(u8 px,u8 y,u8 w,u8 h,u8 pen) A0;            /* the same in pixels, px 0-239 */
/* flicker-free sprites, at most 44 lines high: the clean background is in video page 1 */
void sprbg(u8 xb,u8 y,u8 wb,u8 h,const void*p) A0; void clean(u8 xb,u8 y,u8 wb,u8 h) A0;
void tobg(u8 xb,u8 y,u8 wb,u8 h) A0; void blitbg(u8 xb,u8 y,u8 wb,u8 h,const void*p) A0;
struct sp{ u8 x,y,w,h,on; }; void sput(struct sp*s,u8 xb,u8 y,const void*p); void soff(struct sp*s);  /* set w,h first; on = 0 */
/* the same with a picture from a sheet in the video memory, drawn by the video chip: fast. x (0-239) and s->w in pixels */
/* with -DLAYERS=12 (number of things): things that pass over each other stay whole. Layer 0 is at the back. Nothing happens when a thing did not change.
   Highest thing: 44 lines; with room in the extra video memory more: -DVWORK=896 -DVWORKH=80 (the first line and the height of the work space) */
struct vl{ u8 x,y,w,h,on; u16 sx,sy; }; extern struct vl vl[]; void vlput(u8 layer,u8 x,u8 y,u8 w,u8 h,u16 sx,u16 sy); void vloff(u8 layer);
void vput(struct sp*s,u8 x,u8 y,u16 sx,u16 sy); void voff(struct sp*s);
/* blit() with a picture from a sheet in the video memory: x and w in units of 3 pixels like blit(), sx in pixels, sy = line 512-1023 */
void vblit(u8 xb,u8 y,u8 wb,u8 h,u8 sx,u16 sy);
#define SHOW(x,y,N,k) vblit(x,y,N##_W/3,N##_H,N##_X+(k)*N##_W,N##_S)   /* piece k of family N, see msxgfx Pieces */
/* 32 hardware sprites of 16 x 16, no flicker, no background to restore, at most 8 on one line; each line of a sprite has its own colour.
   They live in the hidden lines 488-511 of the background page. x = 0-239 (left edge -8..), y = 0-199, in pixels */
void hs_on(void); void hs_off(void);
void hs_pat(u8 n,const void*bits32);                   /* picture n = 0-63: msxgfx.sprite16() */
void hs_col(u8 spr,const u8*pens16);                   /* 16 pens for the 16 lines of sprite spr */
void hs_put(u8 spr,u8 x,u8 y,u8 pic); void hs_hide(u8 spr);   /* only in memory .. */
void hs_show(u8 n);                                    /* .. until this puts sprites 0 to n-1 on the screen, right after in() */
void vreg(u8 r,u8 v) A0;
/* the video chip does the work, in pixels. y 0-211 screen (game area starts at 8,6), 256-467 background, 512-1023 banks (Banks.sheet) */
void vcmd(u16 sx,u16 sy,u16 dx,u16 dy,u16 w,u16 h,u8 col,u8 cmd) A0; void vdone(void);
#define V_COPY 0xD0                      /* fast copy: x and w even */
#define V_COPYP 0x90                     /* copy, any place */
#define V_SPR 0x98                       /* copy, pen 0 see-through */
#define V_FILL 0xC0                      /* fill with col (2 pixels in a byte): x and w even */
#define V_LINE 0x70
void vpoke(u16 addr,const void*p,u16 n) A0;            /* addr = line * 128 + x / 2, pages 0 and 1 */
#define CELL 24                                        /* bytes per 6 x 8 cell */
void tile(u8 col,u8 row,const u8*t) A0;                /* col 0-39 row 0-24 */
void tilemap8(const u8*map,const u8*tiles,u8 col,u8 row,u8 w,u8 h) A0;
void putg(u8 col,u8 row,const u8*g) A0;                /* 8 bytes, the 6 left bits count */
#define putg1 putg
void ptxt(u8 col,u8 row,const char*s,u8 n) A0;         /* fast text, n = 1-40; txt() and txtw() use it */
void bankstrz(u8 b,const void*src,void*dst) A0;         /* a text that ends with 0, from a bank */
#define bbuf ((u8*)0xB800)               /* 2048 bytes, always free for you between two library calls */
void bankcopy(u8 b,const void*src,void*dst,u16 n) A0;   /* bank 4-7, addresses 0x4000-0x7FFF = in the bank */
void unzx0(const void*src,void*dst) A0; void unzx0bank(u8 b,const void*src,void*dst) A0;
u8 rnd(void);
void mus_play(const void*song) A0; void mus_stop(void); void sfx_(const u8*p) A0;
u8 fload_(const char*n,void*p) A0; u8 fsave_(const char*n,const void*p,u16 len) A0; void chain_(const char*n) A0; void gostart(void);
#define ONROM (*(u8*)0xC40F)             /* 1 = started from a cartridge: save() does nothing */
/* --- util.c --- */
#define J_UP 1
#define J_DOWN 2
#define J_LEFT 4
#define J_RIGHT 8
#define J_FIRE 16
#define J_FIRE2 32
#define K_RET 13
#define K_ESC 27
#define K_DEL 8
#define K_F(n) (200+(n))                  /* F1-F5; with SHIFT F6-F9, f0 */
extern u8 joy, hit, key, dev, tmode;   /* held, new (with repeat), new key as ASCII, dev mode, text mode */
#define KEYDOWN(n) (keymap[(n)>>3]&(1<<((n)&7)))
#define KN_COPY 50                       /* GRAPH */
#define KN_CTRL 49
#define KN_SHIFT 48
#define KN_SPACE 64
void in(void);                         /* wait a frame + read keys */
void waitf(u8 frames); u8 waitkey(void); void nokeys(void);
u8 wait_or_key(u16 frames);
void ch(u8 x,u8 y,char c); void txt(u8 x,u8 y,const char*s); void ctr(u8 y,const char*s);
void txtw(u8 x,u8 y,u8 w,const char*s);                 /* pad with spaces to width w */
void num(u8 x,u8 y,u16 v,u8 w); void num0(u8 x,u8 y,u16 v,u8 w); void lnum(u8 x,u8 y,s32 v,u8 w);
char*ntoa_(s32 v);
void cls(void); void fill(u8 x,u8 y,u8 w,u8 h,u8 pen);  /* cells */
void frm(u8 x,u8 y,u8 w,u8 h,u8 pen,u8 back);           /* framed box, cells */
void setpal(u8 band,const u8*inks);                     /* 16 colours (+ 1, not used) as CPC ink numbers 0-26; band 0-4, 255 = all */
void setpaln(u8 band,const u8*pal);                     /* 16 MSX colours of 2 bytes: R * 16 + B, G (0-7): msxgfx.pal() */
void fadeinn(const u8*pal);
void setpen(u8 band,u8 pen,u8 ink);                     /* one colour (CPC ink number), band 255 = all */
void mode(u8 m);                                        /* clears the screen, black, no bands. m only remembered in tmode */
void black(void); void fadein(const u8*inks); void fadeout(void);
u8 rn(u8 n);                                            /* 0..n-1 */
u8 save(const char*name,void*p,u16 n); u8 load(const char*name,void*p);
void chain(const char*name);                            /* load + start another program part; 128 bytes at PASS and the banks stay */
#define PASS ((void*)0xC100)
u8 penb(u8 pen);                                        /* 2 pixels of this pen */
void music_key(void); void devkey(void);                /* M and CTRL+GRAPH+D: called by in() */
extern u8 typing;                                       /* 1 = M / D are letters, not switches */
void setpal4(u8 band,const u8*inks5);                   /* only pens 0-3 of one band */
void split(u8 m0,u8 m1,u8 m2,u8 m3,u8 m4);              /* own colours per band (lines 0-33,34-85,86-137,138-189,190-199) */
void pic(const void*z,const u8*pal,const u8*inks5);     /* title: picture on rows 0-16 (msxgfx.titlepic), text rows 17-24 with colours inks5 */
void picat(u8 b,const void*z,u8 line);                  /* picture (msxgfx.strips) from bank b (0 = memory) at video line 0-255 */
extern u8 picbank;                                      /* bank (4-7) that holds the picture for pic(), 0 = main memory */
u8 menu(u8 x,u8 y,const void*items,u8 n,u8 sel);  /* menu with > cursor, returns the choice, 255 = ESC */
u8 ask(const char*q);                                   /* yes/no box in the middle: 1 = yes (screen is put back) */
void initials(u8 x,u8 y,char*s,u8 n);                   /* joystick or keys */

/* sound: SEG(frames, period, period change, volume 0-255, volume drop per frame, noise 0-31) ... END */
#define SEG(d,p,dp,v,dc,n) (d),(u8)(p),(u8)((u16)(p)>>8),(u8)(dp),(u8)((u16)(dp)>>8),(v),(dc),(n)
#define END 0
#define sfx(p) sfx_(p)
extern const u8 S_click[],S_ok[],S_bad[],S_bloop[],S_ding[],S_boom[],S_win[],S_lose[],S_up[],S_drop[],S_splash[],S_whistle[];
#endif
