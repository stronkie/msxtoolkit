#include "msx.h"
u8 joy,hit,key,dev,tmode=1;
static u8 rep,lastj,old[11];
extern volatile u8 keyacc[12];
u8 bmode[5],bpens;                    /* only for CPC programs */
void setcrtc_r7(u8 r){ vdpreg(18,(u8)((u8)(r-30)<<6)); }
const u8 pen0tab[16]={0,0x11,0x22,0x33,0x44,0x55,0x66,0x77,0x88,0x99,0xAA,0xBB,0xCC,0xDD,0xEE,0xFF};
static const u8 kt[88]={'0','1','2','3','4','5','6','7', '8','9','-','^','\\','@','[',';', ':',']',',','.','/',0,'A','B', 'C','D','E','F','G','H','I','J',
 'K','L','M','N','O','P','Q','R', 'S','T','U','V','W','X','Y','Z', 0,0,0,0,0,K_F(1),K_F(2),K_F(3), K_F(4),K_F(5),27,9,0,8,0,13,
 ' ',0,0,8,0,0,0,0, '*','+','/','0','1','2','3','4', '5','6','7','8','9','-',',','.'};
void in(void){
 u8 i,b,m,n,z; static u8 lt; vsync(); key=0; z=(u8)frame-lt>2; lt=(u8)frame;   /* z: the game was busy, look at the taps of the last frames too */
 for(i=0;i!=11;i++){ n=keymap[i]; if(z) keymap[i]=n|=keyacc[i]; keyacc[i]=0; b=n&~old[i]; old[i]=n;
  if(b) for(m=0;m!=8;m++) if(b&(1<<m)){ u8 c=kt[(u8)((i<<3)+m)]; if(c) key=c; } }
 if(key>=K_F(1)&&key<=K_F(5)&&KEYDOWN(KN_SHIFT)) key=key==K_F(5)?K_F(0):key+5;
 n=keymap[11]; if(z) n|=keyacc[11]; keyacc[11]=0; if((n&3)==3||(n&12)==12) n=0; joy=n&63;   /* left + right together: that is a mouse, not a joystick */
 n=keymap[8]; if(n&1) joy|=J_FIRE; if(n&16) joy|=J_LEFT; if(n&32) joy|=J_UP; if(n&64) joy|=J_DOWN; if(n&128) joy|=J_RIGHT;
 n=joy&15;
 if(n&&n==lastj){ if(!--rep){ hit=n; rep=4; } else hit=0; }
 else { hit=n&~lastj; rep=14; }
 lastj=n;
 { static u8 of; n=joy&48; hit|=n&~of; of=n; }
 if(key==13) hit|=J_FIRE;
 if(typing) return;
 if(key=='M') music_key();
 if(key=='D'&&KEYDOWN(KN_CTRL)&&(KEYDOWN(KN_COPY)||KEYDOWN(KN_SHIFT))){ key=0; devkey(); }
}
void waitf(u8 f){ while(f--) vsync(); }
void nokeys(void){ do in(); while(joy||key); }
u8 waitkey(void){ nokeys(); for(;;){ in(); if(hit&J_FIRE) return 13; if(key) return key; if(hit) return 1; } }
u8 wait_or_key(u16 f){ while(f--){ in(); if(hit||key) return 1; } return 0; }
void ch(u8 x,u8 y,char c){ if(y>24) return; putg(x,y,font8+((u16)(u8)(c-32)<<3)); }
void txtw(u8 x,u8 y,u8 w,const char*s){ if(x>39||y>24) return; if(w>40-x) w=40-x; if(w) ptxt(x,y,s,w); }
void txt(u8 x,u8 y,const char*s){ u8 n=0; const char*p=s; while(*p++) n++; txtw(x,y,n,s); }
void ctr(u8 y,const char*s){ u8 n=0; const char*p=s; while(*p++) n++; txt(20-(n>>1),y,s); }
static char nb[12];
char*ntoa_(s32 v){ u8 i=11,neg=0; nb[11]=0; if(v<0){neg=1;v=-v;}
 if(v<65536){ u16 w=(u16)v; do{ nb[--i]='0'+w%10; w/=10; }while(w); }
 else do{ nb[--i]='0'+(u8)(v%10); v/=10; }while(v);
 if(neg) nb[--i]='-'; return nb+i; }
