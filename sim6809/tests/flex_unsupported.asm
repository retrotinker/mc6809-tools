; sim6809 --flex: a DOS entry point that isn't emulated stops the program
	ENTRY	START
START	JSR	$CD1B		; INBUFF
	END
