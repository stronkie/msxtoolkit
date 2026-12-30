;; Stronkie Soft MSX2 toolkit - start-up + hardware library (sdasz80)
;; Loaded at &0100 by sys/ssys.asm, linked FIRST. All 64K is RAM; no BIOS while the game runs.
;; Screen 5: 256 x 212, 16 colours. The game area is 240 x 200 in the middle: 40 x 25 cells of 6 x 8 pixels.
;; Video memory: page 0 = screen (lines 212-255: work space), page 1 = clean background, upper 64K = "banks" 4-7
	.module crt0
	.globl	_main, _font8
	.globl  l__INITIALIZER, s__INITIALIZER, s__INITIALIZED, s__DATA, l__DATA, l__INITIALIZED

	.area	_HEADER (ABS)
	.area	_HOME
	.area	_CODE
	.area	_INITIALIZER
	.area	_GSINIT
	.area	_GSFINAL
	.area	_DATA
	.area	_INITIALIZED
	.area	_BSEG
	.area	_BSS
	.area	_HEAP

mtr	.equ	0xC3F0
SYS	.equ	0xC400
SYSVEC	.equ	0xC412		; the jump that was at &0038
	.area	_CODE
start::
	jp	go
	.ascii	"STRONKIE SOFT 2026"
go:	di
	ld	sp,#0xD000
	xor	a			; clear BSS / DATA
	ld	hl,#s__DATA
	ld	bc,#l__DATA
	ld	a,b
	or	c
	jr	z,1$
	ld	(hl),#0
	dec	bc
	ld	a,b
	or	c
	jr	z,1$
	ld	d,h
	ld	e,l
	inc	de
	ldir
1$:	ld	bc,#l__INITIALIZER
	ld	a,b
	or	c
	jr	z,2$
	ld	de,#s__INITIALIZED
	ld	hl,#s__INITIALIZER
	ldir
2$:	ld	a,(0xC40F)		; from disk: let the motor stop
	or	a
	jr	nz,3$
	ld	a,#250
	ld	(mtr),a
3$:	ld	a,#0xC3
	ld	(0x0038),a
	ld	hl,#isr
	ld	(0x0039),hl
	ld	de,#0x1680		; line interrupt on
	call	vreg
	ld	de,#0x028F		; status register 2 is always selected outside the interrupt
	call	vreg
	call	gsinit			; the compiler fills static arrays inside functions here
	ei
	call	_main
	jp	start
	.area	_GSINIT
gsinit:
	.area	_GSFINAL
	ret
	.area	_CODE

vreg:	ld	a,d			; d = value, e = register + &80 (interrupts off)
	out	(0x99),a
	ld	a,e
	out	(0x99),a
	ret
;; ------------------------------------------------------------------
;; interrupts: frame + 4 lines (the bands start at lines 0, 34, 86, 138, 190 of the game area)
;; ------------------------------------------------------------------
isr:	push	af
	ld	a,#1
	out	(0x99),a
	ld	a,#0x8F
	out	(0x99),a
	in	a,(0x99)
	rrca
	jr	nc,isr_v
	push	bc			; --- line interrupt: next band
	push	de
	push	hl
	ld	a,(bnd)
	cp	#4
	jr	nc,1$
	inc	a
	ld	(bnd),a
	ld	c,a
	ld	a,(_bsplit)
	or	a
	ld	a,c
	call	nz,setband
	ld	a,(bnd)
	inc	a
	ld	(intn),a
	dec	a
	call	setline
1$:	pop	hl
	pop	de
	pop	bc
	jr	isr_x
isr_v:	xor	a			; not a line, so it is the frame interrupt
	out	(0x99),a
	ld	a,#0x8F
	out	(0x99),a
	ld	a,(mtr)
	or	a
	jr	z,1$
	dec	a
	ld	(mtr),a
	push	de
	ld	de,#0x0680		; no line interrupts now
	call	vreg
	call	SYSVEC			; for 5 seconds after the disk was used the MSX-DOS interrupt looks first: it stops the motor
	di
	ld	de,#0x1680
	call	vreg
	pop	de
1$:	in	a,(0x99)
	push	bc			; --- frame
	push	de
	push	hl
	push	ix
	push	iy
	xor	a
	ld	(intn),a
	ld	(bnd),a
	call	setband
	xor	a
	call	setline
	ld	hl,(_frame)
	inc	hl
	ld	(_frame),hl
	ld	a,(_kbd_on)
	or	a
	call	nz,keyscan
	call	player
	pop	iy
	pop	ix
	pop	hl
	pop	de
	pop	bc
isr_x:	ld	a,#2
	out	(0x99),a
	ld	a,#0x8F
	out	(0x99),a
	pop	af
	ei
	ret