static void rj(u8 x,u8 y,const char*p,u8 w,char pad){ u8 n=0; const char*q=p; while(*q++) n++; while(w>n){ ch(x++,y,pad); w--; } txt(x,y,p); }
void num(u8 x,u8 y,u16 v,u8 w){ rj(x,y,ntoa_(v),w,' '); }
void num0(u8 x,u8 y,u16 v,u8 w){ rj(x,y,ntoa_(v),w,'0'); }
void lnum(u8 x,u8 y,s32 v,u8 w){ rj(x,y,ntoa_(v),w,' '); }
u8 penb(u8 p){ return pen0tab[p&15]; }
void cls(void){ if(paper) fillb(0,0,80,200,penb(paper)); else vcmd(0,0,0,0,256,212,0,V_FILL); }
void fill(u8 x,u8 y,u8 w,u8 h,u8 p){ fillb(x<<1,y<<3,w<<1,h<<3,penb(p)); }
void frm(u8 x,u8 y,u8 w,u8 h,u8 p,u8 b){
 u8 xp=(x<<2)+(x<<1),yl=y<<3,wp=(w<<2)+(w<<1),hl=h<<3; fill(x,y,w,h,b);
 pfill(xp+2,yl+2,wp-4,2,p); pfill(xp+2,yl+hl-4,wp-4,2,p); pfill(xp+2,yl+2,2,hl-4,p); pfill(xp+wp-4,yl+2,2,hl-4,p); }
static const u8 lv[3]={0,4,7}; static u8 tn[34];
static void conv(const u8*k,u8 n){ u8 i,c,g; u8*d=tn; for(i=0;i!=n;i++){ c=*k++; g=c/9; c%=9; *d++=(lv[c/3]<<4)|lv[c%3]; *d++=lv[g]; } }
static void put_(u8 band,const u8*p,u8 n){ u8 b,i; u8*d; for(b=0;b!=5;b++) if(band==255||b==band){ d=bpal+((u16)b<<5); for(i=0;i!=n;i++) d[i]=p[i]; } }
void setpaln(u8 b,const u8*p){ put_(b,p,32); }
void setpal(u8 b,const u8*k){ conv(k,16); put_(b,tn,32); }
void setpal4(u8 b,const u8*k){ conv(k,4); put_(b,tn,8); }
void mode(u8 m){ bsplit=0; tmode=m; paper=0; black(); vsync(); vsync(); cls(); }
void black(void){ u8 i; for(i=0;i!=160;i++) bpal[i]=0; }
static u8 last_[32],haslast;
static void dim(u8 s){ static u8 t[32]; u8 i,a,b; for(i=0;i!=32;i++){ b=last_[i]; a=b>>4; b&=15; a=a>s?a-s:0; b=b>s?b-s:0; t[i]=(a<<4)|b; } put_(255,t,32); }
static void fade_(void){ dim(4); waitf(3); dim(2); waitf(3); put_(255,last_,32); haslast=1; }
void fadeinn(const u8*p){ u8 i; for(i=0;i!=32;i++) last_[i]=p[i]; fade_(); }
void fadein(const u8*k){ conv(k,16); fadeinn(tn); }
void fadeout(void){ if(haslast){ dim(2); waitf(3); dim(4); waitf(3); } black(); waitf(3); }
u8 rn(u8 n){ return ((u16)rnd()*n)>>8; }
static char nm[13]; static const char*setname(const char*n){ u8 i; for(i=0;i!=13;i++) nm[i]=0; for(i=0;n[i]&&i!=12;i++) nm[i]=n[i]; return nm; }
u8 save(const char*n,void*p,u16 len){ return fsave_(setname(n),p,len); }
u8 load(const char*n,void*p){ return fload_(setname(n),p); }
void chain(const char*n){ setname(n); black(); vsync(); mus_stop(); chain_(nm); }

