#!/bin/bash
# Download the glibc runtime (and GNU env) for one architecture from Debian stable.
#
# It is meant to run INSIDE a debian:stable-slim container, so the libraries come
# from the same suite kpkg installs packages from (and not from the CI runner OS):
#
#   docker run --rm -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
#     -v "$PWD/tools/fetch-debian-runtime.sh:/fetch.sh:ro" \
#     -v "$PWD/deb_extract:/out" \
#     debian:stable-slim bash /fetch.sh <amd64|arm64|armhf> /out
#
# The .deb files are written to <out-dir>. Which libraries are needed is not
# hard-coded: it is the dependency closure of coreutils (it provides env), plus
# libc6 and libgcc-s1. Package names change between Debian releases (for example
# libselinux1 / libselinux1t64), so asking apt avoids guessing them.

set -euo pipefail

A="${1:?usage: $0 <amd64|arm64|armhf> <out-dir>}"
OUT="${2:?usage: $0 <amd64|arm64|armhf> <out-dir>}"

case "$A" in
  amd64|arm64|armhf) ;;
  *) echo "ERROR: unsupported Debian architecture: $A" >&2; exit 1 ;;
esac

mkdir -p "$OUT"

NATIVE="$(dpkg --print-architecture)"
if [ "$A" != "$NATIVE" ]; then
  dpkg --add-architecture "$A"
fi

apt-get update -qq

# Top-level lines of `apt-cache depends` are package names (virtual packages
# start with "<" and are skipped). The architecture suffix is stripped and
# re-added when downloading.
CLOSURE="$(
  apt-cache depends --recurse \
    --no-recommends --no-suggests --no-conflicts --no-breaks \
    --no-replaces --no-enhances "coreutils:$A" \
    | grep -E '^[a-z0-9]' \
    | sed 's/:.*//' \
    | sort -u
)"

# Keep coreutils and the packages in Debian's "libs" section (shared libraries).
# The name is not a reliable filter: zlib1g is a library and does not start
# with "lib". Which of them end up inside the rootfs is decided later, from the
# libraries that env and the glibc runtime really need.
NAMES=""
for n in $CLOSURE; do
  if [ "$n" = "coreutils" ]; then
    NAMES="$NAMES"$'\n'"$n"
    continue
  fi
  SECTION="$(apt-cache show --no-all-versions "$n:$A" 2>/dev/null | sed -n 's/^Section: //p' | head -n1 || true)"
  case "$SECTION" in
    libs|*/libs) NAMES="$NAMES"$'\n'"$n" ;;
  esac
done
NAMES="$(printf '%s\n' "$NAMES" | grep -v '^$' | sort -u)"

# libc6 and libgcc-s1 are always wanted, whatever the closure says.
NAMES="$(printf '%s\n' "$NAMES" libc6 libgcc-s1 | sort -u)"

echo "Debian packages selected for $A:"
echo "$NAMES" | sed 's/^/  /'

for need in coreutils libc6 libgcc-s1; do
  if ! echo "$NAMES" | grep -qx "$need"; then
    echo "ERROR: $need is missing from the selected packages" >&2
    exit 1
  fi
done

LIST=()
for n in $NAMES; do
  LIST+=("$n:$A")
done

cd "$OUT"
apt-get download -o APT::Sandbox::User=root "${LIST[@]}"

echo "Downloaded:"
ls -l -- *.deb

# The container runs as root; give the files back to the user that started it.
if [ -n "${HOST_UID:-}" ]; then
  chown -R "$HOST_UID:${HOST_GID:-$HOST_UID}" "$OUT"
fi
