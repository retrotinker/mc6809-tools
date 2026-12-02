; endmain.s - for ld09: calls endimp2.s's function
	LOC	0
	ENTRY	start
	IMPORT	used
start	jsr	used
	rts
