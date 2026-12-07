* vectors.s - the 6809's vectors, $FFF0 to $FFFF: reset, and an RTI
* for each interrupt
	IMPORT	reset
	LOC	4
	FDB	0		; $FFF0 (reserved)
	FDB	ignore,ignore	; SWI3, SWI2
	FDB	ignore,ignore	; FIRQ, IRQ
	FDB	ignore,ignore	; SWI, NMI
	FDB	reset		; reset
	.TEXT
ignore	RTI