setline:				; a = band that is on the screen now: interrupt at the end of it
	ld	hl,#lines
	ld	e,a
	ld	d,#0
	add	hl,de
	ld	a,(hl)
	out	(0x99),a
	ld	a,#0x93
	out	(0x99),a
	ret
lines:	.db	39,91,143,195,250
setband:				; a = band 0-4: its 16 colours
	rrca
	rrca
	rrca				; x 32
	ld	e,a
	ld	d,#0
	ld	hl,#_bpal
	add	hl,de
	xor	a
	out	(0x99),a
	ld	a,#0x90
	out	(0x99),a
	ld	bc,#0x209A
	otir
	ret
keyscan:
	ld	hl,#_keymap
	in	a,(0xAA)
	and	#0xF0
	ld	c,a
	ld	b,#11
1$:	ld	a,c
	out	(0xAA),a
	inc	c
	in	a,(0xA9)
	cpl
	call	store
	djnz	1$
	ld	a,#15			; joystick port 1
	out	(0xA0),a
	in	a,(0xA2)
	and	#0xBF			; pin 8 stays as it is: a change wakes up a mouse
	or	#0x03
	out	(0xA1),a
	ld	a,#14
	out	(0xA0),a
	in	a,(0xA2)
	cpl
	and	#0x3F
store:	ld	(hl),a
	push	hl			; remember short taps for in()
	ld	de,#12
	add	hl,de
	or	(hl)
	ld	(hl),a
	pop	hl
	inc	hl
	ret

_vdpreg::				; vdpreg(register, value) A0
	ld	hl,#3
	add	hl,sp
	ld	d,(hl)
	dec	hl
	ld	a,(hl)
	or	#0x80
	ld	e,a
	di
	call	vreg
	ei
	ret
_vsync::				; wait for the next frame
	ld	hl,(_frame)
1$:	halt
	ld	a,(_frame)
	cp	l
	jr	z,1$
	ret
_wait300::				; wait for the next interrupt (5 per frame)
	halt
	ret

;; ------------------------------------------------------------------
;; video memory
;; ------------------------------------------------------------------
vwait:	in	a,(0x99)		; until the video chip is ready with the last command
	rra
	jr	c,vwait
	ret
vread:	ld	b,#0			; read from address c:hl (c = 0, or 4 = upper 64K)
	jr	vset
vwrite:	ld	b,#0x40
vset:	ld	a,h
	rlca
	rlca
	and	#3
	or	c
	di
	out	(0x99),a
	ld	a,#0x8E
	out	(0x99),a
	ld	a,l
	out	(0x99),a
	ld	a,h
	and	#0x3F
	or	b
	out	(0x99),a
	ei
	ret
vexec:	call	vwait			; command: the 15 registers are in vc
	ld	de,#0x2091
	di
	call	vreg
	ei
	ld	hl,#vc
	ld	bc,#0x0F9B
	otir
	ret
_vcmd::					; vcmd(sx,sy,dx,dy,w,h,colour,cmd) in pixels, y 0-255 screen, 256-511 background, 512-1023 banks
	ld	hl,#2
	add	hl,sp
	ld	de,#vc
	ld	bc,#13
	ldir
	xor	a
	ld	(de),a
	inc	de
	ld	a,(hl)
	ld	(de),a
	jp	vexec
_vdone::	jp	vwait
_vreg::					; vreg(register, value)
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	a,(hl)
	di
	out	(0x99),a
	ld	a,e
	or	#0x80
	out	(0x99),a
	ei
	ret
_vpoke::				; vpoke(address, ptr, n): memory -> page 0 / 1, address = line * 128 + x / 2
	call	vwait
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	push	hl
	ex	de,hl
	ld	c,#0
	call	vwrite
	pop	hl
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	ex	de,hl
vout:	ld	a,b			; hl -> video, bc bytes
	or	c
	ret	z
	ld	d,b
	ld	a,c
	or	a
	jr	z,1$
	inc	d
1$:	ld	b,c
	ld	c,#0x98
2$:	otir
	dec	d
	jr	nz,2$
	ret

;; ------------------------------------------------------------------
;; pictures. x, w in units of 3 pixels (0-79), y, h in lines (0-199). Data: 2 pixels per byte, w * 3 / 2 bytes per line (odd w: rounded up)
;; ------------------------------------------------------------------
args5:	ld	hl,#6			; (x,y,w,h,ptr) from the stack
	add	hl,sp
	ld	a,(hl)
	ld	(bx),a
	inc	hl
	ld	a,(hl)
	ld	(by),a
	inc	hl
	ld	a,(hl)
	ld	(bw),a
	inc	hl
	ld	a,(hl)
	ld	(bh),a
	inc	hl
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ld	(bp),de
	ld	hl,#0
	ld	(bpage),hl		; page 0, not see-through
	xor	a
	ld	(babs),a
	ld	a,(bx)
	ld	e,a
	add	a,a
	add	a,e
	add	a,#8
	ld	(px),a
	ld	a,(bw)
	ld	e,a
	add	a,a
	add	a,e
	ld	(pw),a
	ld	a,(bh)			; empty: z
	or	a
	ret	z
	ld	a,(bw)
	or	a
	ret
