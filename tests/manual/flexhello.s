* flexhello.s - a FLEX command: print a line, then return to FLEX
PSTRNG	EQU	$CD1E		; FLEX's print string (to an EOT)
WARMS	EQU	$CD03		; FLEX's warm start
	.TEXT
	ENTRY	start
start	LDX	#msg
	JSR	PSTRNG
	JMP	WARMS
msg	FCC	"HELLO FROM FLEX"
	FCB	4
