MODULE @@sub@@Ioctl ["@@lib c@@"];

	(*
		@@osname@@
		@@machine@@
	*)

	IMPORT SYSTEM;

	CONST
		@@const t=set inc=sys/ioctl.h: TIOCM_%*@@

		@@const t=ulong inc=sys/ioctl.h: FIONBIO*, FIONREAD*@@

		@@const t=ulong inc=sys/ioctl.h: TIOCMGET*, TIOCMSET*, TIOCEXCL*, TIOCNXCL*, TIOCOUTQ*, TIOCSBRK*, TIOCCBRK*, TIOCMBIS*, TIOCMBIC*@@

	TYPE
		int* = INTEGER;
		(* request: unsigned long *)
		@@types inc=sys/ioctl.h: ulong* = unsigned long as addr@@

	PROCEDURE [ccall] ioctl0* ["ioctl"] (d: int; request: ulong): int;
	PROCEDURE [ccall] ioctl1* ["ioctl"] (d: int; request: ulong; VAR arg: INTEGER): int;

END @@sub@@Ioctl.
