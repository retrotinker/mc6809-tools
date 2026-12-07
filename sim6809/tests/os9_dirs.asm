; SIMARGS: --load 0x2000 --data 0x8000
; OS9ARGS: -n OS9DIRS -d 230 -r -v 1
; sim6809 --os9: F$Mem (ask, grow, use the new memory, too much, shrink),
; and directories: I$MakDir, a file in it, I$ChgDir into it, the
; directory read (I$Open with DIR.) as RBF's 32-byte entries, whose names
; are printed, I$ChgDir back; the root (where sim6809 starts: its ".."
; and "." have the same LSN) and its name (I$GetStt SS.DevNm: H0); the
; directory's ".." the LSN of its parent's "."; then I$Delete of the
; file, and of the directory, refused (E$FNA) until its D attribute is
; turned off (I$GetStt SS.FD shows it, I$SetStt SS.Attr turns it off; it
; can't be opened as a directory then), as RBF has it.
; (the module: ld09 -i, then objcopy09 -O os9 with OS9ARGS; the
; data area's offsets are EQUs, 230 bytes with the stack)
PATH	EQU	0
SAVEU	EQU	1
ENT	EQU	3
ENT2	EQU	35
SAVE3	EQU	67
	.TEXT
	ENTRY	START
START	STU	SAVEU,U
	LEAX	FILE,PCR	; (what a failed run left goes: the file, and
	OS9	$87		; the directory, its D attribute off first)
	LEAX	DNAME,PCR
	LDA	#$81
	OS9	$84
	BCS	NOLEFT
	STA	PATH,U
	LDB	#$1C
	LDX	#$3F
	OS9	$8E
	LDA	PATH,U
	OS9	$8F
	LEAX	DNAME,PCR
	OS9	$87
NOLEFT
	LDD	#0		; F$Mem 0: the size, 1 page (D), its end (Y)
	OS9	$07
	LBCS	FAILED
	CMPD	#$100
	LBNE	FAILED
	CMPY	#$8100
	LBNE	FAILED
	LDD	#$1001		; grow to $1001: whole pages, $1100
	OS9	$07
	LBCS	FAILED
	CMPD	#$1100
	LBNE	FAILED
	CMPY	#$9100
	LBNE	FAILED
	LDA	#$5A		; the new memory can be written
	STA	$90FF
	LDD	#$7000		; up to $F000 is free; $FF00 is the I/O
	OS9	$07
	LBCS	FAILED
	LDD	#$7F01		; past it: E$MemFul
	OS9	$07
	LBCC	FAILED
	CMPB	#$CF
	LBNE	FAILED
	LDD	#$200		; shrink
	OS9	$07
	LBCS	FAILED
	CMPY	#$8200
	LBNE	FAILED
	LEAX	DNAME,PCR	; I$MakDir; again is E$CEF
	LDB	#$3F
	OS9	$85
	LBCS	FAILED
	LEAX	DNAME,PCR
	LDB	#$3F
	OS9	$85
	LBCC	FAILED
	CMPB	#$DA
	LBNE	FAILED
	LEAX	FILE,PCR	; a file in it
	LDA	#2
	OS9	$83
	LBCS	FAILED
	OS9	$8F
	LEAX	DNAME,PCR	; I$Open of a directory without DIR.: E$FNA
	LDA	#1
	OS9	$84
	LBCC	FAILED
	CMPB	#$D6
	LBNE	FAILED
	LEAX	DNAME,PCR	; I$ChgDir into it
	LDA	#3
	OS9	$86
	LBCS	FAILED
	LEAX	DOT,PCR		; ".", read as a directory
	LDA	#$81
	OS9	$84
	LBCS	FAILED
	STA	PATH,U
NEXTENT	LEAX	ENT,U		; each entry: its name, printed
	LDY	#32
	LDA	PATH,U
	OS9	$89
	BCS	EOF
	CMPY	#32
	LBNE	FAILED
	LEAX	ENT,U
NAMEC	LDA	,X
	ANDA	#$7F
	PSHS	X
	STA	ENT+31,U	; (its LSN is no longer needed)
	LEAX	ENT+31,U
	LDY	#1
	LDA	#1
	OS9	$8A
	PULS	X
	TST	,X+
	BPL	NAMEC
	LEAX	CRMSG,PCR
	LDY	#1
	LDA	#1
	OS9	$8A
	BRA	NEXTENT
EOF	CMPB	#$D3
	LBNE	FAILED
	LDA	PATH,U
	OS9	$8F
	LEAX	UP,PCR		; I$ChgDir back to where it started
	LDA	#3
	OS9	$86
	LBCS	FAILED
	LEAX	DOT,PCR		; the root: ".." and "." the same LSN
	LBSR	OPEN2
	LBSR	SAME
	LBNE	FAILED
	LDA	PATH,U		; and its device: H0
	LDB	#$0E
	LEAX	ENT,U
	OS9	$8D
	LBCS	FAILED
	LDD	ENT,U
	CMPD	#$48B0
	LBNE	FAILED
	LDA	PATH,U
	OS9	$8F
	LEAX	PARENT,PCR	; the directory's ".." is its parent's "."
	LBSR	OPEN2
	LDD	ENT2+29,U
	STD	SAVE3,U
	LDA	ENT2+31,U
	STA	SAVE3+2,U
	LDA	PATH,U
	OS9	$8F
	LEAX	DNAME,PCR
	LBSR	OPEN2
	LDD	ENT+29,U
	CMPD	SAVE3,U
	LBNE	FAILED
	LDA	ENT+31,U
	CMPA	SAVE3+2,U
	LBNE	FAILED
	LDA	PATH,U		; I$GetStt SS.FD: D is on
	LDB	#$0F
	LEAX	ENT,U
	LDY	#1
	OS9	$8D
	LBCS	FAILED
	TST	ENT,U
	LBPL	FAILED
	LDA	PATH,U
	OS9	$8F
	LEAX	FILE,PCR	; I$Delete the file
	OS9	$87
	LBCS	FAILED
	LEAX	DNAME,PCR	; and the directory: E$FNA, as a directory
	OS9	$87
	LBCC	FAILED
	CMPB	#$D6
	LBNE	FAILED
	LEAX	DNAME,PCR	; D off (I$SetStt SS.Attr, X)
	LDA	#$81
	OS9	$84
	LBCS	FAILED
	STA	PATH,U
	LDB	#$1C
	LDX	#$3F
	OS9	$8E
	LBCS	FAILED
	LDA	PATH,U
	OS9	$8F
	LEAX	DNAME,PCR	; not a directory now: E$FNA
	LDA	#$81
	OS9	$84
	LBCC	FAILED
	CMPB	#$D6
	LBNE	FAILED
	LEAX	DNAME,PCR	; and it can be deleted
	OS9	$87
	LBCS	FAILED
	LEAX	DNAME,PCR	; gone: I$ChgDir fails
	LDA	#3
	OS9	$86
	LBCC	FAILED
	LEAX	MSG,PCR
	LDY	#3
	LDA	#1
	OS9	$8C
	LDB	#42
	OS9	$06
FAILED	LDB	#99
	OS9	$06

; OPEN2: open the directory named at X (path in PATH), and read its
; first two entries ("..", ".") into ENT and ENT2
OPEN2	LDA	#$81
	OS9	$84
	BCS	O2FAIL
	STA	PATH,U
	LEAX	ENT,U
	LDY	#32
	OS9	$89
	BCS	O2FAIL
	LEAX	ENT2,U
	LDY	#32
	LDA	PATH,U
	OS9	$89
	BCS	O2FAIL
	RTS
O2FAIL	LEAS	2,S
	LBRA	FAILED

; SAME: Z set if ENT's and ENT2's LSNs are the same
SAME	LDD	ENT+29,U
	CMPD	ENT2+29,U
	BNE	SAMEX
	LDA	ENT+31,U
	CMPA	ENT2+31,U
SAMEX	RTS
DNAME	FCC	"build/tests/os9dirs.tmp"
	FCB	13
FILE	FCC	"build/tests/os9dirs.tmp/afile"
	FCB	13
DOT	FCC	"."
	FCB	13
PARENT	FCC	"build/tests"
	FCB	13
UP	FCC	"../../.."
	FCB	13
CRMSG	FCB	13
MSG	FCC	"OK"
	FCB	13
	END
