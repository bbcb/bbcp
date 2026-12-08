MODULE @@sub@@Dl ["@@lib dl@@"];

	(*
		@@osname@@
		@@machine@@
	*)

	IMPORT SYSTEM;

	CONST
		(* dlopen mode parameters *)
		@@const inc=dlfcn.h: RTLD_LAZY*, RTLD_NOW*, RTLD_GLOBAL*, RTLD_LOCAL*@@
@@if os=Lin@@
		@@const inc=dlfcn.h def=_GNU_SOURCE: RTLD_BINDING_MASK*, RTLD_NOLOAD*, RTLD_NODELETE*@@
@@elif os=Fbsd@@
		@@const inc=dlfcn.h: RTLD_BINDING_MASK*=RTLD_MODEMASK, RTLD_NOLOAD*, RTLD_NODELETE*@@
@@elif os=Obsd@@
		@@const inc=dlfcn.h: RTLD_TRACE*@@
@@endif@@

		NULL* = 0;

	TYPE
		PtrVoid* = SYSTEM.ADDRESS;
		HANDLE* = PtrVoid;
		PtrSTR* = POINTER TO ARRAY [untagged] OF SHORTCHAR;

@@if os=Nbsd@@
	PROCEDURE [ccall16] dlopen* (file: PtrSTR; mode: INTEGER): HANDLE;
	PROCEDURE [ccall16] dlsym* (handle: HANDLE; name: PtrSTR): HANDLE;
	PROCEDURE [ccall16] dlclose* (handle: HANDLE): INTEGER;
	PROCEDURE [ccall16] dlerror* (): PtrSTR;
@@else@@
	PROCEDURE [ccall] dlopen* (file: PtrSTR; mode: INTEGER): HANDLE;
	PROCEDURE [ccall] dlsym* (handle: HANDLE; name: PtrSTR): HANDLE;
	PROCEDURE [ccall] dlclose* (handle: HANDLE): INTEGER;
	PROCEDURE [ccall] dlerror* (): PtrSTR;
@@endif@@

END @@sub@@Dl.
