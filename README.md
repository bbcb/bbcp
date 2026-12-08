# BlackBox Component Builder cross-platform

## Supported operating systems

List of supported operating systems:
* Windows (amd64, i386)
* GNU/Linux (amd64, i386)
* OpenBSD (amd64)
* FreeBSD (amd64)
* NetBSD (i386)

Tested on:
* Windows XP, 7, 10, 11
* GNU/Linux:
  * Linux Mint 21.2 (Cinnamon)
  * Ubuntu 16.04/18.04/20.04 LTS
  * Debian 9.3, 9.4, 10.4 (Xfce/Mate/GNOME/Cinnamon)
  * Fedora 31
  * CentOS 8
  * Arch Linux 4.9.6
  * Manjaro Linux 18.0.4, 21.2.0
  * Alt Education 9.1
* OpenBSD 8.0 (amd64)
* FreeBSD 15.1 (amd64)
* NetBSD 10.1 (i386)

## Packages

Packages available [here](https://blackbox.oberon.org/download)

## Build

### Install dependencies

In most GNU/Linux OS requared Gtk4 libraries already installed.

#### OpenBSD (amd64)

	doas pkg_add gtk+4


### Build from repository

Choose one of flowing scripts to build BlackBox according you OS

	./build-windows.bat

	./build-linux

	./build-openbsd

	./build-freebsd

	./build-netbsd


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

#### OpenBSD

	./export-openbsd <outputDirectory>

#### FreeBSD

	./export-freebsd <outputDirectory>

#### NetBSD

	./export-netbsd <outputDirectory>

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
