	(* GNU/Linux part of Libc *)
	@@setup siginc=sys/sendfile.h@@

	CONST
		@@const inc=signal.h: __SI_PAD_SIZE@@

		@@const inc=sys/ucontext.h def=_GNU_SOURCE: __NGREG@@

	TYPE
		@@record sigval_t* c="union sigval" inc=signal.h flag=union@@
			sival_int*: int;
			sival_ptr*: PtrVoid;
		@@endrecord@@

		Ptrsiginfo_t* = POINTER TO siginfo_t;
		@@record siginfo_t c="siginfo_t" inc=signal.h@@
			(* si_code, fault address *)
			si_signo*: int; (* signal number *)
			si_errno*: int; (* errno value *)
			si_code*: int; (* signal code *)
			_sifields*: RECORD [union]
				_pad: ARRAY [untagged] __SI_PAD_SIZE OF int;
				_kill*: RECORD [untagged]
					si_pid*: pid_t;
					si_uid*: uid_t;
				END;
				_timer*: RECORD [untagged]
					si_tid*: int;
					si_overrun*: int;
					si_sigval*: sigval_t;
				END;
				_rt*: RECORD [untagged]
					si_pid*: pid_t;
					si_uid*: uid_t;
					si_sigval*: sigval_t;
				END;
				_sigchild*: RECORD [untagged] @ _sigchld
					si_pid: pid_t;
					si_uid*: uid_t;
					si_status*: int;
					si_utime*: clock_t;
					si_stime*: clock_t;
				END;
				_sigfault*: RECORD [untagged]
					si_addr*: PtrVoid;
					si_addr_lsb*: SHORTINT;
					_bounds*: RECORD [union]
						_addr_bnd*: RECORD [untagged]
							_lower*: PtrVoid;
							_upper*: PtrVoid;
						END;
						_pkey: INTEGER;
					END;
				END;
				_sigpoll: RECORD [untagged]
					si_band*: long;
					si_fd*: int;
				END;
				_sigsys*: RECORD [untagged]
					_call_addr*: PtrVoid;
					_syscall*: int;
					_arch*: int; (* unsigned int *)
				END;
			END;
		@@endrecord@@

		@@record stack_t* c="stack_t" inc=signal.h@@
			ss_sp*: PtrVoid;
			ss_flags*: intFlags;
			ss_size*: size_t;
		@@endrecord@@

		(* sys/ucontext.h *)
		@@types inc=sys/ucontext.h def=_GNU_SOURCE: greg_t* = greg_t as addr@@
		gregset_t* = ARRAY [untagged] __NGREG OF greg_t;
		fpregset_t* = POINTER [untagged] TO _libc_fpstate;

		(* the layout of the floating-point state is not used *)
		@@record _libc_fpstate c="struct _libc_fpstate" inc=sys/ucontext.h def=_GNU_SOURCE@@
		@@endrecord@@

		@@record mcontext_t* c="mcontext_t" inc=sys/ucontext.h def=_GNU_SOURCE@@
			gregs-: gregset_t;
			fpregs: fpregset_t;
		@@endrecord@@

		Ptrucontext_t* = POINTER TO ucontext_t;
		@@record ucontext_t c="ucontext_t" inc=sys/ucontext.h def=_GNU_SOURCE@@
			(* IP, SP, FP *)
			uc_flags*: ulong; (* unsigned long int *)
			uc_link: Ptrucontext_t;
			uc_stack: stack_t;
			uc_mcontext-: mcontext_t;
			uc_sigmask: sigset_t;
		@@endrecord@@

		sa_sigaction_t* = PROCEDURE [ccall] (sig: int; siginfo: Ptrsiginfo_t; context: Ptrucontext_t);
		@@record sigaction_t* c="struct sigaction" inc=signal.h@@
			sa_sigaction*: sa_sigaction_t; (* union with sa_handler *)
			sa_mask*: sigset_t;
			sa_flags*: intFlags;
			sa_restorer*: PROCEDURE [ccall];
		@@endrecord@@

		@@record stat_t* c="struct stat" inc=sys/stat.h@@
			st_dev*: dev_t;
			st_ino*: ino_t;
			st_mode*: mode_t;
			st_nlink*: nlink_t;
			st_uid*: uid_t;
			st_gid*: gid_t;
			st_rdev*: dev_t;
			st_size*: off_t;
			st_blksize*: blksize_t;
			st_blocks*: blkcnt_t;
			st_atim*: timespec_t;
			st_mtim*: timespec_t;
			st_ctim*: timespec_t;
		@@endrecord@@

		PtrDirent* = POINTER TO Dirent;
		@@record Dirent c="struct dirent" inc=dirent.h@@
			d_ino*: ino_t; (* inode number *)
			d_off*: off_t; (* offset to this dirent *)
			d_reclen*: SHORTINT; (* length of this d_name *)
			d_type*: BYTE;
			d_name*: ARRAY [untagged] 256 OF SHORTCHAR;
		@@endrecord@@

	CONST
		(* not in new headers; for __xstat *)
		_STAT_VER_LINUX* = 3;

@@if bits=32@@
		@@const inc=sys/ucontext.h def=_GNU_SOURCE: REG_EBP*, REG_ESP*, REG_EIP*@@
@@else@@
		(* x86-64: REG_RBP, REG_RSP, REG_RIP with the i386 names (for HandleTrap) *)
		@@const inc=sys/ucontext.h def=_GNU_SOURCE: REG_EBP*=REG_RBP, REG_ESP*=REG_RSP, REG_EIP*=REG_RIP@@
@@endif@@

	TYPE
		@@types inc=sys/types.h def=_LARGEFILE64_SOURCE:
			off64_t* = off64_t
			blkcnt64_t* = blkcnt64_t
			ino64_t* = ino64_t
		@@

		@@record stat64_t* c="struct stat64" inc=sys/stat.h def=_LARGEFILE64_SOURCE@@
			st_dev*: dev_t;
			st_ino*: ino64_t;
			st_mode*: mode_t;
			st_nlink*: nlink_t;
			st_uid*: uid_t;
			st_gid*: gid_t;
			st_rdev*: dev_t;
			st_size*: off64_t;
			st_blksize*: blksize_t;
			st_blocks*: blkcnt64_t;
			st_atim*: timespec_t;
			st_mtim*: timespec_t;
			st_ctim*: timespec_t;
		@@endrecord@@

(*
	VAR
		timezone*: INTEGER; (* seconds from GMT *)
		stdin*, stdout*, stderr* : PtrFILE;
*)

	PROCEDURE [ccall] __errno_location* (): PtrVoid;

	PROCEDURE [ccall] stat* (filename: PtrSTR; VAR buf: stat_t): int;
	PROCEDURE [ccall] stat64* (filename: PtrSTR; VAR buf: stat64_t): int;
@@if bits=32@@
	(* glibc before 2.33 *)
	PROCEDURE [ccall] __xstat* (version: int; filename: PtrSTR; VAR buf: stat_t): int;
	PROCEDURE [ccall] __xstat64* (version: int; filename: PtrSTR; VAR buf: stat64_t): int;
@@endif@@
	PROCEDURE [ccall] fopen64* (path, mode: PtrSTR): PtrFILE;
	PROCEDURE [ccall] lseek64* (fd: int; offset: off64_t; whence: int): off64_t;
	PROCEDURE [ccall] fseeko64* (stream: PtrFILE; off: off64_t; whence: int): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] sigsetjmp* ["__sigsetjmp"] (VAR env: sigjmp_buf; savemask: int): int;
		PROCEDURE [ccall] siglongjmp* (VAR env: sigjmp_buf; val: int);

	(* POSIX.1 *)
		PROCEDURE [ccall] sigemptyset* (set: PtrSigset_t): int;
		PROCEDURE [ccall] sigfillset* (set: PtrSigset_t): int;
		PROCEDURE [ccall] sigaddset* (set: PtrSigset_t; signo: int): int;
		PROCEDURE [ccall] sigprocmask* (how: int; set: PtrSigset_t; oset: PtrSigset_t): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] sigaction* (sig: int; VAR [nil] act: sigaction_t; VAR [nil] oact: sigaction_t): int;

	(* BSD *)
		PROCEDURE [ccall] sigaltstack* (VAR [nil] ss: stack_t; VAR [nil] oss: stack_t): int;

	(* POSIX.1 *)
		PROCEDURE [ccall] clock_gettime* (clock_id: clockid_t; VAR tp: timespec_t): int;

	(* AT&T UNIX *)
		PROCEDURE [ccall] time* (VAR [nil] tloc: time_t): time_t;

	(* AT&T UNIX *)
		PROCEDURE [ccall] gmtime* (VAR [nil] clock: time_t): tm;
		PROCEDURE [ccall] localtime* (VAR [nil] clock: time_t): tm;
		PROCEDURE [ccall] mktime* (VAR tm: tmDesc): time_t;

	(* POSIX.1 *)
		PROCEDURE [ccall] opendir* (filename: PtrSTR): PtrDIR;
		PROCEDURE [ccall] readdir* (dirp: PtrDIR): PtrDirent;

	(* GNU *)
		PROCEDURE [ccall] canonicalize_file_name* (path: PtrSTR): PtrSTR;

	(* Linux only *)
		PROCEDURE [ccall] sendfile* (out_fd: int; in_fd: int; VAR [nil] offset: off_t; count: size_t): ssize_t;

