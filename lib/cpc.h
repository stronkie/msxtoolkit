/* a CPC 6128 game finds the MSX library here, see docs/PORTING.md */
#ifndef CPC_COMPAT
#define CPC_COMPAT
#include "msx.h"
extern u8 bmode[5],bpens;                          /* screen modes do not exist here: writing them does nothing */
#define bpal bpal_cpc_is_different                 /* the colours of a band have another format: use setpal / setpaln */
void setcrtc_r7(u8 r);                             /* 30 = normal, 29 / 31: the picture shakes */
/* a full picture made with zx0(screen(..)) goes to the screen, not to memory */
#define unzx0(s,d) ((u16)(d)==0xC000?picat(0,s,6):unzx0(s,d))
#define unzx0bank(b,s,d) ((u16)(d)==0xC000?picat(b,s,6):unzx0bank(b,s,d))
#endif
