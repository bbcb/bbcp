MODULE @@sub@@Iconv ["@@lib iconv@@"];

	(*
		@@osname@@
		@@machine@@
	*)

	IMPORT Libc := @@sub@@Libc;
	@@setup siginc=iconv.h@@

	TYPE
		PtrVoid = Libc.PtrVoid;
		PtrSTR* = Libc.PtrSTR;
		PtrLSTR* = POINTER TO ARRAY [untagged] OF CHAR;
		size_t* = Libc.size_t;

		iconv_t* = PtrVoid;

@@if os=Obsd@@
	(* GNU libiconv (package libiconv) *)
	PROCEDURE [ccall] iconv_open* ["libiconv_open"] (tocode, fromcode: PtrSTR): iconv_t;
	PROCEDURE [ccall] iconv_close* ["libiconv_close"] (cd: iconv_t): INTEGER;

	PROCEDURE [ccall] iconv* ["libiconv"] (cd: iconv_t; VAR [nil] inbuf: PtrSTR; VAR inbytesleft: size_t; VAR [nil] outbuf: PtrSTR; VAR outbytesleft: size_t): size_t;

	PROCEDURE [ccall] iconv_encode* ["libiconv"] (cd: iconv_t; VAR [nil] inbuf: PtrLSTR; VAR inbytesleft: size_t; VAR [nil] outbuf: PtrSTR; VAR outbytesleft: size_t): size_t;

	PROCEDURE [ccall] iconv_decode* ["libiconv"] (cd: iconv_t; VAR [nil] inbuf: PtrSTR; VAR inbytesleft: size_t; VAR [nil] outbuf: PtrLSTR; VAR outbytesleft: size_t): size_t;
@@elif os=Fbsd@@
	(* FreeBSD libc: iconv_open, iconv_close and iconv are compatibility symbols
		that dlsym does not find; libc_nonshared.a calls the __bsd_ symbols *)
	@@setup sigalias=__bsd_iconv_open:iconv_open,__bsd_iconv_close:iconv_close,__bsd_iconv:iconv@@
	PROCEDURE [ccall] iconv_open* ["__bsd_iconv_open"] (tocode, fromcode: PtrSTR): iconv_t;
	PROCEDURE [ccall] iconv_close* ["__bsd_iconv_close"] (cd: iconv_t): INTEGER;

	PROCEDURE [ccall] iconv* ["__bsd_iconv"] (cd: iconv_t; VAR [nil] inbuf: PtrSTR; VAR inbytesleft: size_t; VAR [nil] outbuf: PtrSTR; VAR outbytesleft: size_t): size_t;

	PROCEDURE [ccall] iconv_encode* ["__bsd_iconv"] (cd: iconv_t; VAR [nil] inbuf: PtrLSTR; VAR inbytesleft: size_t; VAR [nil] outbuf: PtrSTR; VAR outbytesleft: size_t): size_t;

	PROCEDURE [ccall] iconv_decode* ["__bsd_iconv"] (cd: iconv_t; VAR [nil] inbuf: PtrSTR; VAR inbytesleft: size_t; VAR [nil] outbuf: PtrLSTR; VAR outbytesleft: size_t): size_t;
@@else@@
	PROCEDURE [ccall] iconv_open* (tocode, fromcode: PtrSTR): iconv_t;
	PROCEDURE [ccall] iconv_close* (cd: iconv_t): INTEGER;

	PROCEDURE [ccall] iconv* (cd: iconv_t; VAR [nil] inbuf: PtrSTR; VAR inbytesleft: size_t; VAR [nil] outbuf: PtrSTR; VAR outbytesleft: size_t): size_t;

	PROCEDURE [ccall] iconv_encode* ["iconv"] (cd: iconv_t; VAR [nil] inbuf: PtrLSTR; VAR inbytesleft: size_t; VAR [nil] outbuf: PtrSTR; VAR outbytesleft: size_t): size_t;

	PROCEDURE [ccall] iconv_decode* ["iconv"] (cd: iconv_t; VAR [nil] inbuf: PtrSTR; VAR inbytesleft: size_t; VAR [nil] outbuf: PtrLSTR; VAR outbytesleft: size_t): size_t;
@@endif@@

END @@sub@@Iconv.
