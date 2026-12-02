; endimp1.s - for ld09: a library member that imports __end (which
; ld09 provides), and that nothing refers to
	LOC	0
	EXPORT	unused
	IMPORT	__end
unused	ldx	#__end
	rts