liney:	ld	a,(by)			; -> a = line in the video page
	ld	e,a
	ld	a,(babs)
	or	a
	ld	a,e
	ret	nz
	add	a,#6
	ret
vaddr:	call	liney			; -> hl = address in page 0 / 1
	ld	h,a
	ld	l,#0
	srl	h
	rr	l
	ld	a,(px)
	srl	a
	or	l
	ld	l,a
	ld	a,(bpage)
	or	a
	ret	z
	set	7,h
	ret

_blit::	push	ix
	call	args5
	call	nz,put
	pop	ix
	ret
_blitm::
	push	ix
	call	args5
	ld	a,#8
	ld	(btr),a
	call	nz,put
	pop	ix
	ret
_blitbg::
	push	ix
	call	args5
	ld	a,#1
	ld	(bpage),a
	call	nz,put
	pop	ix
	ret
put:	ld	a,(btr)
	or	a
	jp	nz,putp
	ld	a,(bx)
	ld	c,a
	ld	a,(bw)
	or	c
	rrca
	jr	c,putp
	call	vwait			; even: bytes straight into the video memory
	call	vaddr
	ld	a,(bh)
	.db	0xDD,0x67	; ld	ixh,a
	ld	a,(pw)
	srl	a
	.db	0xDD,0x6F	; ld	ixl,a
	ld	de,(bp)
1$:	ld	c,#0
	call	vwrite
	ex	de,hl
	.db	0xDD,0x45	; ld	b,ixl
	ld	c,#0x98
	otir
	ex	de,hl
	ld	bc,#128
	add	hl,bc
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	ret
dstvc:	ld	hl,#0			; place, width and height into the command block
	ld	(vc),hl
	ld	(vc+2),hl
	ld	a,(px)
	ld	l,a
	ld	(vc+4),hl
	call	liney
	ld	l,a
	ld	a,(bpage)
	ld	h,a
	ld	(vc+6),hl
	ld	h,#0
	ld	a,(pw)
	ld	l,a
	ld	(vc+8),hl
	ld	a,(bh)
	ld	l,a
	ld	(vc+10),hl
	xor	a
	ld	(vc+13),a
	ret
putp:	call	dstvc			; pixel by pixel through the video chip (odd places, see-through)
	ld	a,(btr)
	or	#0xB0
	ld	(vc+14),a
	ld	hl,(bp)
	ld	a,(hl)
	rrca
	rrca
	rrca
	rrca
	and	#15
	ld	(vc+12),a
	push	hl
	call	vexec
	ld	de,#0xAC91		; register 44 again and again
	di
	call	vreg
	ei
	pop	hl
	ld	a,(bh)
	.db	0xDD,0x67	; ld	ixh,a
	ld	a,(pw)
	ld	b,a
	jr	3$			; the first pixel is on its way
1$:	ld	a,(pw)
	ld	b,a
2$:	in	a,(0x99)
	rlca
	jr	nc,2$
	ld	a,(hl)
	rrca
	rrca
	rrca
	rrca
	and	#15
	out	(0x9B),a
3$:	dec	b
	jr	z,5$
4$:	in	a,(0x99)
	rlca
	jr	nc,4$
	ld	a,(hl)
	and	#15
	out	(0x9B),a
	inc	hl
	djnz	2$
	jr	6$
5$:	inc	hl
6$:	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	ret

_grab::					; screen -> memory, same format as blit
	push	ix
	call	args5
	jr	z,9$
	call	vwait
	call	vaddr
	ld	a,(bh)
	.db	0xDD,0x67	; ld	ixh,a
	ld	a,(pw)
	inc	a
	srl	a
	.db	0xDD,0x6F	; ld	ixl,a
	ld	de,(bp)
1$:	ld	c,#0
	call	vread
	ex	de,hl
	.db	0xDD,0x45	; ld	b,ixl
	ld	a,(bx)
	rrca
	jr	c,3$
	ld	c,#0x98
	inir
	jr	5$
3$:	push	de			; odd x: shift 4 bits
	in	a,(0x98)
	ld	d,a
4$:	in	a,(0x98)
	ld	e,a
	and	#0xF0
	ld	c,a
	ld	a,d
	and	#0x0F
	or	c
	rrca
	rrca
	rrca
	rrca
	ld	(hl),a
	inc	hl
	ld	d,e
	djnz	4$
	pop	de
