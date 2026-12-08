MODULE @@sub@@Fenv ["@@lib m@@"];

	TYPE
		(* Opaque storage, large enough for fenv_t (glibc: 28 bytes on i386, 32 bytes on amd64) *)
		Environment* = ARRAY [untagged] 128 OF BYTE;
		@@assert inc=fenv.h: sizeof(fenv_t) <= 128@@

	PROCEDURE [ccall16] feholdexcept* (VAR environment: Environment): INTEGER;
	PROCEDURE [ccall16] fesetenv* (VAR environment: Environment): INTEGER;

END @@sub@@Fenv.
