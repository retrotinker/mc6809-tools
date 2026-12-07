* hello.s - print a line on a Color Computer or Dragon, through Color
* BASIC's character output routine, and return to BASIC
CHROUT	EQU	$A002		; holds the address of BASIC's output routine
	.TEXT
	ENTRY	start
start	LEAX	msg,PCR		; X walks the message
loop	LDA	,X+
	BEQ	done		; a 0 ends it
	JSR	[CHROUT]
	BRA	loop
done	RTS			; back to BASIC
	.DATA
msg	FCC	"HELLO FROM AS09"
	FCB	13,0
