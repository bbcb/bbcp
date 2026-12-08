	(* FreeBSD part of Libc *)
	@@setup siginc=sys/sysctl.h@@

		off64_t* = off_t;
		ino64_t* = ino_t;
		blkcnt64_t* = blkcnt_t;

		Ptrsiginfo_t* = POINTER TO siginfo_t;
		@@record siginfo_t* c="siginfo_t" inc=signal.h@@
			si_signo*, si_errno*, si_code*, si_pid*, si_uid*, si_status*: INTEGER;
			si_addr*: PtrVoid;
		@@endrecord@@

		@@record mcontext_t* c="mcontext_t" inc=ucontext.h@@
@@if machine=amd64@@
			mc_rbp*: PtrVoid;
			mc_rip*: PtrVoid;
			mc_cs, mc_rflags: LONGINT;
			mc_rsp*: PtrVoid;
@@else@@
			mc_ebp*: PtrVoid;
			mc_eip*: PtrVoid;
			mc_esp*: PtrVoid;
@@endif@@
		@@endrecord@@

		Ptrucontext_t* = POINTER TO ucontext_t;
		@@record ucontext_t* c="ucontext_t" inc=ucontext.h@@
			uc_sigmask: sigset_t;
			uc_mcontext*: mcontext_t;
		@@endrecord@@

		sa_sigaction_t* = PROCEDURE [ccall] (sig: int; siginfo: Ptrsiginfo_t; context: Ptrucontext_t);
		@@record sigaction_t* c="struct sigaction" inc=signal.h@@
			sa_sigaction*: sa_sigaction_t;
			sa_flags*: intFlags;
			sa_mask*: sigset_t;
		@@endrecord@@

		@@record stack_t* c="stack_t" inc=signal.h@@
			ss_sp*: PtrVoid;
			ss_size*: size_t;
			ss_flags*: intFlags;
		@@endrecord@@

		@@record stat_t* c="struct stat" inc=sys/stat.h@@
			st_dev*, st_ino*, st_nlink*: LONGINT;
			st_mode*: SHORTINT; (* mode_t is 16 bits *)
			st_uid*, st_gid*: INTEGER;
			st_rdev*: LONGINT;
			st_atim*, st_mtim*, st_ctim*, st_birthtim*: timespec_t;
			st_size*, st_blocks*: LONGINT;
			st_blksize*: INTEGER;
			st_flags: SET;
		@@endrecord@@
		stat64_t* = stat_t;

		PtrDirent* = POINTER TO Dirent;
		@@record Dirent* c="struct dirent" inc=dirent.h@@
			d_ino*: ino_t; (* d_fileno *)
			d_off*: off_t;
			d_reclen*: SHORTINT;
			d_type*: BYTE;
			d_namlen: SHORTINT;
			d_name*: ARRAY [untagged] 256 OF SHORTCHAR;
		@@endrecord@@

	CONST
		@@const inc=unistd.h: _SC_PHYS_PAGES*@@

	PROCEDURE [ccall] __errno_location* ["__error"] (): PtrVoid;

	PROCEDURE [ccall] stat* (filename: PtrSTR; VAR buf: stat_t): int;
	PROCEDURE [ccall] stat64* ["stat"] (filename: PtrSTR; VAR buf: stat64_t): int;
	PROCEDURE [ccall] fopen64* ["fopen"] (path, mode: PtrSTR): PtrFILE;
	PROCEDURE [ccall] lseek64* ["lseek"] (fd: int; offset: off64_t; whence: int): off64_t;
	PROCEDURE [ccall] fseeko64* ["fseeko"] (stream: PtrFILE; off: off64_t; whence: int): int;

	@@include Libc.common-procs.t@@

	PROCEDURE [ccall] sysctl* (VAR name: ARRAY [untagged] OF INTEGER; namelen: INTEGER; oldp: PtrVoid; VAR oldlen: size_t; newp: PtrVoid; newlen: size_t): INTEGER;

