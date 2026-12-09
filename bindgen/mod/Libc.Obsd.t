	(* OpenBSD part of Libc *)

		Ptrsiginfo_t* = POINTER TO siginfo_t;
		@@record siginfo_t c="siginfo_t" inc=signal.h@@
			si_signo*, si_code*, si_errno*: int;
			si_addr*: PtrVoid;
		@@endrecord@@

		(* sys/signal.h: ucontext_t is struct sigcontext *)
		Ptrucontext_t* = POINTER TO ucontext_t;
		@@record ucontext_t c="ucontext_t" inc=signal.h@@
			sc_rdi, sc_rsi, sc_rdx, sc_rcx, sc_r8, sc_r9, sc_r10, sc_r11,
			sc_r12, sc_r13, sc_r14, sc_r15, sc_rbp*, sc_rbx, sc_rax,
			sc_gs, sc_fs, sc_es, sc_ds, sc_trapno, sc_err, sc_rip*,
			sc_cs, sc_rflags, sc_rsp*, sc_ss: LONGINT;
			sc_fpstate: PtrVoid;
			unused: INTEGER @ __sc_unused;
			sc_mask: INTEGER;
			sc_cookie: LONGINT;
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
			st_mode*: mode_t;
			st_dev*: dev_t;
			st_ino*: ino_t;
			st_nlink*: nlink_t;
			st_uid*: uid_t;
			st_gid*: gid_t;
			st_rdev*: dev_t;
			st_atim*: timespec_t;
			st_mtim*: timespec_t;
			st_ctim*: timespec_t;
			st_size*: off_t;
			st_blocks*: blkcnt_t;
			st_blksize*: blksize_t;
			st_flags*: uint32_t;
			st_gen*: uint32_t;
			__st_birthtim*: timespec_t;
		@@endrecord@@

		(* off_t has 64 bits: the *64 names (files with a 64-bit length) are the same as the names without 64 *)
		off64_t* = off_t;
		stat64_t* = stat_t;

		PtrDirent* = POINTER TO Dirent;
		@@record Dirent c="struct dirent" inc=dirent.h@@
			d_fileno*: ino_t; (* file number of entry *)
			d_off*: off_t; (* offset after this entry *)
			d_reclen*: uint16_t; (* length of this record *)
			d_type*: uint8_t; (* file type *)
			d_namlen*: uint8_t; (* length of string in d_name *)
			d_name*: ARRAY [untagged] 256 OF SHORTCHAR;
		@@endrecord@@

(*
	VAR
		(* OpenBSD: stdin, stdout, stderr *)
			__sF*: ARRAY [untagged] 3 OF FILE;
*)

	PROCEDURE [ccall] __errno_location* ["__errno"] (): PtrVoid;

	(* POSIX.1 *)
		PROCEDURE [ccall] stat* (path: PtrSTR; VAR sp: stat_t): int;

		PROCEDURE [ccall] lseek* (d: int; offset: off_t; whence: int): off_t;

	(* XPG4 *)
		PROCEDURE [ccall] fseeko* (stream: PtrFILE; offset: off_t; whence: int): int;

	(* the *64 names, as on GNU/Linux *)
		PROCEDURE [ccall] stat64* ["stat"] (path: PtrSTR; VAR sp: stat64_t): int;
		PROCEDURE [ccall] fopen64* ["fopen"] (path, mode: PtrSTR): PtrFILE;
		PROCEDURE [ccall] lseek64* ["lseek"] (d: int; offset: off64_t; whence: int): off64_t;
		PROCEDURE [ccall] fseeko64* ["fseeko"] (stream: PtrFILE; offset: off64_t; whence: int): int;

	@@include Libc.common-procs.t@@

