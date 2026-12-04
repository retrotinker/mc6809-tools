; opexp.s - an unknown operation is an error, not a label: as86 took a
; name followed by anything but an operation for a label and the rest for
; a comment (lwasm's ZMB, or a mistyped directive, assembled to nothing),
; and an indented name alone for a label.  Labels in column 1, alone or
; with a comment, a label with a colon anywhere, = and EQU still work.

	.text
start	lda	#1
	zmb	3
	foo
bar	3
col1
	lab2:
lab3	; a comment
x9	= 5
y9	equ	6
	rts
