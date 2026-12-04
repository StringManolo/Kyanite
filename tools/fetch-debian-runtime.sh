#!/bin/bash
# Download the glibc runtime (libc6 and libgcc-s1) for one architecture from Debian stable.
#
# It is meant to run INSIDE a debian:stable-slim container, so the libraries come
# from the same suite kpkg installs packages from (and not from the CI runner OS):
#
#   docker run --rm -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
#     -v "$PWD/tools/fetch-debian-runtime.sh:/fetch.sh:ro" \
#     -v "$PWD/deb_extract:/out" \
#     debian:stable-slim bash /fetch.sh <amd64|arm64|armhf> /out
#
# The .deb files are written to <out-dir>. Only these two packages are shipped in
# the base: almost every Debian program needs them. Anything else (OpenSSL, zlib,
# ...) is installed by kpkg, together with the package that asks for it, and then
# gets security updates through `kpkg upgrade`.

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

cd "$OUT"
apt-get download -o APT::Sandbox::User=root "libc6:$A" "libgcc-s1:$A"

echo "Downloaded:"
ls -l -- *.deb

# The container runs as root; give the files back to the user that started it.
if [ -n "${HOST_UID:-}" ]; then
  chown -R "$HOST_UID:${HOST_GID:-$HOST_UID}" "$OUT"
fi
