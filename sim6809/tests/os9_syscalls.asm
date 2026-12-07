; SIMARGS: --load 0x3123 --data 0x9E00 --param HELLO
; OS9ARGS: -n OS9SYS -d 216 -r -v 1
; sim6809 --os9: F$Fork register setup and the emulated system calls.
; Stdin is empty in the test runner, so I$ReadLn must report E$EOF.
; (the module: ld09 -i, then objcopy09 -O os9 with OS9ARGS; the
; data area's offsets are EQUs, 216 bytes with the stack)
BUF	EQU	0
	.TEXT
	ENTRY	START
START	CMPU	#$9E00		; U = data area
	BNE	FAILED
	CMPD	#6		; D = parameter size: "HELLO" + CR
	BNE	FAILED
	TFR	DP,A		; DP = data page
	CMPA	#$9E
	BNE	FAILED
	CMPS	#$9F00-6	; S = X = parameters at the top of the data area
	BNE	FAILED
	LDY	#6		; echo the parameters: I$WritLn stops at the CR
	LDA	#1
	OS9	$8C
	BCS	FAILED
	CMPY	#6
	BNE	FAILED
	LEAX	BUF,U		; I$ReadLn at end of input: carry set, B = E$EOF
	LDY	#16
	CLRA
	OS9	$8B
	BCC	FAILED
	CMPB	#$D3
	BNE	FAILED
	LEAX	MSG,PCR		; I$Write to stderr is accepted, path 5 is not
	LDY	#3
	LDA	#5
	OS9	$8A
	BCC	FAILED
	CMPB	#$C9		; E$BPNum
	BNE	FAILED
	LEAX	MSG,PCR
	LDY	#3
	LDA	#1
	OS9	$8A
	LDB	#42		; F$Exit with status 42
	OS9	$06
FAILED	LDB	#99
	OS9	$06
MSG	FCC	"OK"
	FCB	13
	END
