#!/usr/bin/env bash
# usage: test-packages.sh PROOT ROOTFS.tar.xz LIST SHARD SHARDS OUTDIR
# Every package is installed in its own fresh copy of the rootfs, so a broken one cannot affect the next.
set -u
PROOT=$(realpath "$1"); TARBALL=$(realpath "$2"); LIST=$(realpath "$3"); SHARD=$4; SHARDS=$5
mkdir -p "$6/logs"; OUT=$(realpath "$6")
TSV=$OUT/results-$SHARD.tsv; : > "$TSV"
TMP=$(mktemp -d); trap 'chmod -R u+w "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT

# armv7 on another CPU: proot runs the programs through qemu, which is several times slower
QEMU=(); SLOW=1
if [ "${ARCH:-}" = armv7 ] && [[ $(uname -m) != arm* ]]; then
  qemu=$(command -v qemu-arm-static) || { echo "::error::qemu-arm-static is not installed"; exit 1; }
  QEMU=(-q "$qemu")
  SLOW=4
fi

# run a command inside rootfs $1, with a time limit of $2 seconds
in_root() {
  timeout -k 10 $(($2 * SLOW)) env -i HOME=/root USER=root TERM=dumb LANG=C.UTF-8 \
    PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/usr/games \
    "$PROOT" "${QEMU[@]}" --kill-on-exit --link2symlink -0 -r "$1" -b /dev -b /proc -b /sys -w /root \
    /bin/sh -c "$3" </dev/null 2>&1
}
# kpkg add, retried when the download fails on DNS; the retries stay visible in the report
kpkg_add() {
  local try rc out
  for try in 1 2 3; do
    out=$(in_root "$R" 900 "kpkg add $1"); rc=$?
    printf '%s\n' "$out" >> "$log"
    { [ $rc -eq 0 ] || ! grep -q 'Dns Failed' <<<"$out" || [ $try -eq 3 ]; } && return $rc
    dns=" (DNS retry)"
    sleep $((try * 10))
  done
}
result() {
  local status=$2 detail=$3 p pattern reason alt
  while IFS=$'\t' read -r p pattern reason alt; do
    [ "$p" = "$1" ] || continue
    if [[ $status =~ FAIL$ && $detail =~ $pattern ]]; then
      status=PROOT_LIMIT; detail="$reason Alternative: $alt"
    elif [ "$status" = OK ]; then
      detail="$detail (listed in proot-limits.tsv but passes: review the entry)"
    fi
  done < "$LIMITS"
  printf '%s\t%s\t%s\n' "$1" "$status" "$detail" | tee -a "$TSV"
}

mkdir "$TMP/base"
tar -xpf "$TARBALL" -C "$TMP/base" || exit 1
HERE=$(dirname "$(realpath "${BASH_SOURCE[0]}")"); REPO=$(realpath "$HERE/../..")
# test the hooks and proot limits of this commit, not only the ones of the last release
mkdir -p "$TMP/base/usr/share/kpkg"
cp -a "$REPO/rootfs-overlay/usr/share/kpkg/." "$TMP/base/usr/share/kpkg/"
# bash is brush until the real package is installed (same links as build-rootfs.yml)
[ -e "$TMP/base/bin/bash" ] || ln -s brush "$TMP/base/bin/bash"
[ -e "$TMP/base/usr/bin/bash" ] || ln -s ../../bin/brush "$TMP/base/usr/bin/bash"
cp "$REPO/rootfs-overlay/etc/kpkg/ignore-depends" "$TMP/base/etc/kpkg/ignore-depends"
LIMITS=$REPO/rootfs-overlay/usr/share/kpkg/proot-limits.tsv
ok=0
for try in 1 2 3; do
  if in_root "$TMP/base" 600 "kpkg update"; then ok=1; break; fi
  sleep 20
done
[ "$ok" = 1 ] || { echo "::error::kpkg update failed"; exit 1; }

# the dynamic loader of the rootfs, not of the host
for LDSO in /lib64/ld-linux-x86-64.so.2 /lib/ld-linux-aarch64.so.1 /lib/ld-linux-armhf.so.3; do
  [ -e "$TMP/base$LDSO" ] || [ -L "$TMP/base$LDSO" ] && break
done
FATAL='error while loading shared libraries|symbol lookup error|version .GLIBC[A-Z_0-9.]*. not found|Exec format error|bad interpreter|ModuleNotFoundError|Can.t locate [^ ]+ in @INC|Segmentation fault'
# never start these, not even with --version
DANGEROUS='^(reboot|halt|poweroff|shutdown|init|telinit|kill|killall|killall5|pkill|skill|snice)$'

