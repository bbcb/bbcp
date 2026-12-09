# bindgen

bindgen makes the interface modules (bindings) of the Unix subsystems of
BlackBox: `Lin` (GNU/Linux), `Fbsd` (FreeBSD), `Obsd` (OpenBSD) and `Nbsd`
(NetBSD). An interface module has only declarations. Its procedures are in a
C library, for example `LinLibc`, `ObsdNet` or `FbsdGtk4Gtk`.

Each module has one template for all operating systems (`mod/<Module>.t`).
bindgen reads the facts that change between operating systems and machines
from the C headers of the host:

* the values of constants (macros and enumerations);
* the sizes of C types;
* the layouts of C structures (bindgen adds the pad fields);
* the symbols in the shared libraries.

bindgen must run on the target operating system. For example, you must
run it on OpenBSD to make the `Obsd` modules.

## Requirements

* Python 3.10 or later (standard library only)
* a C compiler (`cc`, or the compiler in `CC`) and the C headers
* `pkg-config` and the development files of GLib, Pango, cairo,
  GDK-Pixbuf, GTK 4 and X11 (for the GUI modules)
* GNU/Linux: the 32-bit C library and headers (`gcc -m32`) for the i386
  target, and the 32-bit `.pc` files of GLib, Pango and cairo
* NetBSD: run bindgen on NetBSD/amd64. It makes the amd64 and the i386
  modules. The i386 target needs the 32-bit compatibility libraries
  (`gcc -m32`, `/usr/lib/i386`). pkgsrc has no 32-bit GLib and GTK 4 on
  amd64, thus the i386 GUI modules use the amd64 headers. Only
  `glibconfig.h` is different for 32 bits: bindgen uses a 32-bit copy of
  it (with a warning). The symbol check of the i386 GUI modules is skipped.

## Use

	cd bindgen
	make                 # generate into out/<SUB>/
	make check           # compare with the committed .odc files
	make install         # copy into <SUB>/Mod and <SUB>/Mod64

`SUB` is the subsystem. If you do not set it, bindgen finds it from the
host. Other examples:

	make SUB=Lin MODULES="Libc Net"
	make parse SUB=Obsd  # template syntax only; no C compiler
	make test            # unit tests
	sh install.sh -n Lin # show what install does, but do not do it

You can also use `bindgen.py` directly:

	python3 bindgen.py gen Lin -m Libc -v
	python3 bindgen.py check Lin

## Output

	out/<SUB>/<machine>/<Module>.txt   text for each target
	out/<SUB>/Mod/<Module>.txt, .odc   first target
	out/<SUB>/Mod64/<Module>.txt, .odc second target, only if its text is
	                                   not the same as the first target
	out/<SUB>/manifest                 the directories of each module
	out/<SUB>/<machine>/strerrnocase.txt
	                                   CASE lines for the errno texts
	out/<SUB>/check/                   report and diff files of "check"

If the texts of the two targets are the same, there is one module for both
(the header shows `i386/amd64`).

`check` compares the exported identifiers. For a record, it compares the
exported fields with their offsets. It shows the removed, added and changed
exports, and the client modules that use a removed export. The exit status
is not zero if a client module uses a removed export.

## Configuration: os/\<SUB\>.conf

	subsystem Lin
	osname GNU/Linux                 # if not set: from uname
	target i386 32 -m32 pkgpath=/usr/lib32/pkgconfig
	target amd64 64 -m64
	ldl -ldl                         # linker flags for the symbol check
	lib c libc.so.6                  # @@lib c@@ in the templates
	modules Libc LibW Net ...        # in the order of the imports

`target <machine> <bits> [C compiler flags] [pkgpath=...]`: the first target
goes to `<SUB>/Mod`, the second target goes to `<SUB>/Mod64`. `pkgpath` sets
`PKG_CONFIG_PATH` for this target.

## Template language

A template is the text of the module with directives in `@@...@@`. Text that
is not a directive does not change.

### Substitutions

* `@@sub@@`: the subsystem, for example `Lin`
* `@@osname@@`, `@@machine@@`: for the comment at the start of the module
* `@@lib <name>@@`: the soname of the library `<name>` (see `lib` in the
  configuration)

### Conditions and includes

	@@if os=Lin|Fbsd bits=64@@
	...
	@@elif os!=Nbsd machine=i386@@
	...
	@@else@@
	...
	@@endif@@
	@@include Libc.{sub}.t@@

These directives must be on a line of their own. The keys are `os`,
`machine` and `bits`. All terms of a condition must be true. `{sub}` in an
include name is the subsystem.

### Options of the C directives

* `inc=a.h,b.h`: the headers to include
* `def=_GNU_SOURCE`: macros to define
* `pkg=gtk4`: packages for `pkg-config --cflags`

`@@setup inc=... def=... pkg=...@@` sets these options for all directives of
the module. `siginc=` adds headers for the signature check only.
`sigalias=symbol:name,...` gives the C function whose prototype the
signature check uses for a symbol (FreeBSD: `__bsd_iconv:iconv`). If a macro
gives the name of a function (`#define inet_addr __inet_addr`), the check
uses that function without `sigalias`. For a symbol `__<name><version>`
(NetBSD: `__stat50`), the check uses the prototype of `<name>`.

