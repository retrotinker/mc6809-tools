* romprog.s - print a message three times, counting in a direct-page
* variable; the message is initialized data, which reset.s copies to RAM
OUT	EQU	$FF00		; the board's output port (sim6809's)
EXIT	EQU	$FF02		; and the simulator's exit-status port
	.TEXT
	EXPORT	main
main	LDA	#3
	STA	<count
again	LDX	#msg
next	LDA	,X+
	BEQ	done
	STA	OUT
	BRA	next
done	DEC	<count
	BNE	again
	CLRA
	STA	EXIT		; exit status 0
	LOC	2
count	RMB	1
	.DATA
msg	FCC	"HELLO FROM ROM"
	FCB	10,0
