# bindgen: make the interface modules (bindings) of a Unix subsystem.
# Works with GNU make and BSD make.
#
#	make [SUB=Lin] [MODULES="Libc Net"]	generate into out/<SUB>
#	make check [SUB=Lin]	compare with the committed .odc files
#	make parse [SUB=Lin]	check the template syntax only (no C compiler)
#	make install [SUB=Lin]	copy the generated .odc files into <SUB>/Mod, <SUB>/Mod64
#	make test	run the unit tests
#	make clean	remove out/
#
# If SUB is empty, bindgen finds it from the host operating system.

PYTHON ?= python3
SUB ?=
MODULES ?=

all:
	${PYTHON} bindgen.py gen ${SUB} --modules "${MODULES}"

check:
	${PYTHON} bindgen.py check ${SUB}

parse:
	${PYTHON} bindgen.py parse ${SUB} --modules "${MODULES}"

install:
	sh install.sh ${SUB}

test:
	${PYTHON} -m unittest discover -s test -v

clean:
	rm -rf out

.PHONY: all check parse install test clean
