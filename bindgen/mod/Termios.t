MODULE @@sub@@Termios ["@@lib c@@"];

	(*
		@@osname@@
		@@machine@@
	*)

	CONST
@@if os=Lin@@
		(* The B* values come from the kernel header asm/termbits.h (the old
			encoding, B9600 = 13). In glibc 2.42 and later, termios.h has new
			values (B9600 = 9600); the new values do not work with an older glibc. *)
		@@const inc=asm/termbits.h: B0*, B1%*, B2%*, B3%*, B4%*, B5%*, B6%*, B7%*, B8%*, B9%*@@
@@else@@
		@@const inc=termios.h: B0*, B1%*, B2%*, B3%*, B4%*, B5%*, B6%*, B7%*, B8%*, B9%*@@
@@endif@@

		@@const inc=termios.h: TCSANOW*, TCSADRAIN*, TCSAFLUSH*, TCSA%*@@

		@@const inc=termios.h: TCOOFF*, TCOON*, TCIOFF*, TCION*, TCIFLUSH*, TCOFLUSH*, TCIOFLUSH*, TC%*@@

		@@const inc=termios.h: VEOF*, VEOL*, VEOL2*, VERASE*, VWERASE*, VKILL*, VREPRINT*, VINTR*, VQUIT*, VSUSP*, VSTART*, VSTOP*, VLNEXT*, VDISCARD*, VMIN*, VTIME*@@

		(* NOTE: there is no IUCLC in NetBSD *)
		@@const inc=termios.h: IGNBRK*, BRKINT*, IGNPAR*, PARMRK*, INPCK*, ISTRIP*, INLCR*, IGNCR*, ICRNL*, IXON*, IXOFF*, IXANY*, IMAXBEL*@@
@@if os=Lin|Obsd@@
		@@const inc=termios.h: IUCLC*@@
@@endif@@

		@@const inc=termios.h: CSIZE*, CS5*, CS6*, CS7*, CS8*, CSTOPB*, CREAD*, PARENB*, PARODD*, HUPCL*, CLOCAL*, CRTSCTS*@@

		(* NOTE: there is no XCASE in NetBSD *)
		@@const inc=termios.h: ECHOKE*, ECHOE*, ECHOK*, ECHO*, ECHONL*, ECHOPRT*, ECHOCTL*, ISIG*, ICANON*, IEXTEN*, EXTPROC*, TOSTOP*, FLUSHO*, PENDIN*, NOFLSH*@@
@@if os=Lin|Obsd@@
		@@const inc=termios.h: XCASE*@@
@@endif@@

		@@const inc=termios.h: NCCS*@@

	TYPE
		@@types inc=termios.h:
			int* = int
			tcflag_t* = tcflag_t
			cc_t* = cc_t
			speed_t* = speed_t
		@@

		@@record termios* c="struct termios" inc=termios.h@@
			c_iflag*: tcflag_t; (* input mode flags *)
			c_oflag*: tcflag_t; (* output mode flags *)
			c_cflag*: tcflag_t; (* control mode flags *)
			c_lflag*: tcflag_t; (* local mode flags *)
@@if os=Lin@@
			c_line*: cc_t; (* line discipline *)
			c_cc*: ARRAY [untagged] NCCS OF cc_t; (* control chars *)
			c_ispeed*: speed_t; (* input speed *)
			c_ospeed*: speed_t; (* output speed *)
@@elif os=Fbsd@@
			c_cc*: ARRAY [untagged] NCCS OF cc_t; (* control chars *)
			c_ispeed*: speed_t; (* input speed *)
			c_ospeed*: speed_t; (* output speed *)
@@else@@
			c_cc*: ARRAY [untagged] NCCS OF cc_t; (* control chars *)
			c_ispeed*: int; (* input speed *)
			c_ospeed*: int; (* output speed *)
@@endif@@
		@@endrecord@@

	(* POSIX.1 *)
		PROCEDURE [ccall] cfgetispeed* (VAR tp: termios): speed_t;
		PROCEDURE [ccall] cfsetispeed* (VAR tp: termios; ispeed: speed_t): int;
		PROCEDURE [ccall] cfgetospeed* (VAR tp: termios): speed_t;
		PROCEDURE [ccall] cfsetospeed* (VAR tp: termios; ospeed: speed_t): int;
		PROCEDURE [ccall] tcgetattr* (fd: int; VAR tp: termios): int;
		PROCEDURE [ccall] tcsetattr* (fd: int; action: int; VAR tp: termios): int;

		PROCEDURE [ccall] tcdrain* (fd: int): int;
		PROCEDURE [ccall] tcflow* (fd: int; action: int): int;
		PROCEDURE [ccall] tcflush* (fd: int; action: int): int;
		PROCEDURE [ccall] tcsendbreak* (fd: int; len: int): int;

	(* extensions *)
(*
		PROCEDURE [ccall] cfsetspeed* (VAR tp: termios; speed: speed_t): int;
		PROCEDURE [ccall] cfmakeraw* (VAR tp: termios);
*)

END @@sub@@Termios.