5$:	ex	de,hl
	ld	bc,#128
	add	hl,bc
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
9$:	pop	ix
	ret

_fillb::				; fillb(x,y,w,h,byte): 2 pixels in a byte, penb(pen) makes it
	push	ix
	call	args5
	jr	z,9$
	call	dstvc
	ld	a,(bp)
	ld	(vc+12),a
	call	fcmd
9$:	pop	ix
	ret
fcmd:	ld	a,(vc+4)		; even place and width: fast command
	ld	c,a
	ld	a,(vc+8)
	or	c
	rrca
	ld	a,#0xC0
	jr	nc,1$
	ld	a,(vc+12)
	and	#15
	ld	(vc+12),a
	ld	a,#0x80
1$:	ld	(vc+14),a
	jp	vexec
_pfill::				; pfill(px 0-239, y, w pixels, h, pen)
	push	ix
	call	args5
	jr	z,9$
	ld	a,(bx)
	add	a,#8
	ld	(px),a
	ld	a,(bw)
	ld	(pw),a
	call	dstvc
	ld	a,(bp)
	and	#15
	ld	c,a
	rlca
	rlca
	rlca
	rlca
	or	c
	ld	(vc+12),a
	call	fcmd
9$:	pop	ix
	ret

;; ------------------------------------------------------------------
;; moving sprites without flicker: the clean background is page 1, the picture is made in lines 212-255
;; ------------------------------------------------------------------
_clean::				; clean(x,y,w,h): background back on the screen
	push	ix
	call	args5
	ld	de,#0x0001
	call	nz,pcopy
	pop	ix
	ret
_tobg::					; tobg(x,y,w,h): this part of the screen becomes background
	push	ix
	call	args5
	ld	de,#0x0100
	call	nz,pcopy
	pop	ix
	ret
pcopy:	push	de			; page e -> page d, same place
	call	dstvc
	pop	de
	ld	hl,(vc+4)
	ld	(vc),hl
	ld	hl,(vc+6)
	ld	h,e
	ld	(vc+2),hl
	ld	h,d
	ld	(vc+6),hl
	ld	a,(vc+4)
	ld	c,a
	ld	a,(vc+8)
	or	c
	rrca
	ld	a,#0xD0
	jr	nc,1$
	ld	a,#0x90
1$:	ld	(vc+14),a
	jp	vexec
_sprbg::				; sprbg(x,y,w,h,ptr): background + sprite (pen 0 see-through), at most 44 lines high
	push	ix
	call	args5
	jr	z,9$
	call	dstvc
	ld	a,(vc+4)		; background -> work space, a little wider so the fast copy can do it
	and	#0xFE
	ld	(vc),a
	ld	(vc+4),a
	ld	a,(vc+6)
	ld	(vc+2),a
	ld	a,#1
	ld	(vc+3),a
	ld	hl,#212
	ld	(vc+6),hl
	ld	a,(vc+8)
	add	a,#2
	and	#0xFE
	ld	(vc+8),a
	ld	a,#0xD0
	ld	(vc+14),a
	call	vexec
	ld	a,(by)
	push	af
	ld	a,#212
	ld	(by),a
	ld	a,#8
	ld	(btr),a
	ld	(babs),a
	call	putp
	call	dstvc			; work space -> screen
	ld	hl,(vc+4)
	ld	(vc),hl
	ld	hl,(vc+6)
	ld	(vc+2),hl
	pop	af
	add	a,#6
	ld	(vc+6),a
	ld	a,#0x90
	ld	(vc+14),a
	call	vexec
9$:	pop	ix
	ret

;; ------------------------------------------------------------------
;; cells of 6 x 8 pixels = 3 bytes x 8 lines
;; ------------------------------------------------------------------
chaddr:	ld	a,d			; e = col, d = row -> hl
	add	a,a
	add	a,a
	add	a,a
	add	a,#6
	ld	h,a
	ld	l,#0
	srl	h
	rr	l
	ld	a,e
	add	a,a
	add	a,e
	add	a,#4
	or	l
	ld	l,a
	ret
_tile::					; tile(col,row,ptr24)
	call	vwait
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	push	bc
	call	chaddr
	pop	de
tile_de:
	ld	a,#8
1$:	push	af
	ld	c,#0
	call	vwrite
	ex	de,hl
	ld	bc,#0x0398
	otir
	ex	de,hl
	ld	bc,#128
	add	hl,bc
	pop	af
	dec	a
	jr	nz,1$
	ret
_tilemap8::				; tilemap8(map,tiles,col,row,w,h)
	push	ix
	ld	ix,#4
	add	ix,sp
	call	vwait
	ld	e,4(ix)
	ld	d,5(ix)
	call	chaddr
	ld	e,0(ix)
	ld	d,1(ix)
	ld	b,7(ix)
