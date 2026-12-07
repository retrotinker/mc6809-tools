* reset.s - start-up code for a program in ROM: set the stack and the
* direct page, copy the initialized data to RAM, and run main
	.TEXT
	EXPORT	reset
	IMPORT	main,__stack_top,__data_start,__data_end,__data_load
reset	LDS	#__stack_top
	CLRA
	TFR	A,DP		; page 0, where rom.ld puts .direct
	LDX	#__data_load	; the data's image, in the ROM
	LDU	#__data_start	; and its place in RAM
copy	CMPU	#__data_end
	BHS	run
	LDA	,X+
	STA	,U+
	BRA	copy
run	JSR	main
stop	BRA	stop		; main doesn't return
