* print.s - print the string at X, up to a 0, through Color BASIC's
* character output routine
CHROUT	EQU	$A002
	.TEXT
	EXPORT	print
print	PSHS	A,X		; keep the caller's A and X
next	LDA	,X+
	BEQ	done
	JSR	[CHROUT]
	BRA	next
done	PULS	A,X,PC		; and return