### Constants

	@@const t=int inc=signal.h: SIG_BLOCK*, SIG_UNBLOCK*, SIG%*, -SIGEV_%@@

* `NAME*`: an exported constant; `NAME`: a constant that is not exported
* `OB*=CNAME`: the Component Pascal name is `OB`, the C name is `CNAME`
* `PREFIX%*`: all macros that start with `PREFIX` (`%` is the wildcard)
* `-PATTERN`: do not use these names
* `t=int|set|char|ulong`: the kind of the value. `set` gives `{0,2..4}`.
  `ulong` is for unsigned C values: on a 64-bit target, a value of 2^31 or
  more stays positive (LONGINT).
* `map=GDK_/GDK_KEY_`: the Component Pascal name `GDK_x` is the C name
  `GDK_KEY_x`
* `alias=no`: always write the value. Without this option, a macro that is
  the name of another constant gives an alias (`O_NDELAY* = O_NONBLOCK`).

A hexadecimal C literal stays hexadecimal (`5421H`). The constants of a
pattern are sorted by value, then by name.

`@@errnocase inc=errno.h: E%, -ERESTART@@` writes `strerrnocase.txt`.

### Types

	@@types inc=sys/types.h:
		size_t* = size_t as addr
		off_t* = off_t
		sigset_t* = sigset_t as bytes
	@@

Without `as`, the size of the C type gives the type: 1 SHORTCHAR,
2 SHORTINT, 4 INTEGER, 8 LONGINT.

* `as addr`: `SYSTEM.ADDRESS`; the size must be the pointer size
* `as word`: `SYSTEM.ADDRESS` if the size is the pointer size, else as
  without `as`. Then the text can be the same for 32-bit and 64-bit targets.
* `as set`: `SET`
* `as bytes`: `ARRAY [untagged] n OF BYTE`
* `as words`: `ARRAY [untagged] n OF INTEGER` (32-bit) or `LONGINT` (64-bit)

`SYSTEM.ADDRESS` is INTEGER on i386 and LONGINT on amd64. For a client
module, it is the same as these types.

### Records

	@@record stat_t* c="struct stat" inc=sys/stat.h@@
		st_mode*: mode_t;
		st_size*: off_t;
		st_mtim*: timespec_t;
	@@endrecord@@

The fields are Component Pascal fields. Write only the fields that you
need. bindgen gets the offset and the size of each field from C:

* It sorts the fields by their C offsets (the order can change between
  machines).
* Where C has a gap, it adds `padN: ARRAY [untagged] k OF BYTE`. It also
  adds pad bytes at the end, to make the size of the C structure.
* It stops with an error if the size of a field is not the size of the C
  member, or if the compiler puts a field after its C offset.

Options: `c="C type"` (necessary), `flag=untagged|union|align8` (default
`untagged`). A nested record is possible:

	_sifields*: RECORD [union]
		_kill*: RECORD [untagged]
			si_pid*: pid_t;
		END;
	END;

`name: type @ cmember` gives the C member of a field if its name is not the
name of the field. `@ -` means that the field is not in C.

The rules for the layout are the rules of the BlackBox compilers (DevCPV486
and DevCPVamd64): in an `[untagged]` record, the alignment of a field is its
size, but not more than 4. In an `[align8]` record, the limit is 8.

### Assertions

	@@assert inc=fenv.h: sizeof(fenv_t) <= 128@@

The C expression must be true. Use it for declarations that are not made by
bindgen.

## Checks

* Records: the layout of each generated record is the layout of C.
* Symbols: bindgen loads the library of the module (`dlopen`) and finds
  each procedure (`dlsym`). It shows a warning for each symbol that it does
  not find. Use `--no-symbols` to skip this check.
* Signatures (`sigcheck.py`): bindgen gets the C prototypes from the C
  compiler (`gcc -aux-info`, or `clang -Xclang -ast-dump`). For each
  procedure, it compares the number of arguments, the size and the kind
  (integer, real, pointer) of each argument, and the result. A tagged open
  array or a tagged record as a VAR parameter also passes a length or a type
  tag: bindgen shows a warning for it. Use `--no-signatures` to skip this
  check. The headers are the headers of the directives of the module, and
  the headers of `@@setup siginc=...@@`. A function that is only a
  function-like macro in C (OpenBSD: `htons`) has no prototype; bindgen
  does not check it.
* The module must import `SYSTEM` if it uses `SYSTEM`.
* A name must not be declared two times, and a constant must be declared
  before it is used.

## Notes

* GNU/Linux, termios: the `B*` constants come from `<asm/termbits.h>`. In
  glibc 2.42 and later, `<termios.h>` has new values (B9600 = 9600). The new
  values do not work with an older glibc.
* `txt2odc.py` converts the text to a BlackBox document.
