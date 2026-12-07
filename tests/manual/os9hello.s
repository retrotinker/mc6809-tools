* os9hello.s - an OS-9 command: write a line to the standard output
I$WritLn EQU	$8C
F$Exit	EQU	$06
	.TEXT
	ENTRY	start
start	LEAX	msg,PCR		; the line
	LDY	#msglen		; its length
	LDA	#1		; the standard output path
	OS9	I$WritLn
	BCS	exit		; (an error: its code is in B)
	CLRB			; exit status 0
exit	OS9	F$Exit
msg	FCC	"Hello from OS-9"
	FCB	13
msglen	EQU	*-msg
