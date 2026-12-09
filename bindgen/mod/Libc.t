MODULE @@sub@@Libc ["@@lib c@@"];

	(*
		@@osname@@
		@@machine@@
	*)

	IMPORT SYSTEM;

	(* headers with the prototypes, for the signature check *)
	@@setup siginc=stdio.h,stdlib.h,string.h,unistd.h,dirent.h,sys/wait.h,sys/mman.h@@

	CONST
		NULL* = 0H;
		FALSE* = 0;
		TRUE* = 1;

		@@const inc=time.h: CLOCKS_PER_SEC*@@

		@@const inc=sys/mman.h: MAP_FAILED*@@

		(* MAP_PRIVATE, MAP_ANON (intFlags) *)
		@@const t=set inc=sys/mman.h: MAP_SHARED*, MAP_PRIVATE*, MAP_FIXED*, MAP_ANON*@@
@@if os=Lin|Fbsd@@
		@@const t=set inc=sys/mman.h: MAP_32BIT*@@
@@endif@@

		(* PROT_NONE, PROT_READ, PROT_WRITE, PROT_EXEC (intFlags) *)
		@@const t=set inc=sys/mman.h: PROT_NONE*, PROT_READ*, PROT_WRITE*, PROT_EXEC*@@

		(* SIG_UNBLOCK, SIG_SETMASK (int) *)
		@@const inc=signal.h: SIG_BLOCK*, SIG_UNBLOCK*, SIG_SETMASK*@@

		(* SIG_DFL, SIG_IGN, SIG_ERR *)
		@@const inc=signal.h: SIG_DFL*, SIG_IGN*, SIG_ERR*@@

		(* FPE_INTDIV, FPE_INTOVF, FPE_FLTDIV, FPE_FLTOVF, FPE_FLTUND, FPE_FLTRES, FPE_FLTINV, FPE_FLTSUB (int) *)
		@@const inc=signal.h: FPE_%*@@

		(* SA_SIGINFO (intFlags) *)
		@@const t=set inc=signal.h: SA_%*@@

		@@const inc=signal.h: SIGSTKSZ*@@

		(* SIGINT, SIGILL, SIGFPE, SIGSEGV, SIGKILL, SIGSTOP, SIGWINCH, SIGTHR (int) *)
		@@const inc=signal.h: SIG%*@@
@@if os=Fbsd@@
		(* the largest signal number + 1 *)
		@@const inc=signal.h: _NSIG*=_SIG_MAXSIG + 1@@
@@else@@
		@@const inc=signal.h: _NSIG*@@
@@endif@@

