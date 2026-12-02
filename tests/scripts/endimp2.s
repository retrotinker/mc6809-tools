; endimp2.s - for ld09: a library member that imports __end too, and
; that endmain.s refers to
	LOC	0
	EXPORT	used
	IMPORT	__end
used	ldd	#__end
	rts
