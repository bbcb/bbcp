MODULE @@sub@@Net ["@@lib c@@"];

	(*
		@@osname@@
		@@machine@@
	*)

	IMPORT SYSTEM;

	@@setup siginc=arpa/inet.h,sys/select.h@@

	CONST
		NULL* = 0H;

		SOCKET_ERROR* = -1;
		INVALID_SOCKET* = -1;

		INADDR_NONE* = -1;
		INADDR_ANY* = 0;

		(* address families *)
		@@const inc=sys/socket.h: AF_%*@@

		(* socket domains *)
		@@const inc=sys/socket.h: PF_%*@@

		(* socket types *)
		@@const inc=sys/socket.h: SOCK_%*@@

		(* socket protocols *)
		@@const inc=netinet/in.h: IPPROTO_%*@@

		(* socket options *)
		(* alias=no: the same text for 32-bit and 64-bit targets *)
		@@const t=set alias=no inc=sys/socket.h: SO_%*@@

		@@const inc=sys/socket.h: SHUT_%*@@

		@@const inc=sys/socket.h: SOL_%*@@

		@@const t=set inc=sys/socket.h: MSG_%*@@

		@@const inc=sys/socket.h: SOMAXCONN*@@

		(* addrinfo.ai_flags *)
		@@const t=set inc=netdb.h: AI_%*@@

		(* getaddrinfo/getnameinfo/gai_strerror error codes *)
		@@const inc=netdb.h: EAI_%*@@

	TYPE
		uint8_t = SHORTCHAR;
		int8_t = SHORTCHAR;
		uint16_t = SHORTINT;
		(* PtrVoid, int, intFlags, short, socklen_t, size_t, ssize_t, in_addr_t, in_port_t, time_t, suseconds_t, nfds_t, sa_family_t *)
		@@types inc=sys/types.h,sys/socket.h,netinet/in.h,poll.h,sys/time.h:
			PtrVoid* = void * as addr
			short* = short
			int* = int
			intFlags* = int as set
			size_t* = size_t as addr
			ssize_t* = ssize_t as addr
			time_t* = time_t as word
			suseconds_t* = suseconds_t as word
			socklen_t* = socklen_t
			in_addr_t* = in_addr_t
			in_port_t* = in_port_t
			nfds_t* = nfds_t as word
			sa_family_t* = sa_family_t
		@@

		PtrSTR* = POINTER [untagged] TO ARRAY [untagged] OF SHORTCHAR;

		SOCKET* = int;

(*
		in_addr* = RECORD [untagged]
			s_addr*: in_addr_t;
		END;
*)
		in_addr* = RECORD [untagged]
			S_un*: RECORD [union]
				S_un_b*: RECORD [untagged]
					s_b1*: SHORTCHAR;
					s_b2*: SHORTCHAR;
					s_b3*: SHORTCHAR;
					s_b4*: SHORTCHAR;
				END;
				S_un_w*: RECORD [untagged]
					s_w1*: SHORTINT;
					s_w2*: SHORTINT;
				END;
				S_addr*: in_addr_t;
			END;
		END;
		@@assert inc=netinet/in.h: sizeof(struct in_addr) == 4@@

		Ptrsockaddr* = POINTER [untagged] TO sockaddr;
		@@record sockaddr* c="struct sockaddr" inc=sys/socket.h@@
@@if os!=Lin@@
			sa_len*: SHORTCHAR; (* total length *)
@@endif@@
			sa_family*: sa_family_t; (* address family *)
			sa_data*: ARRAY [untagged] 14 OF SHORTCHAR; (* actually longer; address value *)
		@@endrecord@@

		Ptrsockaddr_storage = POINTER [untagged] TO sockaddr_storage;
		@@record sockaddr_storage* c="struct sockaddr_storage" inc=sys/socket.h@@
@@if os!=Lin@@
			ss_len*: SHORTCHAR; (* address length *)
@@endif@@
			ss_family*: sa_family_t; (* address family *)
		@@endrecord@@

		Ptrsockaddr_in* = POINTER [untagged] TO sockaddr_in;
		@@record sockaddr_in* c="struct sockaddr_in" inc=netinet/in.h@@
@@if os!=Lin@@
			sin_len*: uint8_t;
