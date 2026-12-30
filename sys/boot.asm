; boot sector of every Stronkie Soft MSX2 disk (720K). Loads ssys to &C400
	org #C000
	defb #EB,#FE,#90,"STRONKIE"
	defw 512
	defb 2
	defw 1
	defb 2
	defw 112,1440
	defb #F9
	defw 3,9,2,0
	ret nc			; &C01E: first call, no RAM in page 0 yet
	ld a,(#FAF8)		; no sub ROM = MSX1
	or a
	jr z,msx1
	di
	ld sp,#D000
	ld de,#C400
	ld c,#1A		; MSX-DOS: address
	call #F37D
	ld de,14
	ld hl,KSEC*256		; drive A
	ld c,#2F		; read sectors
	call #F37D
	di
	xor a
	ld (#C40F),a
	jp #C40C
msx1:	ld de,txt
	ld c,9
	call #F37D
	jr $
txt	defb "THIS GAME NEEDS AN MSX2 WITH 64K$"
	defs #C200-$