(*
		PAGE_SIZE* = 4096;
*)
		@@const inc=unistd.h: _SC_PAGESIZE*@@

		(* ENOENT, EEXIST, EACCES, ENOMEM, EDQUOT, EMFILE, ENOTDIR (int) *)
		@@const inc=errno.h: E%*@@
		@@errnocase inc=errno.h: E%, -ERESTART, -EJUSTRETURN@@

		@@const inc=sys/wait.h: WAIT_ANY*@@
		@@const t=set inc=sys/wait.h: WCONTINUED*, WNOHANG*, WUNTRACED*@@

		@@const inc=limits.h: NAME_MAX*@@

		@@const inc=unistd.h: SEEK_SET*, SEEK_CUR*, SEEK_END*@@

		@@const inc=unistd.h: STDIN_FILENO*, STDOUT_FILENO*, STDERR_FILENO*@@

		P_tmpdir* = "/tmp";

		(* O_RDWR, O_NONBLOCK (intFlags) *)
		@@const t=set inc=fcntl.h: O_%*@@

		@@const inc=time.h: CLOCK_%*@@

		@@const inc=sys/resource.h: RLIMIT_%*@@

		@@const inc=sys/stat.h: UTIME_NOW*, UTIME_OMIT*@@

	TYPE
		StrArray* = POINTER TO ARRAY [untagged] OF PtrSTR;
		PtrSTR* = POINTER TO ARRAY [untagged] OF SHORTCHAR;

		(* PtrVoid, int, long, size_t, ssize_t, off_t, time_t, clock_t, sigjmp_buf *)
		(* mode_t, rlim_t, intFlags, sigset_t (set) *)
		@@types inc=sys/types.h,sys/resource.h,setjmp.h,signal.h,stdint.h,stddef.h,time.h:
			PtrVoid* = void * as addr
			int* = int
			long* = long as addr
			ulong* = unsigned long as addr
			size_t* = size_t as addr
			ssize_t* = ssize_t as addr
			off_t* = off_t
			clock_t* = clock_t
			clockid_t* = clockid_t
			time_t* = time_t
			mode_t* = mode_t as set
			pid_t* = pid_t
			uid_t* = uid_t
			gid_t* = gid_t
			dev_t* = dev_t
			ino_t* = ino_t
			nlink_t* = nlink_t
			blkcnt_t* = blkcnt_t
			blksize_t* = blksize_t
			int8_t* = int8_t
			uint8_t* = uint8_t
			int16_t* = int16_t
			uint16_t* = uint16_t
			int32_t* = int32_t
			uint32_t* = uint32_t
			int64_t* = int64_t
			uint64_t* = uint64_t
			wchar_t* = wchar_t
			rlim_t* = rlim_t
			sigjmp_buf* = sigjmp_buf as words
			intFlags* = int as set
			sigset_t* = sigset_t as bytes
		@@
		PtrSigset_t* = POINTER [untagged] TO sigset_t;

		@@record timespec_t* c="struct timespec" inc=time.h@@
			tv_sec*: time_t;
			tv_nsec*: long;
		@@endrecord@@

		tm* = POINTER TO tmDesc;
		@@record tmDesc* c="struct tm" inc=time.h@@
			tm_sec*: int; (* seconds [0-60] *)
			tm_min*: int; (* minutes [0-59] *)
			tm_hour*: int; (* hours [0-23] *)
			tm_mday*: int; (* day of the month [1-31] *)
			tm_mon*: int; (* month [0-11] *)
			tm_year*: int; (* year - 1900 *)
			tm_wday*: int; (* day of the week [0-6] *)
			tm_yday*: int; (* day of the year [0-365] *)
			tm_isdst*: int; (* daylight saving time [-1/0/1] *)
			tm_gmtoff*: long; (* seconds east of UTC *)
			tm_zone*: PtrSTR; (* time zone abbreviation *)
		@@endrecord@@

		@@record rlimit* c="struct rlimit" inc=sys/resource.h@@
			rlim_cur*, rlim_max*: rlim_t;
		@@endrecord@@

		TVP* = RECORD [untagged] access*, modification*: timespec_t END;
		@@assert inc=sys/stat.h: sizeof(struct timespec[2]) == 2 * sizeof(struct timespec)@@

		PtrFILE* = PtrVoid;
		PtrDIR* = PtrVoid;

	@@include Libc.{sub}.t@@

	(* ANSI C 89 *)
		PROCEDURE [ccall] clock* (): clock_t;

	PROCEDURE [ccall] mmap* (adr: PtrVoid; len: size_t; prot: intFlags; flags: intFlags; fd: int; offset: off_t): PtrVoid;
	(* BSD *)
		PROCEDURE [ccall] munmap* (adr: PtrVoid; len: size_t): int;
		PROCEDURE [ccall] mprotect* (adr: PtrVoid; len: size_t; prot: intFlags): int;

	PROCEDURE [ccall] calloc* (nmemb: size_t; size: size_t): PtrVoid;