i=0
while read -r pkg; do
  i=$((i + 1))
  [ $(( (i - 1) % SHARDS )) -eq "$SHARD" ] || continue
  R=$TMP/root; log=$OUT/logs/$pkg.log
  chmod -R u+w "$R" 2>/dev/null; rm -rf "$R"; cp -a "$TMP/base" "$R"
  echo "::group::$pkg"

  forced=""; dns=""; : > "$log"
  kpkg_add "$pkg"; rc=$?
  if [ $rc -ne 0 ] && grep -q 'use --force to overwrite' "$log"; then
    # name the first colliding file, so the report shows what is behind the --force
    clash=$(grep -m1 'use --force to overwrite' "$log" | grep -oE '(^| )/[^ ]+' | head -1 | tr -d ' ')
    forced=" (--force: ${clash:-unknown})"
    kpkg_add "--force $pkg"; rc=$?
  fi
  forced="$forced$dns"
  cat "$log"
  echo "::endgroup::"

  if grep -qE 'is provided by the base system|is already installed' "$log" && grep -qE "\[=\] $pkg " "$log"; then
    result "$pkg" BASE "already part of the rootfs, not tested"; continue
  fi
  if grep -q "package '$pkg' not found in the index" "$log"; then
    result "$pkg" NOT_FOUND "not in the index"; continue
  fi
  if [ $rc -ne 0 ]; then
    result "$pkg" INSTALL_FAIL "exit $rc$forced: $(grep -vE '^\s*$' "$log" | tail -1 | tr '\t' ' ' | cut -c1-200)"; continue
  fi

  # the system itself must survive the install (packages installed with --force replace Rust tools)
  if ! in_root "$R" 60 'ls / >/dev/null && cat /etc/os-release >/dev/null && echo x | grep -q x && kpkg --version >/dev/null' >> "$log"; then
    result "$pkg" BREAKS_SYSTEM "basic commands fail after installing$forced"; continue
  fi

  mapfile -t bins < <(in_root "$R" 60 "kpkg info -L $pkg" | grep -E '^/(usr/)?(s?bin|games)/' | head -40)
  problem=""; slow=""; ran=0; warn=""

  # every file of the package: dangling links, missing interpreters, missing libraries
  in_root "$R" 60 "kpkg info -L $pkg" | grep '^/' > "$TMP/files"
  # optional helper scripts that need something the package does not depend on
  optional=$(awk -F'\t' -v p="$pkg" '$1 == p { print $2 }' "$HERE/optional.tsv" | tr '\n' ' ')
  note=$(awk -F'\t' -v p="$pkg" '$1 == p { printf " (optional: %s needs %s)", $2, $3 }' "$HERE/optional.tsv")
  forced="$forced$note"
  python3 "$HERE/check-files.py" "$R" "$TMP/files" $optional > "$TMP/check"
  problem=$(grep -m1 '^FAIL ' "$TMP/check" | cut -c6-)
  warn=$(grep -m1 '^WARN ' "$TMP/check" | cut -c6-)
  while read -r _ elf; do
    [ -z "$problem" ] || break
    missing=$(in_root "$R" 30 "$LDSO --list '$elf'" | grep -m1 'not found')
    [ -n "$missing" ] && problem="$elf: $missing"
  done < <(grep '^ELF ' "$TMP/check" | head -200)
  cat "$TMP/check" >> "$log"
  for bin in "${bins[@]}"; do
    [ -z "$problem" ] || break
    name=${bin##*/}
    # fstab-decode runs its argument as a command; dh_* are Debian packaging helpers
    [[ $name =~ $DANGEROUS || $name = fstab-decode || $name = dh_* || $name = instmodsh || $name = alsabat-test || " $optional " = *" $name "* || ! $name =~ ^[A-Za-z0-9._+[-]+$ ]] && continue
    arg=--version; [ "$name" = busybox ] && arg=--help
    out=$(in_root "$R" 20 "'$bin' $arg"); rc=$?
    printf '\n$ %s %s  -> %s\n%s\n' "$bin" "$arg" "$rc" "$(head -c 2000 <<<"$out")" >> "$log"
    ran=$((ran + 1))
    # a non-zero exit is normal (not every program knows --version); loader errors and crashes are not
    case $rc in
      124|137) slow="$bin did not finish in $((20 * SLOW)) s" ;;
      126|127|132|134|135|136|139) problem="$bin exit $rc: $(tail -1 <<<"$out")" ;;
    esac
    # "debconf: (Can't locate ...)" is debconf falling back to another frontend, not a failure
    hit=$(grep -v '^debconf: (' <<<"$out" | grep -E -m1 "$FATAL") && problem="$bin: $hit"
    [ -n "$problem" ] && break
  done

  # functional test: real use of the package, run by bash with a trace that names the failing command.
  # A "# needs: pkg..." line lists what only the test uses; it is installed after all the other checks.
  tested=""
  if [ -z "$problem" ] && [ -f "$HERE/smoke/$pkg.sh" ]; then
    for need in $(sed -n 's/^# needs: //p' "$HERE/smoke/$pkg.sh"); do
      kpkg_add "$need" || kpkg_add "--force $need" || { problem="smoke test: could not install $need"; break; }
    done
    if [ -z "$problem" ]; then
      mkdir -p "$R/tmp/smoke" && cp "$HERE/smoke/$pkg.sh" "$R/tmp/smoke.sh"
      out=$(in_root "$R" 600 "cd /tmp/smoke && TERM=xterm SHELL=/bin/bash /bin/bash -ex /tmp/smoke.sh"); rc=$?
      printf '\n$ smoke test -> %s\n%s\n' "$rc" "$out" >> "$log"
      [ $rc -eq 0 ] || problem="smoke test exit $rc: $(tail -3 <<<"$out" | tr '\n' ' ')"
      ran=$((ran + 1)); tested=", functional test passed"
    fi
  fi

  if [ -n "$problem" ]; then result "$pkg" RUN_FAIL "$(tr '\t' ' ' <<<"$problem" | cut -c1-300)$forced"
  elif [ -n "$warn" ]; then result "$pkg" REVIEW "$warn$forced"
  elif [ $ran -eq 0 ]; then result "$pkg" INSTALLED "no program to run$forced"
  elif [ -n "$slow" ]; then result "$pkg" REVIEW "$slow$forced"
  else result "$pkg" OK "$ran program(s) started$tested$forced"
  fi
done < "$LIST"
