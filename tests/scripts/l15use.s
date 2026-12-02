; l15use.s - for ld09: refers to l15def.s's symbols
	LOC	0
	ENTRY	start
	IMPORT	last,f
start	ldx	#last
	jsr	f
	rts