1$:	push	bc
	push	hl
	ld	b,6(ix)
2$:	push	bc
	ld	a,(de)
	inc	de
	push	de
	push	hl
	ld	l,a
	ld	h,#0
	add	hl,hl
	add	hl,hl
	add	hl,hl
	ld	d,h
	ld	e,l
	add	hl,hl
	add	hl,de			; x 24
	ld	e,2(ix)
	ld	d,3(ix)
	add	hl,de
	ex	de,hl
	pop	hl
	push	hl
	call	tile_de
	pop	hl
	inc	hl
	inc	hl
	inc	hl
	pop	de
	pop	bc
	djnz	2$
	pop	hl
	ld	bc,#1024
	add	hl,bc
	pop	bc
	djnz	1$
	pop	ix
	ret
_putg::					; putg(col,row,glyph8): the 6 left bits of 8 lines, colours _ink / _paper
	push	ix
	call	vwait
	ld	a,(_ink)		; 4 bytes for 2 pixels: 00 01 10 11
	and	#15
	ld	c,a
	ld	a,(_paper)
	and	#15
	ld	b,a
	rlca
	rlca
	rlca
	rlca
	ld	d,a
	or	b
	ld	hl,#two
	ld	(hl),a
	inc	hl
	ld	a,d
	or	c
	ld	(hl),a
	inc	hl
	ld	a,c
	rlca
	rlca
	rlca
	rlca
	ld	d,a
	or	b
	ld	(hl),a
	inc	hl
	ld	a,d
	or	c
	ld	(hl),a
	ld	hl,#4
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	push	bc
	call	chaddr
	pop	de
	.db	0xDD,0x26,8	; ld	ixh,8
1$:	ld	c,#0
	call	vwrite
	push	hl
	ld	a,(de)
	inc	de
	ld	c,a
	ld	b,#3
2$:	xor	a
	rl	c
	rla
	rl	c
	rla
	ld	hl,#two
	add	a,l
	ld	l,a
	jr	nc,3$
	inc	h
3$:	ld	a,(hl)
	out	(0x98),a
	djnz	2$
	pop	hl
	ld	bc,#128
	add	hl,bc
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	pop	ix
	ret

_ptxt::					; ptxt(col,row,text,n): n characters in one go, spaces after the end of the text
	push	ix			; work space: &C200 4 colours, &C210 40 x 8 bytes
	call	vwait
	ld	a,(_ink)
	and	#15
	ld	c,a
	rlca
	rlca
	rlca
	rlca
	ld	e,a
	ld	a,(_paper)
	and	#15
	ld	b,a
	rlca
	rlca
	rlca
	rlca
	ld	d,a
	ld	hl,#0xC200
	or	b
	ld	(hl),a
	inc	hl
	ld	a,d
	or	c
	ld	(hl),a
	inc	hl
	ld	a,e
	or	b
	ld	(hl),a
	inc	hl
	ld	a,e
	or	c
	ld	(hl),a
	ld	hl,#6
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	b,(hl)
	ex	de,hl
	ld	de,#0xC210
1$:	ld	a,(hl)
	or	a
	jr	z,2$
	inc	hl
	jr	3$
2$:	ld	a,#32
3$:	push	hl
	push	bc
	push	de
	sub	#32
	ld	l,a
	ld	h,#0
	add	hl,hl
	add	hl,hl
	add	hl,hl
	ld	bc,#_font8
	add	hl,bc
	ex	de,hl
	ld	bc,#40
	.rept	8
	ld	a,(de)
	ld	(hl),a
	inc	de
	add	hl,bc
	.endm
	pop	de
	pop	bc
	pop	hl
	inc	de
	djnz	1$
	ld	hl,#4
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	inc	hl
	inc	hl
	ld	a,(hl)
	.db	0xDD,0x6F	; ld	ixl,a
	call	chaddr
	ld	de,#0xC210
	.db	0xDD,0x26,8	; ld	ixh,8
4$:	ld	c,#0
	call	vwrite
	push	hl
	push	de
	.db	0xDD,0x45	; ld	b,ixl
	ld	h,#0xC2
5$:	ld	a,(de)
	inc	de
	ld	c,a
	.rept	3
	xor	a
	rl	c
	rla
	rl	c
	rla
	ld	l,a
	ld	a,(hl)
	out	(0x98),a
	.endm
	djnz	5$
	pop	hl
	ld	bc,#40
	add	hl,bc
	ex	de,hl
	pop	hl
	ld	bc,#128
	add	hl,bc
	.db	0xDD,0x25	; dec	ixh
	jr	nz,4$
	pop	ix
	ret

