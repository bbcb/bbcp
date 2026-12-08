#!/bin/sh
#
# install.sh: copy the generated interface modules into the subsystem
# directories <SUB>/Mod and <SUB>/Mod64.
#
# usage: install.sh [-n] [SUB]
#	-n	show the commands, but do not do them
#	SUB	Lin, Fbsd, Obsd or Nbsd (default: from the host operating system)
#
# Run "make SUB=<SUB>" first. The file out/<SUB>/manifest gives the
# directories of each module: "Libc Mod Mod64" or "Net Mod".
# If a module has no Mod64 version now, its old Mod64 copy is removed.

set -e

cd "$(dirname "${0}")"

DRY=0
if [ "${1}" = "-n" ]; then
	DRY=1
	shift
fi

SUB="${1}"
if [ -z "${SUB}" ]; then
	case "$(uname -s)" in
	Linux) SUB=Lin ;;
	FreeBSD) SUB=Fbsd ;;
	OpenBSD) SUB=Obsd ;;
	NetBSD) SUB=Nbsd ;;
	*) echo "unknown operating system: $(uname -s)" >&2; exit 1 ;;
	esac
fi

OUT="out/${SUB}"
MANIFEST="${OUT}/manifest"
DST="../${SUB}"

if [ ! -f "${MANIFEST}" ]; then
	echo "${MANIFEST}: not found: run \"make SUB=${SUB}\" first" >&2
	exit 1
fi

run() {
	echo "$*"
	if [ ${DRY} -eq 0 ]; then
		"$@"
	fi
}

while read -r name dirs; do
	[ -n "${name}" ] || continue
	run cp "${OUT}/Mod/${name}.odc" "${DST}/Mod/${name}.odc"
	case " ${dirs} " in
	*" Mod64 "*)
		if [ ! -d "${DST}/Mod64" ]; then
			run mkdir "${DST}/Mod64"
		fi
		run cp "${OUT}/Mod64/${name}.odc" "${DST}/Mod64/${name}.odc"
		;;
	*)
		if [ -f "${DST}/Mod64/${name}.odc" ]; then
			run rm "${DST}/Mod64/${name}.odc"
		fi
		;;
	esac
done < "${MANIFEST}"