@@endif@@
			sin_family*: sa_family_t; (* address family *)
			sin_port*: in_port_t; (* port number *)
			sin_addr*: in_addr; (* internet address *)
			sin_zero*: ARRAY [untagged] 8 OF SHORTCHAR;
		@@endrecord@@

		Ptraddrinfo* = POINTER [untagged] TO addrinfo;
		(* [align8]: the same text for 32-bit and 64-bit targets *)
		@@record addrinfo* c="struct addrinfo" inc=netdb.h flag=align8@@
			ai_flags*: intFlags; (* input flags *)
			ai_family*: int; (* protocol family for socket *)
			ai_socktype*: int; (* socket type *)
			ai_protocol*: int; (* protocol for socket *)
			ai_addrlen*: socklen_t; (* length of socket-address *)
			ai_addr*: Ptrsockaddr; (* socket-address for socket *)
			ai_canonname*: PtrSTR; (* canonical name for service location *)
			ai_next*: Ptraddrinfo; (* pointer to next in list *)
		@@endrecord@@

		@@record timeval* c="struct timeval" inc=sys/time.h@@
			tv_sec*: time_t; (* seconds *)
			tv_usec*: suseconds_t; (* and microseconds *)
		@@endrecord@@

		@@record pollfd* c="struct pollfd" inc=poll.h@@
			fd*: int;
			events*: short;
			revents*: short;
		@@endrecord@@

		@@types inc=sys/select.h: fd_set* = fd_set as set@@

@@if os=Nbsd@@
		PROCEDURE [ccall] socket* ["__socket30"] (domain: int; type: int; protocol: int): SOCKET;
		PROCEDURE [ccall] select* ["__select50"] (nfds: INTEGER; VAR [nil] readfds: fd_set; VAR [nil] writefds: fd_set; VAR [nil] exceptfds: fd_set; VAR timeout: timeval): int;
@@else@@
		PROCEDURE [ccall] socket* (domain: int; type: int; protocol: int): SOCKET;
		PROCEDURE [ccall] select* (nfds: INTEGER; VAR [nil] readfds: fd_set; VAR [nil] writefds: fd_set; VAR [nil] exceptfds: fd_set; VAR timeout: timeval): int;
@@endif@@

	(* POSIX.1 *)
		PROCEDURE [ccall] accept* (s: SOCKET; VAR addr: sockaddr; VAR addrlen: socklen_t): SOCKET;
		PROCEDURE [ccall] bind* (s: SOCKET; VAR name: sockaddr; namelen: socklen_t): int;
		PROCEDURE [ccall] connect* (s: SOCKET; VAR name: sockaddr; namelen: socklen_t): int;
		PROCEDURE [ccall] getsockname* (s: SOCKET; VAR name: sockaddr; VAR namelen: socklen_t): int;
		PROCEDURE [ccall] listen* (s: SOCKET; backlog: int): int;
		PROCEDURE [ccall] recv* (s: SOCKET; buf: PtrVoid; len: size_t; flags: intFlags): ssize_t;
		PROCEDURE [ccall] recvfrom* (s: SOCKET; buf: PtrVoid; len: size_t; flags: intFlags; VAR from: sockaddr; VAR fromlen: socklen_t): ssize_t;
		PROCEDURE [ccall] send* (s: SOCKET; msg: PtrVoid; len: size_t; flags: intFlags): ssize_t;
		PROCEDURE [ccall] sendto* (s: SOCKET; msg: PtrVoid; len: size_t; flags: intFlags; VAR to: sockaddr; tolen: socklen_t): ssize_t;
		PROCEDURE [ccall] shutdown* (s: SOCKET; how: int): int;
		PROCEDURE [ccall] getsockopt* (s: SOCKET; level: int; optname: intFlags; optval: PtrVoid; VAR [nil] optlen: socklen_t): int;
		PROCEDURE [ccall] setsockopt* (s: SOCKET; level: int; optname: intFlags; optval: PtrVoid; optlen: socklen_t): int;

		PROCEDURE [ccall] inet_addr* (cp: PtrSTR): in_addr_t;
		PROCEDURE [ccall] htons* (host16: uint16_t): uint16_t;

		PROCEDURE [ccall] poll* (VAR fds: ARRAY [untagged] OF pollfd; nfds: nfds_t; timeout: int): int;

(*
	PROCEDURE FD_ZERO (VAR set: Net.fd_set);
		VAR i: INTEGER;
	BEGIN
		i := LEN(set); REPEAT DEC(i); set[i] := {} UNTIL i = 0
	END FD_ZERO;

	PROCEDURE FD_SET (fd: Net.SOCKET; VAR set: Net.fd_set);
	BEGIN
		INCL(set[fd DIV 32], fd MOD 32)
	END FD_SET;
*)

	(* POSIX.1g *)
		PROCEDURE [ccall] getaddrinfo* (hostname: PtrSTR; servname: PtrSTR; VAR [nil] hints: addrinfo; VAR res: Ptraddrinfo): int;
		PROCEDURE [ccall] freeaddrinfo* (ai: Ptraddrinfo);

		PROCEDURE [ccall] gai_strerror* (ecode: int): PtrSTR;

END @@sub@@Net.