void soff(struct sp*s){ if(s->on){ s->on=0; clean(s->x,s->y,s->w,s->h); } }
void sput(struct sp*s,u8 x,u8 y,const void*p){ u8 ox=s->x,oy=s->y,w=s->w,h=s->h,d; sprbg(x,y,w,h,p);
 if(s->on&&(ox!=x||oy!=y)){
  if(ox<x){ d=x-ox; clean(ox,oy,d<w?d:w,h); } else if(ox>x){ d=ox-x; if(d<w) clean(x+w,oy,d,h); else clean(ox,oy,w,h); }
  if(oy<y){ d=y-oy; clean(ox,oy,w,d<h?d:h); } else if(oy>y){ d=oy-y; if(d<h) clean(ox,y+h,w,d); else clean(ox,oy,w,h); } }
 s->x=x; s->y=y; s->on=1; }

/* sprites drawn by the video chip: x, w in pixels (0-239), picture at sx,sy in video memory (Banks.sheet) */
static void vbox(u8 x0,u8 y0,u8 w,u8 h,u8 up){ u16 x=x0+8; if(up) vcmd(x,212,x,y0+6,w,h,0,V_COPY); else vcmd(x,262+y0,x,212,w,h,0,V_COPY); }
#ifdef HSPRITES
static u8 sat[132];
void hs_on(void){ u8 i; for(i=0;i!=33;i++) sat[i<<2]=216; vpoke(0xF600,sat,132); vreg(5,0xEF); vreg(11,1); vreg(6,0x1F); vreg(8,0x28); }
void hs_off(void){ vreg(8,0x2A); }
void hs_pat(u8 n,const void*p){ vpoke(0xF800+((u16)n<<5),p,32); }
void hs_col(u8 s,const u8*c){ vpoke(0xF400+((u16)s<<4),c,16); }
void hs_put(u8 s,u8 x,u8 y,u8 p){ u8*q=sat+(s<<2); q[0]=y+5; q[1]=x+8; q[2]=p<<2; }
void hs_hide(u8 s){ sat[s<<2]=217; }
void hs_show(u8 n){ sat[n<<2]=216; vpoke(0xF600,sat,((u16)n<<2)+4); }
#endif
void vblit(u8 x,u8 y,u8 w,u8 h,u8 sx,u16 sy){ vcmd(sx,sy,8+x*3,6+y,w*3,h,0,((x|w|sx)&1)?V_COPYP:V_COPY); }
void voff(struct sp*s){ u8 x0=s->x&254; if(s->on){ s->on=0; vcmd(x0+8,262+s->y,x0+8,s->y+6,((s->x+s->w+1)&254)-x0,s->h,0,V_COPY); } }
void vput(struct sp*s,u8 x,u8 y,u16 sx,u16 sy){
 u8 x0=x,x1=x+s->w,y0=y,y1=y+s->h,ox=s->x,oy=s->y;
 if(s->on){ u8 dx=ox>x?ox-x:x-ox,dy=oy>y?oy-y:y-oy;
  if(dx<13&&dy<13&&(u8)(s->h+dy)<45){ if(ox<x0) x0=ox; if((u8)(ox+s->w)>x1) x1=ox+s->w; if(oy<y0) y0=oy; if((u8)(oy+s->h)>y1) y1=oy+s->h; } else voff(s); }
 x0&=254; x1=(x1+1)&254; x1-=x0; y1-=y0; vbox(x0,y0,x1,y1,0); vcmd(sx,sy,(u16)x+8,212+(y-y0),s->w,s->h,0,V_SPR); vbox(x0,y0,x1,y1,1); s->x=x; s->y=y; s->on=1; }
