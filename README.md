# BlackBox Component Builder cross-platform

## Supported operating systems

List of supported operating systems:
* Windows (amd64, i386)
* GNU/Linux (amd64, i386)
* OpenBSD (amd64)
* FreeBSD (amd64)
* NetBSD (amd64, i386)

Tested on:
* Windows XP, 7, 10, 11
* GNU/Linux:
  * Linux Mint 21.2, 22.2, 27 (Cinnamon 64-bit)
  * Ubuntu 16.04/18.04/20.04 LTS
  * Debian 9.3, 9.4, 10.4 (Xfce/Mate/GNOME/Cinnamon)
  * Alt Linux p11
  * Fedora 31
  * CentOS 8
  * Arch Linux 4.9.6
  * Manjaro Linux 18.0.4, 21.2.0
  * WSL (Debian)
* OpenBSD 8.0 (amd64)
* FreeBSD 15.1 (amd64)
* NetBSD 11.1 (amd64; i386 in the 32-bit compatibility layer)

## Packages

Packages available [here](https://blackbox.oberon.org/download)

## Build

### Install dependencies

In most GNU/Linux OS requared Gtk4 libraries already installed.

#### OpenBSD (amd64)

	doas pkg_add gtk+4

#### NetBSD (amd64)

	pkgin install gtk4

On amd64, the build uses the 64-bit `dev0NetBSD64`. To run the 32-bit
version, the 32-bit compatibility libraries (`/usr/lib/i386`) must be
installed. pkgsrc has no 32-bit GTK 4 on amd64, thus the 32-bit GUI
version does not run there.

#### Debian

	sudo apt install libgtk-4-1


### Build from repository

Choose one of flowing scripts to build BlackBox according you OS

	./build-windows.bat

	./build-linux

	./build-linux64

	./build-openbsd

	./build-freebsd

	./build-netbsd

	./build-netbsd64

`build-linux` and `build-netbsd` make the i386 version, `build-linux64`
and `build-netbsd64` make the amd64 version. All of them build in this
directory: the code files and the executables of the two versions have
the same names, thus a build replaces the other version.
`run-dev0` runs the dev0 of the computer: `dev0Linux` or `dev0NetBSD` on
i386, `dev0Linux64` or `dev0NetBSD64` on amd64. Each dev0 can build the
i386 and the amd64 version, thus on amd64 the build does not need the
32-bit libraries. `pack-dev0-linux` or `pack-dev0-netbsd` makes the i386
dev0 again from the i386 build, `pack-dev0-linux64` or
`pack-dev0-netbsd64` makes the amd64 dev0 from the amd64 build.
The build and `pack-dev0-*` scripts stop at the first error of the
compiler, the linker or the interpreter.


## Install

### Install dependencies

#### Debian-based distributions

	sudo apt install pax

#### Arch-based distributions

	sudo pacman -S pax

#### Fedora

	sudo dnf install pax

### Install

#### GNU/Linux

	./export-linux <outputDirectory>

amd64 version:

	./export-linux64 <outputDirectory>

#### OpenBSD

	./export-openbsd <outputDirectory>

#### FreeBSD

	./export-freebsd <outputDirectory>

#### NetBSD

	./export-netbsd <outputDirectory>

amd64 version:

	./export-netbsd64 <outputDirectory>

#### Windows

	./export-windows <outputDirectory>

## Run

### BlackBox Component Builder (GUI)

#### On Windows

Run tiled version:

	BlackBox.exe

Run MDI version:

	BlackBoxMDI.exe

#### On other operating systems

	./run-BlackBox

Symbolic link to this script can be created to run from any directory:

	mkdir -p ~/bin && ln -s $(readlink -f run-BlackBox) ~/bin/blackbox

And then BlackBox Component Builder (GUI) can be run with *blackbox* command from anywhere.
The current directory will be used as a BlackBox *secondary* directory.

### BlackBox Component Builder (command line interpreter)

#### On Windows

	BlackBoxInterp.exe

#### On other operating systems

	./run-BlackBoxInterp

Symbolic link to this script can be created to run from any directory:

	mkdir -p ~/bin && ln -s $(readlink -f run-BlackBoxInterp) ~/bin/blackbox-cli

And then BlackBox Component Builder (command line interpreter) can be run with *blackbox-cli* command from anywhere.
The current directory will be used as a BlackBox *secondary* directory.

## Authors

* Oberon microsystems AG
* BlackBox Framework Center
* OberonCore
* Ivan Denisov
* Igor Dehtyarenko
* Anton Dmitriev
* Alexander Shiryaev
* Ketmar Dark
* Anton Shelin
