MODULE @@sub@@LibW ["@@lib c@@"];

	(*
		@@osname@@
		@@machine@@
	*)

	IMPORT SYSTEM, Libc := @@sub@@Libc;

	@@setup siginc=stdlib.h,stdio.h,locale.h@@

	CONST
		@@const inc=locale.h: LC_CTYPE*, LC_NUMERIC*, LC_TIME*, LC_COLLATE*, LC_MONETARY*, LC_MESSAGES*, LC_ALL*@@

	TYPE
		(* int, wchar_t, wint_t, size_t, mbstate_t *)
		@@types inc=stddef.h,wchar.h,wctype.h:
			int* = int
			wchar_t* = wchar_t
			wint_t* = wint_t
			size_t* = size_t as addr
			mbstate_t* = mbstate_t
		@@

		PtrWSTR* = POINTER [untagged] TO ARRAY [untagged] OF wchar_t;

@@if os=Nbsd@@
	PROCEDURE [ccall] setlocale* ["__setlocale50"] (category: int; locale: Libc.PtrSTR): Libc.PtrSTR;
@@else@@
	PROCEDURE [ccall] setlocale* (category: int; locale: Libc.PtrSTR): Libc.PtrSTR;
@@endif@@

	PROCEDURE [ccall] mbsinit* (VAR [nil] ps: mbstate_t): int;

	PROCEDURE [ccall] wctomb* (s: Libc.PtrSTR; wchar: wchar_t): int;
	PROCEDURE [ccall] wcstombs* (s: Libc.PtrSTR; pwcs: PtrWSTR; n: size_t): size_t;

	PROCEDURE [ccall] wcrtomb* (s: Libc.PtrSTR; wc: wchar_t; VAR [nil] ps: mbstate_t): size_t;
	PROCEDURE [ccall] wcsrtombs* (dst: Libc.PtrSTR; VAR src: PtrWSTR; len: size_t; VAR [nil] ps: mbstate_t): size_t;
	PROCEDURE [ccall] wcsnrtombs* (dst: Libc.PtrSTR; VAR src: PtrWSTR; nwc: size_t; len: size_t; VAR [nil] ps: mbstate_t): size_t;

	PROCEDURE [ccall] mbtowc* (pwc: PtrWSTR; s: Libc.PtrSTR; n: size_t): int;
	PROCEDURE [ccall] mbstowcs* (pwcs: PtrWSTR; s: Libc.PtrSTR; n: size_t): size_t;
	PROCEDURE [ccall] mblen* (s: Libc.PtrSTR; n: size_t): int;

	PROCEDURE [ccall] mbrtowc* (wc: PtrWSTR; s: Libc.PtrSTR; n: size_t; VAR [nil] mbs: mbstate_t): size_t;
	PROCEDURE [ccall] mbsrtowcs* (dst: PtrWSTR; VAR src: Libc.PtrSTR; len: size_t; VAR [nil] ps:  mbstate_t): size_t;
	PROCEDURE [ccall] mbsnrtowcs* (dst: PtrWSTR; VAR src: Libc.PtrSTR; nmc: size_t; len: size_t; VAR [nil] ps: mbstate_t): size_t;
	PROCEDURE [ccall] mbrlen* (s: Libc.PtrSTR; n: size_t; VAR [nil] ps: mbstate_t): size_t;

	PROCEDURE [ccall] iswalpha* (wc: wint_t): int;
	PROCEDURE [ccall] iswlower* (wc: wint_t): int;
	PROCEDURE [ccall] iswupper* (wc: wint_t): int;
	PROCEDURE [ccall] towlower* (wc: wint_t): wint_t;
	PROCEDURE [ccall] towupper* (wc: wint_t): wint_t;

	PROCEDURE [ccall] wprintf* (fmt: PtrWSTR): int;
	PROCEDURE [ccall] fputws* (ws: PtrWSTR; fp: Libc.PtrFILE): int;
	PROCEDURE [ccall] fgetws* (ws: PtrWSTR; n: int; fp: Libc.PtrFILE): PtrWSTR;

END @@sub@@LibW.
