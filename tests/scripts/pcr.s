; pcr.s - for ld09: an 8-bit PC-relative reference to the data
	LOC	0
	ENTRY	start
start	leau	<dat,pcr
	rts
	LOC	3
dat	fcb	1
