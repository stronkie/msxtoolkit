; Stronkie Soft MSX2 system: stays in memory at &C400 while a game runs.
; Loads files from the disk (MSX-DOS sector calls, &F37D) or from the cartridge. The file table is put behind it by mkgame.py.
; &C100-&C17F PASS  &C3F0 motor counter  &C400 this  &CC00-&CDFF sector buffer  stack below &D000
sbuf	equ #CC00
mtr	equ #C3F0
	org #C400
	jp g_load		; hl=name de=address          -> a=1 good
	jp g_save		; hl=name de=address bc=bytes -> a=1 good
	jp k_chain		; hl=name: load at &0100 and start
	jp k_start		; loading picture, extra data, GAME.BIN
	jp k_boot
media	defb 0			; &C40F: 0 disk, 1 cartridge
cfgram	defb 0
cfgrom	defb 0
sysvec	defs 3
oldvec	defs 3

k_boot:	di
	ld sp,#D000
	xor a
	ld (mtr),a
	ld a,(media)
	or a
	jr nz,kb_rom
	ld hl,errv		; our own answer to disk errors: try again, no text on the screen
	ld (#F323),hl
	ld a,(#F342)		; disk: RAM in page 1 too. Slot number e000sspp
	ld e,a
	in a,(#A8)
	ld d,a
	rlca
	rlca
	xor e
	and 3			; same primary slot as page 3 (nearly every MSX2)?
	jr nz,kb_ens
	ld a,e
	and 3
	add a,a
	add a,a
	ld c,a
	ld a,d
	and #F3
	or c
	out (#A8),a
	bit 7,e
	jr z,kb_go
	ld a,e
	and #0C
	ld c,a
	ld a,(#FFFF)
	cpl
	and #F3
	or c
	ld (#FFFF),a
	jr kb_go
kb_ens:	ld a,e
	ld h,#40
	call #0024
	di
	jr kb_go
kb_rom:	in a,(#A8)		; cartridge: page 1 = we, page 3 = RAM. Make the two settings
	ld b,a
	rlca
	rlca
	and 3
	ld c,a			; RAM primary slot
	ld a,b
	and #0C
	ld d,a			; cartridge primary in page 1
	ld hl,#FCC1
	ld b,0
	add hl,bc
	bit 7,(hl)
	ld b,c			; b*&55 = the same slot in all pages
	ld a,b
	add a,a
	add a,a
	or b
	ld e,a
	add a,a
	add a,a
	add a,a
	add a,a
	or e
	ld (cfgram),a
	and #F3
	or d
	ld (cfgrom),a
	jr z,k_1
	ld a,(#FFFF)
	cpl
	rlca
	rlca
	and 3
	ld b,a
	add a,a
	add a,a
	or b
	ld e,a
	add a,a
	add a,a
	add a,a
	add a,a
	or e
	ld (#FFFF),a
k_1:	ld a,(cfgram)
	out (#A8),a
	ld hl,romint
	ld de,#0038
	ld bc,romint_e-romint
	ldir
kb_go:	ld hl,#0038
	ld de,sysvec
	ld bc,3
	ldir
	ld hl,n_intro
	ld de,vtab		; screen 5, 212 lines, 50 Hz, colour 0 is a colour, no sprites
	ld c,0
k_2:	ld a,(de)
	cp #FF
	jr z,k_3
	out (#99),a
	inc de
	ld a,(de)
	inc de
	out (#99),a
	jr k_2
k_3:	push hl
	call black
	call vclear
	pop hl
	jp k_chain
vtab	defb 6,#80, #62,#81, #1F,#82, 0,#87, #2A,#88, #82,#89, 0,#8D, 0,#8E, 0,#8F, 0,#92, 0,#97, 0,#AD, #FF
romint:	push af
	in a,(#99)
	pop af
	ei
	ret
romint_e:
n_intro	defb "SSINTRO.BIN",0
n_game	defb "GAME.BIN",0
n_load	defb "LOADING.SCR",0
n_bank	defb "GAME.B4",0

black:	xor a
	out (#99),a
	ld a,#90
	out (#99),a
	ld b,32
	xor a
k_4:	out (#9A),a
	djnz k_4
	ret
vclear:	ld a,36			; the video chip sets all 128K to 0: 256 x 1024
	out (#99),a
	ld a,#91
	out (#99),a
	ld hl,vclr
	ld bc,#0B9B
	otir
	ld a,2
	out (#99),a
	ld a,#8F
	out (#99),a
vc_w:	in a,(#99)
	rra
	jr c,vc_w
	xor a
	out (#99),a
	ld a,#8F
	out (#99),a
	ret
vclr	defb 0,0,0,0, 0,1, 0,4, 0,0,#C0

; ---- the disk ROM needs its own interrupt and status register 0
son:	di
	ld (keep),hl
	push de
	push bc
	ld hl,#0038
	ld de,oldvec
	ld bc,3
	ldir
	ld hl,sysvec
	ld de,#0038
	ld c,3
	ldir
	ld de,#0600
	call regs
	call quiet
	pop bc
	pop de
	ld hl,(keep)
	ei
	ret
soff:	di
	push af
	ld hl,oldvec
	ld de,#0038
	ld bc,3
	ldir
	ld de,#1602
	call regs
	ld a,(media)
	or a
	jr nz,k_6
	ld a,250		; the game's interrupt calls the disk system for 5 seconds: it stops the motor
	ld (mtr),a
k_6:	pop af
	ei
	ret
regs:	ld a,d
	out (#99),a
	ld a,#80
	out (#99),a
	ld a,e
	out (#99),a
	ld a,#8F
	out (#99),a
	ret
quiet:	ld a,7
	out (#A0),a
	ld a,#B8
	out (#A1),a
	ld b,3
	ld c,8
k_7:	ld a,c
	out (#A0),a
	xor a
	out (#A1),a
	inc c
	djnz k_7
	ret
keep	defs 2

; ---- file table: 12 name, 2 block, 2 length, 1 flag (1 = save file)
find:	ld ix,ktab		; hl=name -> ix, nc = found
k_8:	ld a,(ix+0)
	or a
	scf
	ret z
	push hl
	push ix
	ld b,12
k_9:	ld a,(hl)
	cp (ix+0)
	jr nz,k_11
	or a
	jr z,k_10
	inc hl
	inc ix
	djnz k_9
k_10:	pop ix
	pop hl
	or a
	ret
k_11:	pop ix
	pop hl
	ld bc,17
	add ix,bc
	jr k_8
entry:	ld l,(ix+12)
	ld h,(ix+13)
	ld (blk),hl
	ld l,(ix+14)
	ld h,(ix+15)
	ld (rem),hl
	ret
blk	defs 2
rem	defs 2
rw	defs 1
dst	defs 2

; read b blocks of 512 from (blk) to de, blk goes on. carry = error
rdsec:	ld a,(media)
	or a
	jr nz,rdrom
	xor a
	ld (rw),a
dskio:	ld c,0
	push bc			; blocks
	push ix
	push iy
	push de
	ld a,5
	ld (tries),a
	xor a
	ld (bad),a
	ld c,#1A		; address
	call #F37D
	pop de
	pop iy
	pop ix
	pop bc
	push bc
	push ix
	push iy
	ld h,b
	ld l,0			; drive A
	ld de,(blk)
	ld a,(rw)
	add a,#2F		; &2F read, &30 write sectors
	ld c,a
	call #F37D
	pop iy
	pop ix
	pop bc
	ei
	ld c,a
	ld a,(bad)
	or c
	scf
	ret nz
	ld hl,(blk)
	ld c,b
	ld b,0
	add hl,bc
	ld (blk),hl
	or a
	ret
errv	defw errh
errh:	ld hl,tries
	dec (hl)
	ld c,1			; again
	ret nz
	ld a,c
	ld (bad),a
	ld c,0			; give up
	ret
tries	defs 1
bad	defs 1
rdrom:	push bc
	push de
	di
	ld hl,(blk)
	ld a,l
	and 15
	add a,a
	or #40
	ld d,a
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl		; h = block/16
	ld a,(cfgrom)
	out (#A8),a
	ld a,h
	ld (#6000),a		; ASCII8 mapper, bank at &4000
	ld h,d
	ld l,0
	ld de,sbuf
	ld bc,512
	ldir
	ld a,(cfgram)
	out (#A8),a
	ei
	pop de
	ld a,d
	cp sbuf/256
	jr z,k_14
	ld hl,sbuf
	ld bc,512
	ldir
k_14:	ld hl,(blk)
	inc hl
	ld (blk),hl
	pop bc
	djnz rdrom
	or a
	ret

; a whole program: pieces of 15.5K through &8000, copied down (address <= &8000)
bulk:	ld (dst),de
k_15:	ld hl,(rem)
	ld a,h
	or l
	ret z
	ld de,511
	add hl,de
	ld a,h
	srl a			; blocks left
	cp 32
	jr c,k_16
	ld a,31
k_16:	ld b,a
	push bc
	ld de,#8000
	call rdsec
	pop bc
	ret c
	ld a,b
	add a,a
	ld b,a
	ld c,0			; bytes read
	ld hl,(rem)
	or a
	sbc hl,bc
	jr nc,k_17
	ld bc,(rem)
	ld hl,0
k_17:	ld (rem),hl
	ld hl,#8000
	ld de,(dst)
	ldir
	ld (dst),de
	jr k_15

k_chain:call find
	jr c,kfail
	call son
	ld de,#0100
	call entry
	call bulk
	jr c,kfail
	di
	ld hl,0
	ld (oldvec),hl
	ld sp,#D000
	jp #0100
kfail:	di			; red border = disk error or file not there
	ld a,0
	out (#99),a
	ld a,#90
	out (#99),a
	ld a,#70
	out (#9A),a
	xor a
	out (#9A),a
	halt

k_start:ld sp,#D000
	call son
	di
	call black
	call vclear
	ei
	ld hl,n_load
	call big
	jr c,k_18
	ld hl,#8020
	ld de,0
	call strips
	di
	ld hl,#8000
	xor a
	out (#99),a
	ld a,#90
	out (#99),a
	ld bc,#209A
	otir
	ei
k_18:	ld a,"4"
k_19:	ld (n_bank+6),a
	ld hl,n_bank
	call big
	jr c,k_21
	di
	ld a,(n_bank+6)
	sub "0"			; 4-7 = the upper 64K of the video memory
	out (#99),a
	ld a,#8E
	out (#99),a
	xor a
	out (#99),a
	ld a,#40
	out (#99),a
	ei
	ld hl,#8000
	ld bc,#0098
	ld a,64
k_20:	otir
	dec a
	jr nz,k_20
k_21:	ld a,(n_bank+6)
	inc a
	cp "8"
	jr nz,k_19
	ld a,(media)		; a cartridge is so fast: show the picture for 2.5 seconds
	or a
	jr z,k_nw
	ei
	ld b,125
k_wt:	halt
	djnz k_wt
k_nw:	ld hl,n_game
	jp k_chain
big:	call find		; file of at most 16K to &8000
	ret c
	call entry
	ld hl,(rem)
	ld de,511
	add hl,de
	srl h
	ld a,h
	ld de,#8000
k_22:	ld b,a
	sub 16
	jr c,k_23
	ld b,16
	push af
	call big2
	pop af
	jr nz,k_22
	or a
	ret
k_23:	call big2
	or a
	ret
big2:	push bc
	push de
	call rdsec
	pop de
	pop bc
	jp c,kfail
	ld a,b
	add a,a
	add a,d
	ld d,a
	ret

; picture: n, lines of the last strip, n lengths, then ZX0 strips of 16 lines x 128 bytes. hl=picture de=video address
strips:	di
	xor a
	out (#99),a
	ld a,#8E
	out (#99),a
	ld a,e
	out (#99),a
	ld a,d
	or #40
	out (#99),a
	ei
	ld b,(hl)
	inc hl
	ld c,(hl)
	inc hl
	ld e,b
	ld d,0
	add hl,de
	add hl,de
k_24:	push bc
	ld de,#4000
	call dzx0
	pop bc
	push hl
	push bc
	ld a,16
	dec b
	jr nz,k_25
	ld a,c
k_25:	ld hl,#4000
	ld c,#98
k_26:	ld b,128
	otir
	dec a
	jr nz,k_26
	pop bc
	pop hl
	djnz k_24
	ret
dzx0:	ld bc,#FFFF		; ZX0 decoder by Einar Saukas
	push bc
	inc bc
	ld a,#80
dz_lit:	call dz_el
	ldir
	add a,a
	jr c,dz_new
	call dz_el
dz_cop:	ex (sp),hl
	push hl
	add hl,de
	ldir
	pop hl
	ex (sp),hl
	add a,a
	jr nc,dz_lit
dz_new:	pop bc
	ld c,#FE
	call dz_lp
	inc c
	ret z
	ld b,c
	ld c,(hl)
	inc hl
	rr b
	rr c
	push bc
	ld bc,1
	call nc,dz_bk
	inc bc
	jr dz_cop
dz_el:	inc c
dz_lp:	add a,a
	jr nz,dz_sk
	ld a,(hl)
	inc hl
	rla
dz_sk:	ret c
dz_bk:	add a,a
	rl c
	rl b
	jr dz_lp

; ---- files for the game
g_load:	push ix			; the C program needs its ix (and iy) back, found or not
	push iy
	call k_load
	pop iy
	pop ix
	ret
g_save:	push ix
	push iy
	call k_save
	pop iy
	pop ix
	ret
k_load:	call find
	ld a,0
	ret c
	push ix
	push iy
	call son
	ld (dst),de
	call entry
	bit 0,(ix+16)
	jp nz,l_save
l_loop:	ld hl,(rem)
	ld a,h
	or l
	jr z,l_ok
	ld a,h
	srl a			; whole blocks left
	jr z,l_one
	ld b,a
	ld a,(dst+1)
	sub #80
	jr c,l_one
	cp #40
	jr nc,l_one
	srl a
	neg
	add a,32		; blocks up to &BFFF
	cp b
	jr nc,k_27
	ld b,a
k_27:	or a
	jr z,l_one
	push bc
	ld de,(dst)
	call rdsec
	pop bc
	jr c,l_bad
	ld a,b
	add a,a
	ld b,a
	ld c,0
	ld hl,(dst)
	add hl,bc
	ld (dst),hl
	ld hl,(rem)
	or a
	sbc hl,bc
	ld (rem),hl
	jr l_loop
l_one:	ld b,1
	ld de,sbuf
	call rdsec
	jr c,l_bad
	ld hl,sbuf
	call part
	jr l_loop
l_ok:	ld a,1
	jr l_end
l_bad:	xor a
l_end:	call soff
	pop iy
	pop ix
	ret
part:	ld bc,512		; min(512,rem) bytes hl -> dst
partbc:	push hl
	ld hl,(rem)
	or a
	sbc hl,bc
	jr nc,k_28
	ld bc,(rem)
	ld hl,0
k_28:	ld (rem),hl
	pop hl
	ld a,b
	or c
	ret z
	ld de,(dst)
	ldir
	ld (dst),de
	ret
l_save:	ld b,1
	ld de,sbuf
	call rdsec
	jr c,l_bad
	ld hl,(sbuf)
	ld de,#5353		; "SS"
	or a
	sbc hl,de
	jr nz,l_bad		; never saved
	ld hl,(sbuf+2)
	ld (rem),hl
	ld hl,sbuf+4
	ld bc,508
	call partbc
	jp l_loop
k_save:	push bc			; find changes bc
	call find
	pop bc
	jr c,s_no
	ld a,(media)
	or a
	jr nz,s_no
	bit 0,(ix+16)
	jr z,s_no
	ld l,(ix+14)		; room for it? (4 bytes are ours)
	ld h,(ix+15)
	dec hl
	dec hl
	dec hl
	dec hl
	or a
	sbc hl,bc
	jr c,s_no
	push ix
	push iy
	call son
	call entry
	ld (rem),bc
	ld (dst),de
	ld hl,#5353
	ld (sbuf),hl
	ld (sbuf+2),bc
	ld de,sbuf+4
	ld bc,508
k_29:	ld hl,(rem)
	or a
	sbc hl,bc
	jr nc,k_30
	ld bc,(rem)
	ld hl,0
k_30:	ld (rem),hl
	ld hl,(dst)
	ld a,b
	or c
	jr z,k_31
	ldir
k_31:	ld (dst),hl
	ld b,1
	ld de,sbuf
	ld a,1
	ld (rw),a
	call dskio
	jp c,l_bad
	ld hl,(rem)
	ld a,h
	or l
	jp z,l_ok
	ld de,sbuf
	ld bc,512
	jr k_29
s_no:	xor a
	ret
ktab:
