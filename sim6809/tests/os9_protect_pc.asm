; OS9ARGS: -n PP -d 100 -r -v 1
; sim6809 --os9 stops when the PC leaves the module (exit status 125):
; JMP to an absolute address works only where the module was assembled
; (the module: ld09 -i, then objcopy09 -O os9 with OS9ARGS; the
; data area's offsets are EQUs, 100 bytes with the stack)
	.TEXT
	ENTRY	START
START	JMP	THERE
THERE	CLRB
	OS9	$06
	END
