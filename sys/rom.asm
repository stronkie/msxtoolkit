; first 8K of every cartridge (ASCII8 mapper): header + ssys
	org #4000
	defb "AB"
	defw init,0,0,0,0,0,0
	defb "STRONKIE SOFT 2026"
init:	ld a,(#002D)
	or a
	jr z,msx1
	di
	ld hl,kern
	ld de,#C400
	ld bc,#0800
	ldir
	ld a,1
	ld (#C40F),a
	jp #C40C
msx1:	ld hl,txt
r_1:	ld a,(hl)
	inc hl
	or a
	jr z,$
	call #00A2
	jr r_1
txt	defb "THIS GAME NEEDS AN MSX2 WITH 64K",0
kern:
