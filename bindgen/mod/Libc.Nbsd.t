	@@setup siginc=sys/sysctl.h@@
	(* NetBSD part of Libc *)

		@@types inc=signal.h,sys/types.h:
			sigval_t* = union sigval
			lwpid_t* = lwpid_t
		@@

		(* sys/siginfo.h: siginfo_t is a union of si_pad[128] and _info *)
		Ptrsiginfo_t* = POINTER TO siginfo_t;
		@@record siginfo_t c="siginfo_t" inc=signal.h@@
			si_signo*: int;
			si_code*: int;
			si_errno*: int;
			_reason*: RECORD [union] @ _info._reason
				_fault*: RECORD [untagged]
					_addr*: PtrVoid; (* si_addr *)
					_trap*: int; (* si_trap *)
					_trap2*: int; (* si_trap2 *)
					_trap3*: int; (* si_trap3 *)
				END;
			END;
		@@endrecord@@

	CONST
		(* machine/mcontext.h *)
		@@const inc=ucontext.h: _NGREG*@@
@@if machine=i386@@
		@@const inc=ucontext.h: _REG_EBP*, _REG_ESP*, _REG_EIP*@@
@@else@@
		@@const inc=ucontext.h: _REG_EBP*=_REG_RBP, _REG_ESP*=_REG_RSP, _REG_EIP*=_REG_RIP@@
@@endif@@

	TYPE
		@@types inc=ucontext.h: __greg_t = __greg_t as word@@
		__gregset_t = ARRAY [untagged] _NGREG OF __greg_t;

		@@record mcontext_t* c="mcontext_t" inc=ucontext.h@@
			__gregs-: __gregset_t;
		@@endrecord@@

		Ptrucontext_t* = POINTER TO ucontext_t;
		@@record ucontext_t c="ucontext_t" inc=ucontext.h@@
			(* IP, SP, FP *)
			uc_flags: int; (* unsigned int *)
			uc_link: Ptrucontext_t;
			uc_sigmask: sigset_t;
			uc_stack: stack_t;
			uc_mcontext-: mcontext_t;
		@@endrecord@@

		sa_sigaction_t* = PROCEDURE [ccall] (sig: int; siginfo: Ptrsiginfo_t; context: Ptrucontext_t);
		@@record sigaction_t* c="struct sigaction" inc=signal.h@@
			sa_sigaction*: sa_sigaction_t;
			sa_mask*: sigset_t;
			sa_flags*: intFlags;
		@@endrecord@@

		@@record stack_t* c="stack_t" inc=signal.h@@
			ss_sp*: PtrVoid; (* signal stack base *)
			ss_size*: size_t; (* signal stack length *)
			ss_flags*: intFlags; (* SS_DISABLE and/or SS_ONSTACK *)
		@@endrecord@@

		@@record stat_t* c="struct stat" inc=sys/stat.h@@
			st_dev: dev_t; (* inode's device *)
			st_mode*: mode_t; (* inode protection mode *)
			st_ino: ino_t; (* inode's number *)
			st_nlink: nlink_t; (* number of hard links *)
			st_uid: uid_t; (* user ID of the file's owner *)
			st_gid: gid_t; (* group ID of the file's group *)
			st_rdev: dev_t; (* device type *)
			st_atim: timespec_t; (* time of last access *)
			st_mtim*: timespec_t; (* time of last data modification *)
			st_ctim: timespec_t; (* time of last file status change *)
			st_birthtim: timespec_t; (* time of creation *)
			st_size*: off_t; (* file size, in bytes *)
			st_blocks: blkcnt_t; (* blocks allocated for file *)
			st_blksize: blksize_t; (* optimal blocksize for I/O *)
			st_flags: uint32_t; (* user defined flags for file *)
			st_gen: uint32_t; (* file generation number *)
		@@endrecord@@

		(* off_t has 64 bits: the *64 names are the same as the names without 64 *)
		off64_t* = off_t;
		stat64_t* = stat_t;

		PtrDirent* = POINTER TO Dirent;
		@@record Dirent c="struct dirent" inc=dirent.h@@
			d_fileno*: ino_t; (* file number of entry *)
			d_reclen*: uint16_t; (* length of this record *)
			d_namlen*: uint16_t; (* length of string in d_name *)
			d_type*: uint8_t; (* file type *)
			d_name*: ARRAY [untagged] 512 OF SHORTCHAR;
		@@endrecord@@

	PROCEDURE [ccall] __errno_location* ["__errno"] (): PtrVoid;

	(* POSIX.1 *)
		PROCEDURE [ccall] stat* ["__stat50"] (path: PtrSTR; VAR sb: stat_t): int;
		PROCEDURE [ccall] lseek* (fildes: int; offset: off_t; whence: int): off_t;

	(* XSH5 *)
		PROCEDURE [ccall] fseeko* (stream: PtrFILE; offset: off_t; whence: int): int;

	(* the *64 names, as on GNU/Linux *)
		PROCEDURE [ccall] stat64* ["__stat50"] (path: PtrSTR; VAR sb: stat64_t): int;
		PROCEDURE [ccall] fopen64* ["fopen"] (path, mode: PtrSTR): PtrFILE;
		PROCEDURE [ccall] lseek64* ["lseek"] (fildes: int; offset: off64_t; whence: int): off64_t;
		PROCEDURE [ccall] fseeko64* ["fseeko"] (stream: PtrFILE; offset: off64_t; whence: int): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] sigsetjmp* ["__sigsetjmp14"] (VAR env: sigjmp_buf; savemask: int): int;
		PROCEDURE [ccall] siglongjmp* ["__siglongjmp14"] (VAR env: sigjmp_buf; val: int);

	(* POSIX.1 *)
		PROCEDURE [ccall] sigemptyset* ["__sigemptyset14"] (set: PtrSigset_t): int;
		PROCEDURE [ccall] sigfillset* ["__sigfillset14"] (set: PtrSigset_t): int;
		PROCEDURE [ccall] sigaddset* ["__sigaddset14"] (set: PtrSigset_t; signo: int): int;
		PROCEDURE [ccall] sigprocmask* ["__sigprocmask14"] (how: int; set: PtrSigset_t; oset: PtrSigset_t): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] sigaction* ["__sigaction_siginfo"] (sig: int; VAR [nil] act: sigaction_t; VAR [nil] oact: sigaction_t): int;

	(* BSD *)
		PROCEDURE [ccall] sigaltstack* ["__sigaltstack14"] (VAR [nil] ss: stack_t; VAR [nil] oss: stack_t): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] clock_gettime* ["__clock_gettime50"] (clock_id: clockid_t; VAR tp: timespec_t): int;

	(* AT&T UNIX *)
		PROCEDURE [ccall] time* ["__time50"] (VAR [nil] tloc: time_t): time_t;

	(* AT&T UNIX *)
		PROCEDURE [ccall] gmtime* ["__gmtime50"] (VAR [nil] clock: time_t): tm;
		(* "__locatime50" is the name in libc and in <time.h> of NetBSD *)
		@@setup sigalias=__locatime50:localtime@@
		PROCEDURE [ccall] localtime* ["__locatime50"] (VAR [nil] clock: time_t): tm;
		PROCEDURE [ccall] mktime* ["__mktime50"] (VAR tm: tmDesc): time_t;

	(* POSIX.1 *)
		PROCEDURE [ccall] opendir* ["__opendir30"] (filename: PtrSTR): PtrDIR;
		PROCEDURE [ccall] readdir* ["__readdir30"] (dirp: PtrDIR): PtrDirent;

	(* POSIX.1 *)
		PROCEDURE [ccall] realpath* (path, resolved: PtrSTR): PtrSTR;

	(* BSD *)
		PROCEDURE [ccall] sysctl* (VAR name: ARRAY [untagged] OF INTEGER; namelen: INTEGER; oldp: PtrVoid; VAR oldlen: size_t; newp: PtrVoid; newlen: size_t): INTEGER;
