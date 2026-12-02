; ocdata.s - for objcopy09's tests: 12 bytes of code that refer to 4 of
; data, which ld09 -D can put just after the code (where ld09's padding
; of the code to 16 bytes would be)

	.text
	entry	start
start:	lda	#1
	ldx	#dat
	rts
	fcb	1,2,3,4,5
	.data
dat:	fcb	$aa,$bb,$cc
