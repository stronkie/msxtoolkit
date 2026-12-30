/* <Game> - MSX2. Created By Mark Stronks, Stronkie Soft (C) 2026 */
#include "msx.h"
#include "banks.h"
#define VERSION "V0.1"
extern const u8 title_ink[],game_pal[],cat[],tiles[],song[];
struct{ u16 best; } sv;
static const u8 inkt[]={0,26,24,20,0};
static void play(void){
 struct sp me={38,80,4,16,0}; u8 x=38,y=80,n=0,bx=60,bd=1; u16 score=0;
 mode(0); bankcopy(MAP_B,MAP_A,bbuf,40*23); tilemap8(bbuf,tiles,0,2,40,23); tobg(0,0,80,200);      /* the clean background */
 ink=2; txt(1,0,"SCORE"); ink=1; txt(24,0,"ESC = STOP"); setpaln(255,game_pal); sput(&me,x,y,cat);
 for(;;){
  in(); if(key==27&&ask("STOP THE GAME?")) break;
  /* a second cat, drawn by the video chip from the sheet: background, then sprite */
  vcmd(bx,256+46,bx,46,14,16,0,V_COPY); bx+=bd; bx+=bd; if(bx>220) bd=255; if(bx<20) bd=1; vcmd(bd==1?0:12,SPR_Y,bx,46,12,16,0,V_SPR);
  if((joy&J_LEFT)&&x>2) x--; if((joy&J_RIGHT)&&x<74) x++; if((joy&J_UP)&&y>62) y-=2; if((joy&J_DOWN)&&y<174) y+=2;
  if(x!=me.x||y!=me.y){ sput(&me,x,y,cat); if(++n==25){ n=0; score++; ink=1; num(7,0,score,5); sfx(S_ding); } }
#ifdef DEMO
  if(score==20) break;
#endif
 }
 if(score>sv.best&&!dev){ sv.best=score; save("GAME.SAV",&sv,sizeof sv); } }
void main(void){ static const char*const it[2]={"START THE GAME","HOW TO PLAY"}; u8 s=0;
 if(!load("GAME.SAV",&sv)) sv.best=0;
 for(;;){
  picbank=TITLE_Z_B; pic(TITLE_Z_A,title_ink,inkt); mus_play(song);
  ink=3; txt(26,21,"BEST"); num(31,21,sv.best,5); ink=2; ctr(24,"Created By Mark Stronks, Stronkie Soft"); ink=1; txt(34,19,VERSION);
#ifdef DEMO
  txt(4,22,"FREE DEMO");
#endif
  s=menu(6,19,it,2,s); if(s==255) s=0; else if(!s) play(); else { mode(1); setpal4(255,inkt); ink=1; ctr(10,"Move with the joystick or cursor keys."); waitkey(); s=0; } } }
