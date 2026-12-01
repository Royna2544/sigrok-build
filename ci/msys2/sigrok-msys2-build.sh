#!/bin/bash
##
## This file is part of the sigrok-util project.
##
## This program is free software; you can redistribute it and/or modify
## it under the terms of the GNU General Public License as published by
## the Free Software Foundation; either version 3 of the License, or
## (at your option) any later version.
##
## This program is distributed in the hope that it will be useful,
## but WITHOUT ANY WARRANTY; without even the implied warranty of
## MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
## GNU General Public License for more details.
##
## You should have received a copy of the GNU General Public License
## along with this program; if not, see <http://www.gnu.org/licenses/>.
##

# Builds libserialport, libsigrok, libsigrokdecode and PulseView (Qt6) in an
# MSYS2 UCRT64 shell and packages them as a portable directory:
#   $DIST_DIR/bin    pulseview.exe, DLLs, Qt plugins, zadig.exe
#   $DIST_DIR/lib    Python standard library for the protocol decoders
#   $DIST_DIR/share  protocol decoders and firmware
# GLib finds share/ next to bin/, Python finds lib/pythonX.Y next to bin/.
#
# Expects: GIT_CLONE, LIBSERIALPORT_REPO, LIBSIGROK_REPO, LIBSIGROK_BRANCH,
# LIBSIGROKDECODE_REPO, LIBSIGROKDECODE_BRANCH, FX2LAFW_BIN_URL, BUILD_TYPE (Release/Debug),
# PV_SRC_DIR (PulseView checkout), DIST_DIR (output directory).

set -e
set -x

PREFIX="$PWD/sr"
BUILD_DIR="$PWD/build"
PARALLEL="-j$(nproc)"
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig"

mkdir -p "$PREFIX" "$BUILD_DIR"
cd "$BUILD_DIR"

build_autotools() {
	# $1: directory, rest: configure options
	local dir=$1
	shift
	cd "$dir"
	./autogen.sh
	./configure --prefix="$PREFIX" "$@"
	make $PARALLEL
	make install
	cd ..
}

$GIT_CLONE "$LIBSERIALPORT_REPO" libserialport
build_autotools libserialport

$GIT_CLONE -b "${LIBSIGROK_BRANCH:-master}" "$LIBSIGROK_REPO" libsigrok
build_autotools libsigrok --disable-python --disable-ruby --disable-java

$GIT_CLONE -b "${LIBSIGROKDECODE_BRANCH:-master}" "$LIBSIGROKDECODE_REPO" libsigrokdecode
build_autotools libsigrokdecode

mkdir -p pulseview-build
cd pulseview-build
cmake -G Ninja \
	-DCMAKE_INSTALL_PREFIX="$PREFIX" \
	-DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
	-DDISABLE_WERROR=TRUE \
	-DENABLE_TESTS=FALSE \
	"$PV_SRC_DIR"
ninja
ninja install
cd ..

# Portable directory
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR/bin" "$DIST_DIR/share" "$DIST_DIR/lib"
cp "$PREFIX/bin/pulseview.exe" "$DIST_DIR/bin/"
cp "$PV_SRC_DIR/COPYING" "$DIST_DIR/"
cp "$PV_SRC_DIR/icons/pulseview.ico" "$DIST_DIR/"

# Protocol decoders
cp -r "$PREFIX/share/libsigrokdecode" "$DIST_DIR/share/"
find "$DIST_DIR/share/libsigrokdecode" -name __pycache__ -prune -exec rm -rf {} +

# fx2lafw firmware (SDCC is not available for this toolchain)
mkdir -p "$DIST_DIR/share/sigrok-firmware"
wget -q -O fx2lafw-bin.tar.gz "$FX2LAFW_BIN_URL"
tar xzf fx2lafw-bin.tar.gz
cp sigrok-firmware-fx2lafw-bin-*/*.fw "$DIST_DIR/share/sigrok-firmware/"

# Qt plugins next to the executable (Qt searches applicationDirPath())
QT_PLUGINS="$MINGW_PREFIX/share/qt6/plugins"
for p in platforms/qwindows.dll styles/qmodernwindowsstyle.dll \
		imageformats/qsvg.dll imageformats/qico.dll iconengines/qsvgicon.dll; do
	[ -f "$QT_PLUGINS/$p" ] || continue
	mkdir -p "$DIST_DIR/bin/$(dirname "$p")"
	cp "$QT_PLUGINS/$p" "$DIST_DIR/bin/$p"
done

# Python standard library for libsigrokdecode
PY_VER=$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])')
cp -r "$MINGW_PREFIX/lib/python$PY_VER" "$DIST_DIR/lib/"
PY_DIR="$DIST_DIR/lib/python$PY_VER"
rm -rf "$PY_DIR"/{test,idlelib,tkinter,turtledemo,ensurepip,site-packages,config-*}
find "$PY_DIR" -name __pycache__ -prune -exec rm -rf {} +

# DLLs from the MSYS2 prefix and our prefix, for the executable, the Qt
# plugins and the Python extension modules. ldd only resolves DLLs on PATH,
# so our prefix (libsigrok, libsigrokdecode, ...) must be on it.
copy_dlls() {
	local f dll
	for f in "$@"; do
		PATH="$PREFIX/bin:$PATH" ldd "$f" | awk '$2 == "=>" {print $3}' |
			while read -r dll; do
				case "$dll" in
				"$MINGW_PREFIX"/bin/*|"$PREFIX"/bin/*)
					[ -f "$DIST_DIR/bin/$(basename "$dll")" ] ||
						cp "$dll" "$DIST_DIR/bin/"
					;;
				esac
			done
	done
}
copy_dlls "$DIST_DIR/bin/pulseview.exe" \
	$(find "$DIST_DIR/bin" -mindepth 2 -name '*.dll') \
	$(find "$PY_DIR" -name '*.pyd')

# Check that the package is complete: resolve with only the package and
# Windows on PATH, as on a user's machine.
missing=$(for f in "$DIST_DIR/bin/pulseview.exe" $(find "$DIST_DIR/bin" -name '*.dll'); do
	PATH="$DIST_DIR/bin:/c/Windows/System32:/c/Windows" /usr/bin/ldd "$f" |
		grep -i 'not found' | sed "s|^|$(basename "$f"): |"
done | sort -u)
if [ -n "$missing" ]; then
	echo "Missing DLLs in the package:"
	echo "$missing"
	exit 1
fi
echo "Package DLLs: $(ls "$DIST_DIR/bin"/*.dll | wc -l)"

# Zadig, to install the WinUSB driver for USB devices
wget -q -O "$DIST_DIR/bin/zadig.exe" \
	https://github.com/pbatard/libwdi/releases/download/v1.5.1/zadig-2.9.exe || true

# Smoke test (a GUI executable may not write to the console)
"$DIST_DIR/bin/pulseview.exe" --version > version.txt 2>&1 || true
head -5 version.txt || true