(*	(* ANSI C 89 *)
		PROCEDURE [ccall] malloc* (size: size_t): PtrVoid;
*)
		PROCEDURE [ccall] free* (ptr: PtrVoid);

	(* ANSI C 89 *)
		PROCEDURE [ccall] getenv* (s: PtrSTR): PtrSTR;

	(* ANSI C 89 *)
		PROCEDURE [ccall] fopen* (path, mode: PtrSTR): PtrFILE;
		PROCEDURE [ccall] fdopen* (fildes: int; mode: PtrSTR): PtrFILE;
		PROCEDURE [ccall] fclose* (stream: PtrFILE): int;
		PROCEDURE [ccall] fread* (ptr: PtrVoid; size: size_t; nmemb: size_t; stream: PtrFILE): size_t;
		PROCEDURE [ccall] fwrite* (ptr: PtrVoid; size: size_t; nmemb: size_t; stream: PtrFILE): size_t;
		PROCEDURE [ccall] fflush* (s: PtrFILE): int;
		PROCEDURE [ccall] printf0* ["printf"] (format: PtrSTR): int;
		PROCEDURE [ccall] printfs* ["printf"] (format, s: PtrSTR): int;
	(* ANSI C 89, XPG4 *)
		PROCEDURE [ccall] fseek* (stream: PtrFILE; offset: long; whence: int): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] fileno* (stream: PtrFILE): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] rename* (from, to: PtrSTR): int;
		PROCEDURE [ccall] mkdir* (path: PtrSTR; mode: mode_t): int;
		PROCEDURE [ccall] closedir* (dirp: PtrDIR): int;
	(* ANSI C 89, XPG4.2 *)
		PROCEDURE [ccall] remove* (path: PtrSTR): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] getcwd* (buf: PtrSTR; size: size_t): PtrSTR;

	(* ANSI C 99 *)
		PROCEDURE [ccall] exit* (status: int);

	(* POSIX.1: exit without the atexit procedures and the destructors (a child process after fork) *)
		PROCEDURE [ccall] _exit* (status: int);

	(* ANSI C 89 *)
		PROCEDURE [ccall] strftime* (buf: PtrSTR; maxsize: size_t; format: PtrSTR; timeptr: tm): size_t;

	(* XXX: use fread instead *)
		PROCEDURE [ccall] fgets* (str: PtrSTR; size: int; stream: PtrFILE): PtrSTR;

	(* POSIX.1 *)
		PROCEDURE [ccall] open* (path: PtrSTR; flags: intFlags; mode: mode_t): int;
		PROCEDURE [ccall] write* (d: int; buf: PtrVoid; nbytes: size_t): ssize_t;
		PROCEDURE [ccall] read* (d: int; buf: PtrVoid; nbytes: size_t): ssize_t;
		PROCEDURE [ccall] close* (d: int): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] chmod* (path: PtrSTR; mode: mode_t): int;
		PROCEDURE [ccall] fchmod* (fd: int; mode: mode_t): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] fork* (): pid_t;
		PROCEDURE [ccall] waitpid* (wpid: pid_t; VAR [nil] status: int; options: intFlags): pid_t;

	(* POSIX.1 *)
		PROCEDURE [ccall] execv* (path: PtrSTR; argv: POINTER [untagged] TO ARRAY [untagged] OF PtrSTR): int;
		PROCEDURE [ccall] execvp* (file: PtrSTR; argv: POINTER [untagged] TO ARRAY [untagged] OF PtrSTR): int;

	(* POSIX.2 *)
		PROCEDURE [ccall] system* (string: PtrSTR): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] sysconf* (name: int): long;

	(* POSIX.1 *)
		PROCEDURE [ccall] popen* (command, type: PtrSTR): PtrFILE;
		PROCEDURE [ccall] pclose* (stream: PtrFILE): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] getrlimit* (resource: int; VAR rlim: rlimit): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] utimensat* (fd: int; path: PtrSTR; VAR times: TVP; flag: intFlags): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] readlink* (path: PtrSTR; buf: PtrSTR; bufsiz: size_t): ssize_t;

END @@sub@@Libc.
