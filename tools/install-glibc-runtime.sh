#!/bin/bash
# Install the glibc runtime (libc6 and libgcc-s1) into a Kyanite rootfs from Debian .deb files.
#
# Usage: install-glibc-runtime.sh <deb-dir> <rootfs-dir> <lib-prefix> <loader-name>
#   e.g. install-glibc-runtime.sh deb_extract rootfs-aarch64 aarch64-linux-gnu ld-linux-aarch64.so.1
#
# <deb-dir> holds the .deb files downloaded by fetch-debian-runtime.sh. The
# libraries are copied into <rootfs-dir>/lib and <rootfs-dir>/usr/lib, the real
# dynamic linker into <rootfs-dir>/lib, and /etc/kpkg/assume-installed is written
# so kpkg treats exactly these packages as already installed.

set -euo pipefail

DEB_DIR="${1:?usage: $0 <deb-dir> <rootfs-dir> <lib-prefix> <loader-name>}"
ROOTFS="${2:?usage: $0 <deb-dir> <rootfs-dir> <lib-prefix> <loader-name>}"
LIB_PREFIX="${3:?usage: $0 <deb-dir> <rootfs-dir> <lib-prefix> <loader-name>}"
LOADER_NAME="${4:?usage: $0 <deb-dir> <rootfs-dir> <lib-prefix> <loader-name>}"

PACKAGES="libc6 libgcc-s1"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# --- 1. Extract each package into its own directory ---------------------------

declare -A DEB_OF
for deb in "$DEB_DIR"/*.deb; do
  pkg="$(dpkg-deb -f "$deb" Package)"
  DEB_OF["$pkg"]="$deb"
  mkdir -p "$WORK/$pkg"
  dpkg-deb -x "$deb" "$WORK/$pkg"
done

for pkg in $PACKAGES; do
  if [ -z "${DEB_OF[$pkg]:-}" ]; then
    echo "ERROR: package $pkg was not downloaded" >&2
    exit 1
  fi
done

echo "glibc runtime from Debian: $(dpkg-deb -f "${DEB_OF[libc6]}" Version)"

# --- 2. Install ----------------------------------------------------------------

mkdir -p "$ROOTFS/lib" "$ROOTFS/usr/lib" "$ROOTFS/etc/kpkg"

for pkg in $PACKAGES; do
  if [ -d "$WORK/$pkg/lib/$LIB_PREFIX" ]; then
    cp -a "$WORK/$pkg/lib/$LIB_PREFIX/." "$ROOTFS/lib/"
  fi
  if [ -d "$WORK/$pkg/usr/lib/$LIB_PREFIX" ]; then
    cp -a "$WORK/$pkg/usr/lib/$LIB_PREFIX/." "$ROOTFS/usr/lib/"
  fi
done

# The real dynamic linker (not a possibly broken absolute symlink).
LOADER_SOURCE="$(find "$WORK/libc6" -type f -name "$LOADER_NAME" -print -quit)"
if [ -z "$LOADER_SOURCE" ]; then
  echo "ERROR: dynamic linker not found: $LOADER_NAME" >&2
  find "$WORK/libc6" -name 'ld-linux*' -ls >&2 || true
  exit 1
fi
install -D -m 0755 "$LOADER_SOURCE" "$ROOTFS/lib/$LOADER_NAME"

# --- 3. Packages kpkg must treat as already installed --------------------------
# Names and "Provides" of the installed packages. Provides matter: a package may
# depend on a name that one of these provides (for example libgcc1).

{
  for pkg in $PACKAGES; do
    dpkg-deb -f "${DEB_OF[$pkg]}" Package
    dpkg-deb -f "${DEB_OF[$pkg]}" Provides | tr ',' '\n' | sed 's/([^)]*)//g; s/[[:space:]]//g'
  done
} | grep -v '^$' | sort -u > "$ROOTFS/etc/kpkg/assume-installed"

echo "assume-installed:"
sed 's/^/  /' "$ROOTFS/etc/kpkg/assume-installed"