;; ------------------------------------------------------------------
;; the extra 64K = upper half of the video memory, addresses &4000-&7FFF in bank 4-7 like on the CPC
;; ------------------------------------------------------------------
bankhl:	ld	b,a			; a = bank, hl = &4000-&7FFF -> c:hl
	ld	a,h
	and	#0x3F
	ld	h,a
	ld	a,b
	and	#3
	rrca
	rrca
	or	h
	ld	h,a
	ld	c,#4
	ret
_bankcopy::				; bankcopy(bank,src,dst,n): the one in &4000-&7FFF is in the bank (both: src)
	call	vwait
	ld	hl,#2
	add	hl,sp
	ld	a,(hl)
	inc	hl
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	push	de
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	pop	hl			; hl = src, de = dst, bc = n, a = bank
	push	bc
	ld	b,a
	ld	a,h
	sub	#0x40
	cp	#0x40
	ld	a,b
	jr	nc,5$
	call	bankhl
	call	vread
	pop	bc
	ld	a,b
	or	c
	ret	z
	ex	de,hl
	ld	d,b
	ld	a,c
	or	a
	jr	z,1$
	inc	d
1$:	ld	b,c
	ld	c,#0x98
2$:	inir
	dec	d
	jr	nz,2$
	ret
5$:	ex	de,hl
	call	bankhl
	call	vwrite
	pop	bc
	ex	de,hl
	jp	vout
_bankstrz::				; bankstrz(bank,src,dst): a text, up to and with the 0
	call	vwait
	ld	hl,#2
	add	hl,sp
	ld	a,(hl)
	inc	hl
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	push	de
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	pop	hl
	call	bankhl
	call	vread
1$:	in	a,(0x98)
	ld	(de),a
	inc	de
	or	a
	jr	nz,1$
	ret
_unzx0bank::				; unzx0bank(bank,src,dst)
	call	vwait
	ld	hl,#2
	add	hl,sp
	ld	a,(hl)
	inc	hl
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	push	bc
	ex	de,hl
	call	bankhl
	call	vread
	pop	de
dzv:					; ZX0 decoder by Einar Saukas (standard, forward)
	ld	bc,#0xFFFF
	push	bc
	inc	bc
	ld	a,#0x80
dv_lit:	call	dv_elias
	push	af
8$:	in	a,(0x98)		; packed data come from the video memory
	ld	(de),a
	inc	de
	dec	bc
	ld	a,b
	or	c
	jr	nz,8$
	pop	af
	add	a,a
	jr	c,dv_new
	call	dv_elias
dv_copy: ex	(sp),hl
	push	hl
	add	hl,de
	ldir
	pop	hl
	ex	(sp),hl
	add	a,a
	jr	nc,dv_lit
dv_new:	pop	bc
	ld	c,#0xFE
	call	dv_loop
	inc	c
	ret	z
	ld	b,c
	ex	af,af'
	in	a,(0x98)
	ld	c,a
	ex	af,af'
	rr	b
	rr	c
	push	bc
	ld	bc,#1
	call	nc,dv_back
	inc	bc
	jr	dv_copy
dv_elias: inc	c
dv_loop: add	a,a
	jr	nz,dv_skip
	in	a,(0x98)
	rla
dv_skip: ret	c
dv_back: add	a,a
	rl	c
	rl	b
	jr	dv_loop

_unzx0::				; unzx0(src,dst)
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	a,(hl)
	inc	hl
	ld	h,(hl)
	ld	l,a
	ex	de,hl
dzx0:					; ZX0 decoder by Einar Saukas (standard, forward)
	ld	bc,#0xFFFF
	push	bc
	inc	bc
	ld	a,#0x80
dz_lit:	call	dz_elias
	ldir
	add	a,a
	jr	c,dz_new
	call	dz_elias
dz_copy: ex	(sp),hl
	push	hl
	add	hl,de
	ldir
	pop	hl
	ex	(sp),hl
	add	a,a
	jr	nc,dz_lit
dz_new:	pop	bc
	ld	c,#0xFE
	call	dz_loop
	inc	c
	ret	z
	ld	b,c
	ld	c,(hl)
	inc	hl
	rr	b
	rr	c
	push	bc
	ld	bc,#1
	call	nc,dz_back
	inc	bc
	jr	dz_copy
dz_elias: inc	c
dz_loop: add	a,a
	jr	nz,dz_skip
	ld	a,(hl)
	inc	hl
	rla
dz_skip: ret	c
dz_back: add	a,a
	rl	c
	rl	b
	jr	dz_loop

;; ------------------------------------------------------------------
;; files: sys/ssys.asm does the work
;; ------------------------------------------------------------------
_fload_::				; u8 fload_(name,dst)
	ld	hl,#2
	add	hl,sp
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	inc	hl
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ld	h,b
	ld	l,c
	call	vwait
	call	SYS
	ld	l,a
	ret
