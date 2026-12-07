; setdp.s - SETDP takes effect from its line on: the first LDA cnt,
; before the SETDP, is extended, the one after it direct (as09 began
; each pass with the DP the last pass ended with, so both were direct)
zp	EQU	$0010
cnt	EQU	$2010
	ORG	$3000
	LDA	zp
	LDA	cnt
	SETDP	$20
	LDA	cnt
	LDA	zp