/* layers: many moving things that pass over each other */
#ifdef LAYERS
#ifndef VWORK
#define VWORK 212
#define VWORKH 44
#endif
struct vl vl[LAYERS];
static void vcomp(u8 x0,u8 y0,u8 x1,u8 y1){ struct vl*s=vl; u8 i,a,b; x0&=254; x1=(x1+1)&254; vcmd(x0+8,262+y0,x0+8,VWORK,x1-x0,y1-y0,0,V_COPY);
 for(i=LAYERS;i;i--,s++){ if(!s->on) continue; a=s->y; if(a>=y1) continue; b=a+s->h; if(b<=y0||s->x>=x1||(u8)(s->x+s->w)<=x0) continue; { u16 sy=s->sy; if(a<y0){ sy+=(u8)(y0-a); a=y0; } if(b>y1) b=y1; vcmd(s->sx,sy,(u16)s->x+8,VWORK+(u8)(a-y0),s->w,b-a,0,V_SPR); } }
 vcmd(x0+8,VWORK,x0+8,y0+6,x1-x0,y1-y0,0,V_COPY); }
void vloff(u8 i){ struct vl*s=vl+i; if(s->on){ s->on=0; vcomp(s->x,s->y,s->x+s->w,s->y+s->h); } }
void vlput(u8 i,u8 x,u8 y,u8 w,u8 h,u16 sx,u16 sy){ struct vl*s=vl+i; u8 x0=x,x1=x+w,y0=y,y1=y+h,t;
 if(s->on){ if(s->x==x&&s->y==y&&s->sx==sx&&s->sy==sy&&s->w==w&&s->h==h) return;
  if(s->x<x0) x0=s->x; t=s->x+s->w; if(t>x1) x1=t; if(s->y<y0) y0=s->y; t=s->y+s->h; if(t>y1) y1=t;
  if((u8)(y1-y0)>VWORKH||(u8)(x1-x0)>w+16){ vloff(i); x0=x; x1=x+w; y0=y; y1=y+h; } }
 s->x=x; s->y=y; s->w=w; s->h=h; s->sx=sx; s->sy=sy; s->on=1; vcomp(x0,y0,x1,y1); }
#endif
void setpen(u8 band,u8 pen,u8 k){ u8 b; conv(&k,1); for(b=0;b!=5;b++) if(band==255||b==band){ bpal[((u16)b<<5)+(pen<<1)]=tn[0]; bpal[((u16)b<<5)+(pen<<1)+1]=tn[1]; } }

u8 typing,picbank;
void music_key(void){ mus_on^=1; }
void devkey(void){ dev^=1; { u8 i=ink,p=paper; ink=1; paper=0; txt(37,0,dev?"DEV":"   "); ink=i; paper=p; } }
void split(u8 a,u8 b,u8 c,u8 d,u8 e){ (void)a;(void)b;(void)c;(void)d;(void)e; bsplit=1; }
void picat(u8 b,const void*z,u8 line){           /* strips of 16 lines, 128 bytes per line */
 const u8*s=z; u8 n,l,i; static u16 len[17]; static u8 hd[2];
 if(b) bankcopy(b,s,hd,2); else { hd[0]=s[0]; hd[1]=s[1]; } n=hd[0]; s+=2;
 if(b) bankcopy(b,s,len,n<<1); else for(i=0;i!=(u8)(n<<1);i++) ((u8*)len)[i]=s[i];
 s+=n<<1;
 for(i=0;i!=n;i++){ if(b) unzx0bank(b,s,bbuf); else unzx0(s,bbuf); l=i==(u8)(n-1)?hd[1]:16; vpoke((u16)line<<7,bbuf,(u16)l<<7); line+=l; s+=len[i]; } }
void pic(const void*z,const u8*p0,const u8*p1){
 u8 b; mode(0); picat(picbank,z,0); split(0,0,0,1,1); tmode=1; ink=1; paper=0;
 for(b=0;b!=3;b++) setpaln(b,p0); setpal4(3,p1); setpal4(4,p1); haslast=0; }
