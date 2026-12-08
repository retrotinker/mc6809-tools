; disasm.s - for objdump09 -d: every kind of relocated operand (imported,
; another counter's, PC-relative, direct page, indexed, indirect), and
; data in code (an illegal opcode, a skipped area, relocated words, an
; instruction cut short at the end of the counter)
	import	ext, dpext
	LOC	0
start	ldx	#msg		; another counter's label
	ldd	#ext+3		; an import plus an offset
	lda	<dpext		; direct page
	jsr	ext		; extended
	jsr	[ext]		; extended indirect
	ldd	ext,x		; 16-bit indexed
	leax	msg,pcr		; PC-relative, another counter
	leay	ext,pcr		; PC-relative, an import
	ldu	[msg+2,pcr]	; indirect PC-relative
	lbsr	ext		; long branches out of the module
	lbeq	sub1
	bra	start		; a local branch
	bsr	*		; to itself
	leax	loop,pcr	; a local PC-relative label
	lda	>$80		; extended, forced
	fcb	$01		; not an instruction
	fcb	$10,$01		; an illegal page 2 opcode
	rmb	3		; skipped
	fdb	start		; relocated words that aren't operands
	fdb	ext+1
loop	fcb	$b6		; LDA extended, cut short
	LOC	1
msg	fcc	"HI"
	fcb	0
sub1	rts
