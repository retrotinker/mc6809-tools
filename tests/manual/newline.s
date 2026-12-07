* newline.s - start a new line on the screen
CHROUT	EQU	$A002
	.TEXT
	EXPORT	newline
newline	PSHS	A
	LDA	#13
	JSR	[CHROUT]
	PULS	A,PC
