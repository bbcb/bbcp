MODULE @@sub@@Rt ["@@lib rt@@"];

	(*
		A. V. Shiryaev, 2013.12

		@@osname@@
		@@machine@@
	*)

	IMPORT SYSTEM;

	CONST
		@@const inc=time.h: CLOCK_REALTIME*, CLOCK_MONOTONIC*@@

	TYPE
		@@types inc=time.h: time_t* = time_t as word@@

		@@record timespec_t* c="struct timespec" inc=time.h@@
			tv_sec*: time_t; (* seconds *)
			tv_nsec*: SYSTEM.ADDRESS; (* nanoseconds *)
		@@endrecord@@

		@@types inc=time.h: clockid_t* = clockid_t@@

	PROCEDURE [ccall] clock_gettime* (clock_id: clockid_t; VAR tp: timespec_t): INTEGER;

END @@sub@@Rt.
