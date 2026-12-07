; sim6809 --flex: running code in FLEX's memory other than at a DOS entry
; point (here, the middle of FMS) stops the program
	ENTRY	START
START	JMP	$D400
	END
