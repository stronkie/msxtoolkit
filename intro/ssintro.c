/* SSINTRO - the Stronkie Soft MSX2 boot intro. Don't change it per game. */
#include "msx.h"
extern const u8 logo_z[],logo_pal[]; extern const u8 logo_w,logo_h,logo_x; extern const u8 jingle[];
static u8 buf[12000]; static u8 p0[32],p1[32];
static const u8 rain[]={0x70,0, 0x70,2, 0x70,4, 0x70,6, 0x40,7, 0x00,7, 0x04,7, 0x07,6, 0x07,3, 0x07,0, 0x37,0, 0x74,0};   /* R*16+B, G */
static const u8 glow[]={0x33,0x44,0x55,0x66,0x77,0x77,0x66,0x55};
#define R0 9            /* pens 9-15: rainbow bars, 8: stars */
static u8 sx[18],sy[18];
static u8 skip(void){ return (hit&(J_FIRE|J_FIRE2))||key==27; }
static void lvl(u8 pen,u8 r,u8 g,u8 b,u8 s){ u8*d=p1+(pen<<1); d[0]=((r*s>>3)<<4)|(b*s>>3); d[1]=g*s>>3; }
static u8 up(u16 t,u16 t0){ if(t<t0) return 0; t=(t-t0)>>1; return t>8?8:t; }
void main(void){
 u8 i,p,y,ly=255; u16 t; u8 row=(logo_w*3)>>1;
 mode(0); music_vol=1; bsplit=1; unzx0(logo_z,buf);
 vcmd(0,0,0,0,256,14,0,V_FILL);
 for(i=0;i!=7;i++){ vcmd(0,0,0,14+i*2,256,2,pen0tab[R0+i],V_FILL); vcmd(0,0,0,128+i*2,256,2,pen0tab[R0+6-i],V_FILL); }
 vcmd(0,0,0,142,256,70,0,V_FILL);
 for(i=0;i!=18;i++){ sx[i]=rn(240); sy[i]=26+rn(92); pfill(sx[i],sy[i],1,1,8); }
 tobg(0,0,80,200);
 ink=1; ctr(18,"Many worlds, one hero, one universe.");
 ink=2; ctr(20,"Created By Mark Stronks, Stronkie Soft");
 ink=3; ctr(22,"MSX2  -  (C) 2026");
 for(i=0;i!=18;i++) p0[i]=logo_pal[i]; p1[0]=p0[0]; p1[1]=p0[1];      /* the same sky everywhere: the border has colour 0 too */
 for(i=0;i!=3;i++) setpaln(i,p0);
 mus_play(jingle);
 for(t=0;t!=500;t++){
  in(); if(skip()) break;
  p=t>>2;
  { u8 k=(p%12)<<1; u8*d=bpal+(R0<<1);          /* only the pens that change, straight into the bands */
   for(i=0;i!=7;i++){ y=rain[k]; d[0]=y; d[64]=y; y=rain[k+1]; d[1]=y; d[65]=y; d+=2; k+=2; if(k==24) k=0; } }
  if(!(t&7)){ u8*d=bpal; y=glow[(t>>3)&7]; for(i=0;i!=3;i++){ d[16]=y; d[17]=y&15; d+=32; } }
  if(t<160&&!(t&1)){ lvl(1,7,7,7,up(t,40)); lvl(2,7,5,1,up(t,90)); lvl(3,2,7,7,up(t,140)); setpaln(3,p1); setpaln(4,p1); }
  if(t<46){                     /* the logo drops in from behind the bars and bounces */
   y=(t<30)?(u8)((t*t)/9):(t<44)?100-(((u8)(t-30)*(u8)(44-t))>>1):100;      /* 100 = at its place */
   if(y>100) y=100;
   if(y!=ly){ u8 top=26,off=0,h=logo_h; s16 a=(s16)y-100+28; ly=y;
    if(a<26){ off=26-a; if(off>h) off=h; } else top=a;
    h-=off; if(top+h>120) h=120-top;
    if(h) blit(logo_x,top,logo_w,h,buf+(u16)off*row);
    if(top>26) clean(logo_x,26,logo_w,top-26);
    if((u8)(top+h)<120) clean(logo_x,top+h,logo_w,120-top-h); } }
 }
 for(i=0;i!=32;i++) p0[i]=bpal[i];
 for(i=7;i;i--){ u8 j; for(j=0;j!=32;j++){ if(p0[j]&15) p0[j]--; if(p0[j]>>4) p0[j]-=16; if(p1[j]&15) p1[j]--; if(p1[j]>>4) p1[j]-=16; }
  for(j=0;j!=3;j++) setpaln(j,p0); setpaln(3,p1); setpaln(4,p1); music_vol+=2; waitf(3); }
 black(); mus_stop(); waitf(2); gostart();
}
