* main.s - the main program: print two lines with print, from libio.a
	.TEXT
	ENTRY	start
	IMPORT	print
start	LEAX	line1,PCR
	JSR	print
	LEAX	line2,PCR
	JSR	print
	RTS
	.DATA
line1	FCC	"MODULES"
	FCB	13,0
line2	FCC	"AND A LIBRARY"
	FCB	13,0