_fsave_::				; u8 fsave_(name,src,n)
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	push	de
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	pop	hl
	call	vwait
	call	SYS+3
	ld	l,a
	ret
_chain_::				; chain_(name)
	call	vwait
	pop	hl
	pop	hl
	jp	SYS+6
_gostart::	call	vwait
	jp	SYS+9
_rnd::					; 0-255 (16 bit xorshift)
	ld	hl,(_seed)
	ld	a,h
	or	l
	jr	nz,1$
	ld	hl,#0xACE1
1$:	ld	a,h
	rra
	ld	a,l
	rra
	xor	h
	ld	h,a
	ld	a,l
	rra
	ld	a,h
	rra
	xor	l
	ld	l,a
	xor	h
	ld	h,a
	ld	(_seed),hl
	ld	a,l
	ret				; result in A (sdcccall 1) and L

;; ------------------------------------------------------------------
;; PSG music + sound effects, once per frame from the interrupt (same songs and effects as the CPC toolkit)
;; ------------------------------------------------------------------
ay_quiet:
	ld	b,#3
	ld	c,#8
1$:	ld	a,c
	out	(0xA0),a
	xor	a
	out	(0xA1),a
	inc	c
	djnz	1$
	ret
_mus_play::				; mus_play(song)
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ex	de,hl
	di
	ld	(ix_save),ix
	ld	ix,#voices
	ld	b,#3
1$:	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	0(ix),e			; position
	ld	1(ix),d
	ld	2(ix),e			; loop start
	ld	3(ix),d
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	4(ix),e			; envelope start
	ld	5(ix),d
	ld	6(ix),e
	ld	7(ix),d
	ld	8(ix),#1		; frames left
	ld	9(ix),#0		; note
	ld	de,#10
	add	ix,de
	djnz	1$
	ld	a,(hl)			; 1 = loop
	ld	(mloop),a
	ld	ix,(ix_save)
	ld	a,#1
	ld	(mplay),a
	ei
	ret
_mus_stop::
	di
	xor	a
	ld	(mplay),a
	ld	(sfxn),a
	call	ay_quiet
	ei
	ret
_sfx_::					; sfx_(ptr): segments dur,per lo,hi,dlo,dhi,vol,voldec,noise ... 0
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	di
	ld	(sfxp),de
	ld	a,#1
	ld	(sfxn),a
	xor	a
	ld	(sfxd),a
	ei
	ret

player:
	ld	a,#0xB8			; tones on, noise off (MSX: bit 7 on, bit 6 off)
	ld	(mixer),a
	xor	a
	ld	(regs+8),a
	ld	(regs+9),a
	ld	(regs+10),a
	ld	a,(mplay)
	or	a
	jp	z,pl_sfx
	ld	ix,#voices
	ld	iy,#regs
	ld	c,#0
pl_v:	push	bc
	dec	8(ix)
	jr	nz,pl_env
pl_next: ld	l,0(ix)
	ld	h,1(ix)
	ld	a,(hl)
	cp	#0xFF
	jr	nz,1$
	ld	a,(mloop)
	or	a
	jr	nz,2$
	ld	9(ix),#0		; song over: silent
	ld	8(ix),#200
	jr	pl_env
2$:	ld	a,2(ix)
	ld	0(ix),a
	ld	a,3(ix)
	ld	1(ix),a
	jr	pl_next
1$:	ld	9(ix),a
	inc	hl
	ld	a,(hl)
	ld	8(ix),a
	inc	hl
	ld	0(ix),l
	ld	1(ix),h
	ld	a,4(ix)			; restart the envelope
	ld	6(ix),a
	ld	a,5(ix)
	ld	7(ix),a
	ld	a,9(ix)
	or	a
	jr	z,pl_env
	bit	7,a
	jr	nz,3$
	ld	l,a			; note -> period
	ld	h,#0
	add	hl,hl
	ld	de,#periods-2
	add	hl,de
	ld	a,(hl)
	ld	0(iy),a
	inc	hl
	ld	a,(hl)
	ld	1(iy),a
	jr	pl_env
3$:	and	#31
	call	noi178
	ld	(regs+6),a
pl_env:	ld	a,9(ix)
	or	a
	jr	z,pl_done
	ld	l,6(ix)
	ld	h,7(ix)
	ld	a,(hl)
	bit	7,a			; bit 7 = hold here
	jr	nz,1$
	inc	hl
	ld	6(ix),l
	ld	7(ix),h
1$:	and	#15
	ld	b,a
	ld	a,(_mus_on)
	or	a
	jr	z,pl_done
	ld	a,(_music_vol)
	ld	e,a
	ld	a,b
	sub	e
	jr	nc,2$
	xor	a
