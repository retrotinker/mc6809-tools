; OS9ARGS: -n PW -d 100 -r -v 1
; sim6809 --os9 stops a write outside the data area (exit status 125)
; (the module: ld09 -i, then objcopy09 -O os9 with OS9ARGS; the
; data area's offsets are EQUs, 100 bytes with the stack)
	.TEXT
	ENTRY	START
START	LDA	#1
	STA	$0400		; absolute address: not position-independent
	CLRB
	OS9	$06
	END
