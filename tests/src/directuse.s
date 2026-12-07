; 1 
; 1 # 1 "directuse.c"
; 1  
; 2 extern __direct int dvar;
;BCC_EOS
; 3 
; 4 int main()
; 5 {
	EXPORT	_main
_main:
; 6 	return dvar;
	LDX	<_dvar
	RTS
;BCC_EOS
; 7 }
; 8 
	LOC	2
	IMPORT	_dvar

; 0 errors detected
