#!/bin/bash
# Install the glibc runtime and GNU env into a Kyanite rootfs from Debian .deb files.
#
# Usage: install-glibc-runtime.sh <deb-dir> <rootfs-dir> <lib-prefix> <loader-name>
#   e.g. install-glibc-runtime.sh deb_extract rootfs-aarch64 aarch64-linux-gnu ld-linux-aarch64.so.1
#
# <deb-dir> holds the .deb files downloaded by fetch-debian-runtime.sh. They
# include more libraries than the rootfs needs (the whole dependency closure of
# coreutils), so only the packages that are really needed are installed:
#
#   - libc6 and libgcc-s1 always (every Debian program needs them);
#   - every package that provides a shared library needed, directly or not, by
#     env or by a library already selected (found by reading the ELF headers).
#
# Packages that are not needed (for example OpenSSL, only used by checksum tools
# of coreutils) are left out. kpkg installs them from the repository if a
# package asks for them. /etc/kpkg/assume-installed lists exactly what was
# installed, so kpkg and the files in the rootfs always agree.

set -euo pipefail

DEB_DIR="${1:?usage: $0 <deb-dir> <rootfs-dir> <lib-prefix> <loader-name>}"
ROOTFS="${2:?usage: $0 <deb-dir> <rootfs-dir> <lib-prefix> <loader-name>}"
LIB_PREFIX="${3:?usage: $0 <deb-dir> <rootfs-dir> <lib-prefix> <loader-name>}"
LOADER_NAME="${4:?usage: $0 <deb-dir> <rootfs-dir> <lib-prefix> <loader-name>}"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# --- 1. Extract every package into its own directory --------------------------

declare -A DEB_OF
for deb in "$DEB_DIR"/*.deb; do
  pkg="$(dpkg-deb -f "$deb" Package)"
  DEB_OF["$pkg"]="$deb"
  mkdir -p "$WORK/$pkg"
  dpkg-deb -x "$deb" "$WORK/$pkg"
done

for need in coreutils libc6 libgcc-s1; do
  if [ -z "${DEB_OF[$need]:-}" ]; then
    echo "ERROR: package $need was not downloaded" >&2
    exit 1
  fi
done

echo "glibc runtime from Debian: $(dpkg-deb -f "${DEB_OF[libc6]}" Version)"

# --- 2. Work out which packages are needed -----------------------------------

# Prints the package that ships the shared library file $1, if any.
provider_of() {
  local so="$1" pkg sub
  for pkg in "${!DEB_OF[@]}"; do
    for sub in "lib/$LIB_PREFIX" "usr/lib/$LIB_PREFIX" lib usr/lib; do
      if [ -e "$WORK/$pkg/$sub/$so" ] || [ -L "$WORK/$pkg/$sub/$so" ]; then
        echo "$pkg"
        return 0
      fi
    done
  done
  return 1
}

needed_of() {
  readelf -d "$1" 2>/dev/null | sed -n 's/.*Shared library: \[\(.*\)\]/\1/p'
}

ENV_BIN="$WORK/coreutils/usr/bin/env"
if [ ! -f "$ENV_BIN" ]; then
  echo "ERROR: usr/bin/env not found in the Debian coreutils package" >&2
  exit 1
fi

declare -A SELECTED
SELECTED[libc6]=1
SELECTED[libgcc-s1]=1

CHANGED=1
while [ "$CHANGED" -eq 1 ]; do
  CHANGED=0
  while IFS= read -r elf; do
    for so in $(needed_of "$elf"); do
      if ! pkg="$(provider_of "$so")"; then
        echo "ERROR: $elf needs $so, but no downloaded package provides it" >&2
        exit 1
      fi
      if [ -z "${SELECTED[$pkg]:-}" ]; then
        SELECTED[$pkg]=1
        CHANGED=1
        echo "  needed: $pkg (provides $so)"
      fi
    done
  done < <(
    echo "$ENV_BIN"
    for pkg in "${!SELECTED[@]}"; do
      find "$WORK/$pkg" -type f -name '*.so*'
    done
  )
done

echo "Packages installed in the rootfs: ${!SELECTED[*]}"
echo "Packages downloaded but not needed: $(for p in "${!DEB_OF[@]}"; do [ -z "${SELECTED[$p]:-}" ] && [ "$p" != coreutils ] && echo -n "$p "; done)"

# --- 3. Install ---------------------------------------------------------------

mkdir -p "$ROOTFS/lib" "$ROOTFS/usr/lib" "$ROOTFS/usr/bin" "$ROOTFS/etc/kpkg"

for pkg in "${!SELECTED[@]}"; do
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

install -m 0755 "$ENV_BIN" "$ROOTFS/usr/bin/env"

# --- 4. Packages kpkg must treat as already installed -------------------------
# Names and "Provides" of the installed packages, plus coreutils (env comes from
# it; the other tools are Rust). Provides matter: libselinux1t64 provides
# libselinux1, and a package may depend on either name.

{
  for pkg in "${!SELECTED[@]}" coreutils; do
    dpkg-deb -f "${DEB_OF[$pkg]}" Package
    dpkg-deb -f "${DEB_OF[$pkg]}" Provides | tr ',' '\n' | sed 's/([^)]*)//g; s/[[:space:]]//g'
  done
} | grep -v '^$' | sort -u > "$ROOTFS/etc/kpkg/assume-installed"

echo "assume-installed:"
sed 's/^/  /' "$ROOTFS/etc/kpkg/assume-installed"