2$:	ld	b,a
	ld	a,8(ix)			; tiny gap at the end of a note
	cp	#2
	jr	nc,4$
	ld	b,#0
4$:	pop	de
	push	de
	ld	a,e			; voice number
	ld	hl,#regs+8
	add	a,l
	ld	l,a
	jr	nc,3$
	inc	h
3$:	ld	(hl),b
	bit	7,9(ix)
	jr	z,pl_done
	ld	hl,#noisemix		; drum: noise on, tone off
	ld	d,#0
	add	hl,de
	ld	a,(mixer)
	xor	(hl)
	ld	(mixer),a
pl_done:
	ld	de,#10
	add	ix,de
	inc	iy
	inc	iy
	pop	bc
	inc	c
	ld	a,c
	cp	#3
	jp	nz,pl_v

pl_sfx:	ld	a,(sfxn)		; effects take over channel C
	or	a
	jr	z,pl_out
	ld	a,(sfxd)
	or	a
	jr	nz,1$
	ld	hl,(sfxp)
	ld	a,(hl)
	or	a
	jr	nz,2$
	ld	(sfxn),a
	jr	pl_out
2$:	ld	de,#sfxd
	ld	bc,#8
	ldir
	ld	(sfxp),hl
1$:	ld	hl,#sfxd
	dec	(hl)
	ld	hl,(sfxper)
	call	per178
	ld	(regs+4),hl
	ld	hl,(sfxper)
	ld	de,(sfxdel)
	add	hl,de
	ld	(sfxper),hl
	ld	a,(sfxvol)
	ld	b,a
	rrca
	rrca
	rrca
	rrca
	and	#15
	ld	(regs+10),a
	ld	a,(sfxdec)
	ld	c,a
	ld	a,b
	sub	c
	jr	nc,3$
	xor	a
3$:	ld	(sfxvol),a
	ld	a,(mixer)
	and	#0x9B
	ld	b,a
	ld	a,(sfxnoi)
	or	a
	jr	z,4$
	call	noi178
	ld	(regs+6),a
	ld	a,b
	and	#0xDF
	or	#4			; noise only
	ld	(mixer),a
	jr	pl_out
4$:	ld	a,b
	or	#0x20
	ld	(mixer),a

pl_out:	ld	a,(mixer)
	ld	(regs+7),a
	ld	hl,#regs
	ld	bc,#0x0BA1
	xor	a
1$:	out	(0xA0),a
	inc	b
	outi
	inc	a
	djnz	1$
	ret
noi178:	ld	e,a			; noise x 1.78, at most 31
	add	a,a
	srl	e
	srl	e
	sub	e
	cp	#32
	ret	c
	ld	a,#31
	ret
per178:	ld	d,h			; hl = hl x 1.78, at most 4095 (effects are written for the 1 MHz CPC)
	ld	e,l
	add	hl,hl
	srl	d
	rr	e
	srl	d
	rr	e
	or	a
	sbc	hl,de
	srl	d
	rr	e
	srl	d
	rr	e
	srl	d
	rr	e
	add	hl,de
	ld	a,h
	cp	#16
	ret	c
	ld	hl,#4095
	ret
noisemix: .db	0x09,0x12,0x24
	.include "periods.inc"

	.area	_DATA
_frame::	.ds	2
_keymap::	.ds	12
_keyacc::	.ds	12		; must stay behind keymap
_intn::
intn:		.ds	1
bnd:		.ds	1
_bpal::		.ds	160
_bsplit::	.ds	1
vc:		.ds	15
two:		.ds	4
bx:		.ds	1
by:		.ds	1
bw:		.ds	1
bh:		.ds	1
bp:		.ds	2
bpage:		.ds	1		; 1 = background page. btr must stay behind it
btr:		.ds	1		; 8 = pen 0 see-through
babs:		.ds	1
px:		.ds	1
pw:		.ds	1
_ink::		.ds	1
_paper::	.ds	1
_seed::		.ds	2
_bgbank::	.ds	1		; not used, for CPC programs
_sprm::		.ds	1		; not used
ix_save:	.ds	2
voices:		.ds	30
mloop:		.ds	1
mplay:		.ds	1
mixer:		.ds	1
regs:		.ds	14
sfxp:		.ds	2
sfxn:		.ds	1
sfxd:		.ds	1
sfxper:		.ds	2
sfxdel:		.ds	2
sfxvol:		.ds	1
sfxdec:		.ds	1
sfxnoi:		.ds	1
	.area	_INITIALIZED
_kbd_on::	.ds	1
_mus_on::	.ds	1
_music_vol::	.ds	1
	.area	_INITIALIZER
	.db	1,1,2