#ifndef NO_MENU
u8 menu(u8 x,u8 y,const void*items,u8 n,u8 s){
 const char**it=(const char**)items;
 u8 i,d=1; nokeys();
 for(;;){
  if(d) for(d=0,i=0;i!=n;i++){ ink=(i==s)?1:2; ch(x-2,y+i,(i==s)?'>':' '); txt(x,y+i,it[i]); }
  in(); if(!(frame&127)) rnd();
  if((hit&J_UP)&&s){ s--; d=1; sfx(S_click); } if((hit&J_DOWN)&&s<n-1){ s++; d=1; sfx(S_click); }
  if(hit&J_FIRE){ sfx(S_ok); return s; } if(key==27) return 255; if(d) seed+=frame; } }
#endif
#ifndef NO_ASK
u8 ask(const char*q){                 /* the picture under the box waits in the hidden lines of the background page */
 u8 r,oi=ink,op=paper; vcmd(68,86,0,462,120,24,0,V_COPY); vcmd(68,110,120,462,120,24,0,V_COPY); frm(10,10,20,6,1,0); ink=1; paper=0; ctr(12,q); ctr(14,"Y = YES   N = NO"); nokeys();
 for(;;){ in(); if(key=='Y'||(hit&J_FIRE)){r=1;break;} if(key=='N'||key==27||(hit&J_FIRE2)){r=0;break;} }
 vcmd(0,462,68,86,120,24,0,V_COPY); vcmd(120,462,68,110,120,24,0,V_COPY); ink=oi; paper=op; nokeys(); return r; }
#endif
#ifndef NO_INITIALS
void initials(u8 x,u8 y,char*s,u8 n){
 u8 i=0,k; for(k=0;k!=n;k++) if(!s[k]) s[k]='A'; s[n]=0; nokeys(); typing=1;
 for(;;){ for(k=0;k!=n;k++){ ink=(k==i)?3:1; ch(x+k,y,s[k]); }
  in(); if(hit&J_UP) s[i]=s[i]>='Z'?' ':s[i]==' '?'A':s[i]+1; if(hit&J_DOWN) s[i]=s[i]==' '?'Z':s[i]=='A'?' ':s[i]-1;
  if((hit&J_LEFT)&&i) i--; if((hit&J_RIGHT)&&i<n-1) i++;
  if((key>='A'&&key<='Z')||(key==' '&&!(keymap[11]&16))){ s[i]=key; if(i<n-1) i++; continue; }
  if(key==8){ s[i]=' '; if(i) i--; }
  if(key==13||((hit&J_FIRE)&&key!=' ')){ if(key!=13&&i<n-1){ i++; sfx(S_click); } else break; } }
 typing=0; ink=1; nokeys(); }
#endif
const u8 S_click[]={SEG(2,300,0,160,60,0),END};
const u8 S_ok[]={SEG(3,300,0,200,20,0),SEG(4,200,0,200,30,0),END};
const u8 S_bad[]={SEG(8,900,20,220,15,0),END};
const u8 S_bloop[]={SEG(6,600,-70,220,12,0),END};
const u8 S_ding[]={SEG(14,60,0,230,14,0),END};
const u8 S_boom[]={SEG(5,0,0,250,4,8),SEG(18,0,0,230,12,26),END};
const u8 S_win[]={SEG(6,239,0,230,12,0),SEG(6,190,0,230,12,0),SEG(6,159,0,230,12,0),SEG(20,119,0,240,10,0),END};
const u8 S_lose[]={SEG(10,319,2,230,10,0),SEG(10,379,3,230,10,0),SEG(26,506,6,230,7,0),END};
const u8 S_up[]={SEG(3,319,0,220,10,0),SEG(3,253,0,220,10,0),SEG(3,213,0,220,10,0),SEG(8,159,0,230,18,0),END};
const u8 S_drop[]={SEG(5,0,0,220,34,20),END};
const u8 S_splash[]={SEG(20,0,0,200,9,6),END};
const u8 S_whistle[]={SEG(20,55,0,220,1,0),SEG(4,58,0,180,40,0),END};
