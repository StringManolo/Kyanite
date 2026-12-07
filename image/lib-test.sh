#!/usr/bin/env bash
# QEMU test helpers with screenshots. Use with `source`.
# Everything is written to shots/<case>/ (serial.log, frame-*.png) and shots/results.tsv.
# shellcheck shell=bash

SHOTS_ROOT=${SHOTS_ROOT:-$PWD/shots}
LIMIT=${LIMIT:-150}         # maximum seconds per case
INTERVAL=${INTERVAL:-3}     # seconds between screenshots
mkdir -p "$SHOTS_ROOT"

OVMF=""
for f in /usr/share/ovmf/OVMF.fd /usr/share/OVMF/OVMF.fd; do
  if [ -f "$f" ]; then OVMF=$f; break; fi
done

# OVMF with persistent variables (pflash). Needed to test that efibootmgr really registers a UEFI boot entry:
# with `-bios OVMF.fd` the variable store is not writable, so SetVariable fails.
OVMF_CODE=""
OVMF_VARS_TEMPLATE=""
for d in /usr/share/OVMF /usr/share/ovmf; do
  for pair in "OVMF_CODE_4M.fd:OVMF_VARS_4M.fd" "OVMF_CODE.fd:OVMF_VARS.fd"; do
    c=${pair%%:*}; v=${pair##*:}
    if [ -z "$OVMF_CODE" ] && [ -f "$d/$c" ] && [ -f "$d/$v" ]; then
      OVMF_CODE=$d/$c
      OVMF_VARS_TEMPLATE=$d/$v
    fi
  done
done

# new_uefi_vars FILE -> fresh, writable copy of the OVMF variable store
new_uefi_vars() { cp "$OVMF_VARS_TEMPLATE" "$1"; }

# pflash_args VARS_FILE -> QEMU arguments for UEFI firmware with persistent variables (use instead of fw_args uefi)
pflash_args() {
  echo "-drive if=pflash,format=raw,unit=0,readonly=on,file=$OVMF_CODE -drive if=pflash,format=raw,unit=1,file=$1"
}

# remove_fallback_boot IMAGE [ESP_PARTITION_NUMBER]
# Deletes EFI/BOOT/BOOTX64.EFI from the ESP, so that only a UEFI boot entry stored in the firmware variables
# (registered by efibootmgr during the install) can boot the disk. Test-only; the installer always keeps the fallback.
remove_fallback_boot() {
  local img=$1 part=${2:-1} loop
  loop=$(sudo losetup --find --show --partscan "$img")
  sudo udevadm settle || true
  wait_node "${loop}p${part}"
  mkdir -p "$PWD/mnt/esp"
  sudo mount -o iocharset=iso8859-1 "${loop}p${part}" "$PWD/mnt/esp"
  sudo rm -f "$PWD/mnt/esp/EFI/BOOT/BOOTX64.EFI"
  sudo umount "$PWD/mnt/esp"
  sudo losetup -d "$loop"
}

enable_kvm() {
  echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' \
    | sudo tee /etc/udev/rules.d/99-kvm4all.rules >/dev/null
  sudo udevadm control --reload-rules
  sudo udevadm trigger --name-match=kvm || true
  if [ -w /dev/kvm ]; then echo "KVM available"; else echo "KVM not available: falling back to emulation (slower)"; fi
}

# fw_args bios|uefi -> QEMU arguments for the firmware
fw_args() {
  if [ "$1" = uefi ]; then echo "-bios $OVMF"; fi
  return 0
}

# wait_node DEVICE -> waits for a block device node to appear
wait_node() {
  local i
  for i in 1 2 3 4 5 6 7 8 9 10; do [ -b "$1" ] && return 0; sleep 1; done
  return 1
}

# set_serial_entry IMAGE [PARTITION_NUMBER] [GRUBENV_PATH]
# Makes the "serial console" entry the default in the image's grubenv.
# Disk image / wipe install: grubenv is in partition 2 (ESP), path boot/grub/grubenv.
# Alongside install: grubenv is in the new root partition (3), path boot/grub/grubenv.
set_serial_entry() {
  local img=$1 part=${2:-2} env=${3:-boot/grub/grubenv} loop
  loop=$(sudo losetup --find --show --partscan "$img")
  sudo udevadm settle || true
  wait_node "${loop}p${part}"
  mkdir -p "$PWD/mnt/esp"
  sudo mount "${loop}p${part}" "$PWD/mnt/esp"
  sudo grub-editenv "$PWD/mnt/esp/$env" set saved_entry=serial
  sudo umount "$PWD/mnt/esp"
  sudo losetup -d "$loop"
}

# matches LOG REGEX
# Only counts output that comes AFTER the hand-over to Kyanite, so firmware/GRUB/kernel text cannot make a
# boot look successful:
#   - disk: after "Mounting root: ok." (Alpine initramfs)
#   - live: after "KYANITE-LIVE: switch_root"
# OVMF copies the GRUB menu ("Kyanite", ...) to the serial console WITHOUT newlines, so it ends up on the
# same line as "Linux version": the text has to be cut by position, not by line.
# With EXPECT_RAW=1 (e.g. the installer, which never reaches Kyanite) it is enough that it appears after "Linux version".
# Our own marker lines (KYANITE-LIVE/INSTALL/BOOT) are ignored unless EXPECT_RAW=1.
# (grep without -q on purpose: with pipefail a grep -q that exits early causes SIGPIPE and false negatives.)
matches() {
  if [ "${EXPECT_RAW:-0}" = 1 ]; then
    LC_ALL=C awk 'f{print; next} /Linux version/{sub(/^.*Linux version/, "Linux version"); f=1; print}' "$1" \
      | grep -aiE "$2" >/dev/null
  else
    LC_ALL=C awk 'f{print; next} match($0, /Mounting root: ok\.|KYANITE-LIVE: switch_root/){f=1; print substr($0, RSTART + RLENGTH)}' "$1" \
      | grep -av 'KYANITE-\(LIVE\|INSTALL\|BOOT\)' | grep -aiE "$2" >/dev/null
  fi
}

detect_stages() {
  local log=$1 s=()
  grep -qa "Linux version" "$log" && s+=(kernel)
  grep -qaE "EXT4-fs \(.*\): mounted" "$log" && s+=(root-ext4)
  grep -qa "KYANITE-LIVE: switch_root" "$log" && s+=(live-init)
  grep -qa "KYANITE-BOOT: coldplug done" "$log" && s+=(hw-setup)
  grep -qa "KYANITE-BOOT: DHCP started" "$log" && s+=(network)
  grep -qa "KYANITE-SMOKE: start" "$log" && s+=(smoke-script)
  grep -qa "KYANITE-NETTEST: start" "$log" && s+=(nettest-script)
  grep -qa "KYANITE-INSTALL-DONE" "$log" && s+=(installer)
  local IFS=,
  echo "${s[*]:-none}"
}

record() { printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" >> "$SHOTS_ROOT/results.tsv"; }
record_skip() { record "$1" skip "$2" "-"; }

# run_vm NAME EXPECTED_REGEX WAIT_FOR_POWEROFF(0|1) [QEMU arguments...]
# Returns 0 if the serial output matches the regex.
# Optional variables: LIMIT, VM_MEM, VM_CPU (default max), VM_ACCEL (default kvm:tcg),
#                     VM_SOFT (1 = report a warning instead of a failure), EXPECT_RAW, NEED_FW (1 = fw=0 is a failure)
run_vm() {
  local name=$1 expect=$2 waitexit=$3; shift 3
  local dir="$SHOTS_ROOT/$name" log="$SHOTS_ROOT/$name/serial.log"
  local ok=0 reason="timed out" qp sp i stages
  local failre='Kernel panic|KYANITE-(LIVE|INSTALL): ERROR|KYANITE-SMOKE summary .*(net=none|kbd=none|ip=none|route=none|dns=none|kmod=none)|KYANITE-NETTEST: result FAIL|KYANITE-WIFITEST: result FAIL'
  [ "${NEED_FW:-0}" = 1 ] && failre="$failre|KYANITE-SMOKE summary .*fw=0 "
  rm -rf "$dir"; mkdir -p "$dir"; : > "$log"
  echo "::group::$name"

  qemu-system-x86_64 -machine "q35,accel=${VM_ACCEL:-kvm:tcg}" -cpu "${VM_CPU:-max}" -m "${VM_MEM:-1024}" -smp 2 \
    -display none -serial "file:$log" -qmp "unix:$dir/qmp.sock,server=on,wait=off" \
    -net none -no-reboot "$@" &
  qp=$!
  python3 image/qmp-shots.py "$dir/qmp.sock" "$dir" "$INTERVAL" &
  sp=$!

  for ((i = 0; i < LIMIT / 2; i++)); do
    sleep 2
    if matches "$log" "$expect"; then ok=1; reason="expected output found"; break; fi
    if grep -qaE "$failre" "$log"; then reason="error during boot"; break; fi
    if ! kill -0 "$qp" 2>/dev/null; then reason="QEMU exited without the expected output"; break; fi
  done
  if [ "$ok" = 1 ] && [ "$waitexit" = 1 ]; then
    for i in $(seq 1 20); do kill -0 "$qp" 2>/dev/null || break; sleep 2; done
  fi
  kill "$qp" 2>/dev/null || true; wait "$qp" 2>/dev/null || true
  kill "$sp" 2>/dev/null || true; wait "$sp" 2>/dev/null || true

  stages=$(detect_stages "$log")
  if [ "$ok" = 1 ]; then
    echo "OK   $name ($reason; stages: $stages)"
    record "$name" ok "$reason" "$stages"
  else
    local status=fail
    [ "${VM_SOFT:-0}" = 1 ] && status=warn   # informational: does not fail the verdict
    echo "${status^^} $name ($reason; stages: $stages)"
    tail -n 30 "$log" | tr -cd '\11\12\40-\176'
    record "$name" "$status" "$reason" "$stages"
  fi
  echo "::endgroup::"
  [ "$ok" = 1 ]
}

# make_smoke_image SOURCE DEST
# Copy of the disk image with /kyanite-smoke.sh in the rootfs and a GRUB entry that uses it as init.
# It checks, without going through kyanite-init, that on this VM:
#   - an editor (kvi, else vim) runs (informational)    - a network driver loads and DHCP gives address, route and DNS
#   - a USB keyboard driver gets loaded (coldplug)     - firmware files are present (hardware variant)
#   - the console keymap loads (informational)
# Only the copy is touched; the final image is unchanged.
make_smoke_image() {
  local src=$1 dst=$2 loop uuidarg
  cp --sparse=always "$src" "$dst"
  loop=$(sudo losetup --find --show --partscan "$dst")
  sudo udevadm settle || true
  wait_node "${loop}p3"
  mkdir -p "$PWD/mnt/esp" "$PWD/mnt/root"
  sudo mount "${loop}p3" "$PWD/mnt/root"
  sudo mount "${loop}p2" "$PWD/mnt/esp"

  sudo tee "$PWD/mnt/root/kyanite-smoke.sh" >/dev/null <<'EOF'
#!/bin/brush
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
echo "KYANITE-SMOKE: start"
/usr/lib/kyanite/hw/hw-setup

# Editor (informational only): kvi is Kyanite's own editor and vim may still be installed as well.
# The first one found is run with --help (never plain "vi": it could start an interactive session).
editor=none
first=
for e in kvi vim; do
  if command -v "$e" >/dev/null 2>&1; then
    "$e" --help > /tmp/kyanite-editor.txt 2>&1
    editor="$e:$?"
    read -r first < /tmp/kyanite-editor.txt
    break
  fi
done

net=none
for d in /sys/class/net/*; do
  n=${d##*/}
  [ "$n" = lo ] || [ ! -e "$d" ] || net=ok
done

kbd=none
while read -r line; do
  case "$line" in
    *"USB Keyboard"*) kbd=ok ;;
  esac
done < /proc/bus/input/devices

# DHCP: hw-setup starts udhcpc in the background, so wait for an address, then check the route and DNS
BB=/usr/lib/kyanite/hw/busybox
ipaddr=none
n=0
while [ "$n" -lt 30 ]; do
  $BB ip -4 -o addr show > /tmp/kyanite-ipaddr.txt 2>/dev/null
  while read -r line; do
    case "$line" in
      *" lo "*) ;;
      *" inet "*) ipaddr=ok ;;
    esac
  done < /tmp/kyanite-ipaddr.txt
  [ "$ipaddr" = ok ] && break
  $BB sleep 1
  n=$((n + 1))
done
route=none
$BB ip route show default > /tmp/kyanite-route.txt 2>/dev/null
read -r first_route < /tmp/kyanite-route.txt
case "$first_route" in
  default*) route=ok ;;
esac
dns=none
if [ -r /etc/resolv.conf ]; then
  while read -r line; do
    case "$line" in
      "nameserver 10.0.2.3"*) dns=ok ;;   # QEMU's DNS: only DHCP can have written it (the rootfs ships its own default)
    esac
  done < /etc/resolv.conf
fi
if [ "$ipaddr" != ok ] && [ -r /run/kyanite/net.log ]; then
  while read -r line; do echo "KYANITE-SMOKE net.log: $line"; done < /run/kyanite/net.log
fi

fw=0
for f in /lib/firmware/*; do
  [ -e "$f" ] && fw=$((fw + 1))
done

km=none
[ -r /run/kyanite/keymap ] && read -r km < /run/kyanite/keymap

# the program the kernel runs to load modules on demand must exist (hw-setup sets it; there is no /sbin/modprobe)
kmod=none
kp=""
[ -r /proc/sys/kernel/modprobe ] && read -r kp < /proc/sys/kernel/modprobe
[ -n "$kp" ] && [ -x "$kp" ] && kmod=ok

echo "KYANITE-SMOKE summary editor=$editor net=$net kbd=$kbd ip=$ipaddr route=$route dns=$dns fw=$fw keymap=$km kmod=$kmod ($first)"
read -r _
EOF
  sudo chmod 755 "$PWD/mnt/root/kyanite-smoke.sh"

  uuidarg=$(grep -o 'root=UUID=[^ ]*' "$PWD/mnt/esp/boot/grub/grub.cfg" | head -n1)
  sudo tee -a "$PWD/mnt/esp/boot/grub/grub.cfg" >/dev/null <<EOF

menuentry "Kyanite (smoke)" --id smoke {
  linux /vmlinuz $uuidarg rootfstype=ext4 rw rootflags=rw init=/kyanite-smoke.sh console=tty0 console=ttyS0,115200 kyanite.keymap=es
  initrd /initramfs
}
EOF
  sudo grub-editenv "$PWD/mnt/esp/boot/grub/grubenv" set saved_entry=smoke
  sudo umount "$PWD/mnt/esp" "$PWD/mnt/root"
  sudo losetup -d "$loop"
}

# make_fake_windows_disk IMAGE
# 8 GiB GPT disk that imitates a Windows PC: 100 MiB EFI System Partition (FAT32) with a fake
# EFI/Microsoft/Boot/bootmgfw.efi, a 1 GiB NTFS partition with a file, and the rest left free.
# Checksums of what must stay untouched are saved next to the image (IMAGE.sha.*, IMAGE.pt0).
make_fake_windows_disk() {
  local img=$1 loop
  rm -f "$img" "$img".sha.* "$img".pt0
  truncate -s 8G "$img"
  sgdisk -o "$img" >/dev/null
  sgdisk -n 1:2048:+100M -t 1:ef00 -c 1:"EFI system partition" "$img" >/dev/null
  sgdisk -n 2:0:+1G -t 2:0700 -c 2:"Basic data partition" "$img" >/dev/null
  loop=$(sudo losetup --find --show --partscan "$img")
  sudo udevadm settle || true
  wait_node "${loop}p2"
  sudo mkfs.vfat -F 32 -n SYSTEM "${loop}p1" >/dev/null
  sudo mkfs.ntfs -Q -L Windows "${loop}p2" >/dev/null 2>&1

  mkdir -p "$PWD/mnt/esp" "$PWD/mnt/ntfs"
  sudo mount "${loop}p1" "$PWD/mnt/esp"
  sudo mkdir -p "$PWD/mnt/esp/EFI/Microsoft/Boot"
  head -c 65536 /dev/urandom | sudo tee "$PWD/mnt/esp/EFI/Microsoft/Boot/bootmgfw.efi" >/dev/null
  sudo sha256sum "$PWD/mnt/esp/EFI/Microsoft/Boot/bootmgfw.efi" | cut -d' ' -f1 > "$img.sha.bootmgfw"
  sudo umount "$PWD/mnt/esp"

  sudo mount -t ntfs3 "${loop}p2" "$PWD/mnt/ntfs" 2>/dev/null || sudo mount -t ntfs-3g "${loop}p2" "$PWD/mnt/ntfs"
  echo "fake windows data" | sudo tee "$PWD/mnt/ntfs/pagefile.sys" >/dev/null
  sudo umount "$PWD/mnt/ntfs"

  sudo dd if="${loop}p2" bs=1M status=none | sha256sum | cut -d' ' -f1 > "$img.sha.ntfs"
  sgdisk -p "$img" | awk '$1 ~ /^[0-9]+$/' > "$img.pt0"
  sudo losetup -d "$loop"
}

# verify_alongside IMAGE
# Checks, after an "alongside" install, that Windows' data is untouched and Kyanite is in place.
# Records one result line ("alongside-verify").
verify_alongside() {
  local img=$1 loop ok=1 details="" new
  loop=$(sudo losetup --find --show --partscan "$img")
  sudo udevadm settle || true
  wait_node "${loop}p3"
  mkdir -p "$PWD/mnt/esp" "$PWD/mnt/root"

  new=$(sudo dd if="${loop}p2" bs=1M status=none | sha256sum | cut -d' ' -f1)
  if [ "$new" = "$(cat "$img.sha.ntfs")" ]; then details="$details ntfs-intact"; else details="$details NTFS-CHANGED"; ok=0; fi

  if [ "$(sgdisk -p "$img" | awk '$1 ~ /^[0-9]+$/' | head -n 2)" = "$(head -n 2 "$img.pt0")" ]; then
    details="$details windows-partitions-unchanged"
  else
    details="$details PARTITIONS-CHANGED"; ok=0
  fi

  sudo mount -o ro "${loop}p1" "$PWD/mnt/esp"
  new=$(sudo sha256sum "$PWD/mnt/esp/EFI/Microsoft/Boot/bootmgfw.efi" | cut -d' ' -f1)
  if [ "$new" = "$(cat "$img.sha.bootmgfw")" ]; then details="$details bootmgfw-intact"; else details="$details BOOTMGFW-CHANGED"; ok=0; fi
  if sudo test -f "$PWD/mnt/esp/EFI/Kyanite/grubx64.efi"; then details="$details esp-has-kyanite"; else details="$details NO-EFI/Kyanite"; ok=0; fi
  if sudo test -f "$PWD/mnt/esp/EFI/BOOT/BOOTX64.EFI"; then details="$details fallback-present"; else details="$details NO-FALLBACK"; ok=0; fi
  sudo umount "$PWD/mnt/esp"

  sudo mount -o ro "${loop}p3" "$PWD/mnt/root"
  if sudo test -f "$PWD/mnt/root/boot/vmlinuz" && sudo test -f "$PWD/mnt/root/boot/initramfs"; then
    details="$details kernel-in-root"; else details="$details NO-KERNEL-IN-ROOT"; ok=0
  fi
  if sudo grep -q 'menuentry "Windows"' "$PWD/mnt/root/boot/grub/grub.cfg"; then
    details="$details grub-has-windows-entry"; else details="$details NO-WINDOWS-ENTRY"; ok=0
  fi
  sudo umount "$PWD/mnt/root"
  sudo losetup -d "$loop"

  if [ "$ok" = 1 ]; then
    echo "OK   alongside-verify ($details)"
    record alongside-verify ok "Windows data untouched, Kyanite installed alongside" "$details"
  else
    echo "FAIL alongside-verify ($details)"
    record alongside-verify fail "alongside install checks failed" "$details"
  fi
  [ "$ok" = 1 ]
}

# ---------------------------------------------------------------------------------------------------
# Installer test fixtures. Each make_* builds a disk image in the state a user would start from, and
# each verify_* checks the result after an unattended install and records one line in results.tsv.
# ---------------------------------------------------------------------------------------------------

# Prints the partition entries of an image without the device name (so they can be compared)
mbr_entries_of() { sfdisk -d "$1" 2>/dev/null | grep ' : start=' | sed 's/^[^ ]* //'; }

sha_part()  { sudo dd if="$1" bs=1M status=none | sha256sum | cut -d' ' -f1; }

# make_fake_windows_mbr_disk IMAGE
# 8 GiB MBR disk that imitates a legacy-BIOS Windows PC: 100 MiB "System Reserved" NTFS partition (active,
# with a fake /bootmgr) and a 1 GiB NTFS partition; the rest is free.
make_fake_windows_mbr_disk() {
  local img=$1 loop
  rm -f "$img" "$img".sha.* "$img".pt0
  truncate -s 8G "$img"
  sfdisk -q "$img" <<'EOF'
label: dos
unit: sectors

start=2048, size=204800, type=7, bootable
start=206848, size=2097152, type=7
EOF
  loop=$(sudo losetup --find --show --partscan "$img")
  sudo udevadm settle || true
  wait_node "${loop}p2"
  sudo mkfs.ntfs -Q -L "System Reserved" "${loop}p1" >/dev/null 2>&1
  sudo mkfs.ntfs -Q -L Windows "${loop}p2" >/dev/null 2>&1
  mkdir -p "$PWD/mnt/ntfs"
  sudo mount -t ntfs3 "${loop}p1" "$PWD/mnt/ntfs" 2>/dev/null || sudo mount -t ntfs-3g "${loop}p1" "$PWD/mnt/ntfs"
  head -c 65536 /dev/urandom | sudo tee "$PWD/mnt/ntfs/bootmgr" >/dev/null
  sudo umount "$PWD/mnt/ntfs"
  sudo mount -t ntfs3 "${loop}p2" "$PWD/mnt/ntfs" 2>/dev/null || sudo mount -t ntfs-3g "${loop}p2" "$PWD/mnt/ntfs"
  echo "fake windows data" | sudo tee "$PWD/mnt/ntfs/pagefile.sys" >/dev/null
  sudo umount "$PWD/mnt/ntfs"
  sha_part "${loop}p1" > "$img.sha.p1"
  sha_part "${loop}p2" > "$img.sha.p2"
  mbr_entries_of "$img" > "$img.pt0"
  sudo losetup -d "$loop"
}

# verify_alongside_bios IMAGE  (records "alongside-bios-verify")
verify_alongside_bios() {
  local img=$1 loop ok=1 details="" cur
  loop=$(sudo losetup --find --show --partscan "$img")
  sudo udevadm settle || true
  wait_node "${loop}p3"
  mkdir -p "$PWD/mnt/root"

  if [ "$(sha_part "${loop}p1")" = "$(cat "$img.sha.p1")" ]; then details="$details system-reserved-intact"; else details="$details SYSTEM-RESERVED-CHANGED"; ok=0; fi
  if [ "$(sha_part "${loop}p2")" = "$(cat "$img.sha.p2")" ]; then details="$details windows-intact"; else details="$details WINDOWS-CHANGED"; ok=0; fi
  cur=$(mbr_entries_of "$img" | head -n 2)
  if [ "$cur" = "$(head -n 2 "$img.pt0")" ]; then details="$details entries-unchanged"; else details="$details ENTRIES-CHANGED"; ok=0; fi
  if mbr_entries_of "$img" | grep 'type=83' >/dev/null; then details="$details linux-partition"; else details="$details NO-LINUX-PARTITION"; ok=0; fi
  if sudo dd if="$img" bs=512 count=1 status=none | grep -a GRUB >/dev/null; then details="$details grub-in-mbr"; else details="$details NO-GRUB-IN-MBR"; ok=0; fi

  sudo mount -o ro "${loop}p3" "$PWD/mnt/root"
  if sudo test -f "$PWD/mnt/root/boot/vmlinuz" && sudo test -f "$PWD/mnt/root/boot/initramfs"; then
    details="$details kernel-in-root"; else details="$details NO-KERNEL-IN-ROOT"; ok=0
  fi
  if sudo grep 'menuentry "Windows"' "$PWD/mnt/root/boot/grub/grub.cfg" >/dev/null \
     && sudo grep '/bootmgr' "$PWD/mnt/root/boot/grub/grub.cfg" >/dev/null; then
    details="$details windows-entry"; else details="$details NO-WINDOWS-ENTRY"; ok=0
  fi
  sudo umount "$PWD/mnt/root"
  sudo losetup -d "$loop"

  if [ "$ok" = 1 ]; then
    echo "OK   alongside-bios-verify ($details)"
    record alongside-bios-verify ok "Windows (BIOS/MBR) data untouched, Kyanite installed alongside" "$details"
  else
    echo "FAIL alongside-bios-verify ($details)"
    record alongside-bios-verify fail "BIOS alongside install checks failed" "$details"
  fi
  [ "$ok" = 1 ]
}

# make_manual_uefi_disk IMAGE
# GPT disk with an existing EFI System Partition (holding a marker file that must survive) and an empty
# 3 GiB partition for the system. Used with: --mode manual --root /dev/sda2 --esp /dev/sda1
make_manual_uefi_disk() {
  local img=$1 loop
  rm -f "$img" "$img".sha.*
  truncate -s 8G "$img"
  sgdisk -o "$img" >/dev/null
  sgdisk -n 1:2048:+100M -t 1:ef00 -c 1:"EFI system partition" "$img" >/dev/null
  sgdisk -n 2:0:+3G -t 2:8300 -c 2:"root" "$img" >/dev/null
  loop=$(sudo losetup --find --show --partscan "$img")
  sudo udevadm settle || true
  wait_node "${loop}p2"
  sudo mkfs.vfat -F 32 -n SYSTEM "${loop}p1" >/dev/null
  mkdir -p "$PWD/mnt/esp"
  sudo mount "${loop}p1" "$PWD/mnt/esp"
  sudo mkdir -p "$PWD/mnt/esp/EFI/Marker"
  echo "keep me" | sudo tee "$PWD/mnt/esp/EFI/Marker/keep.txt" >/dev/null
  sudo sha256sum "$PWD/mnt/esp/EFI/Marker/keep.txt" | cut -d' ' -f1 > "$img.sha.marker"
  sudo umount "$PWD/mnt/esp"
  sudo losetup -d "$loop"
}

# verify_manual_uefi IMAGE  (records "manual-uefi-verify")
verify_manual_uefi() {
  local img=$1 loop ok=1 details="" new
  loop=$(sudo losetup --find --show --partscan "$img")
  sudo udevadm settle || true
  wait_node "${loop}p2"
  mkdir -p "$PWD/mnt/esp" "$PWD/mnt/root"

  sudo mount -o ro "${loop}p1" "$PWD/mnt/esp"
  new=$(sudo sha256sum "$PWD/mnt/esp/EFI/Marker/keep.txt" | cut -d' ' -f1)
  if [ "$new" = "$(cat "$img.sha.marker")" ]; then details="$details esp-marker-intact"; else details="$details ESP-MARKER-CHANGED"; ok=0; fi
  if sudo test -f "$PWD/mnt/esp/EFI/Kyanite/grubx64.efi"; then details="$details esp-has-kyanite"; else details="$details NO-EFI/Kyanite"; ok=0; fi
  sudo umount "$PWD/mnt/esp"

  sudo mount -o ro "${loop}p2" "$PWD/mnt/root"
  if sudo test -f "$PWD/mnt/root/boot/vmlinuz" && sudo test -f "$PWD/mnt/root/boot/grub/grub.cfg"; then
    details="$details kernel-and-grubcfg-in-root"; else details="$details NO-KERNEL-IN-ROOT"; ok=0
  fi
  sudo umount "$PWD/mnt/root"
  sudo losetup -d "$loop"

  if [ "$ok" = 1 ]; then
    echo "OK   manual-uefi-verify ($details)"
    record manual-uefi-verify ok "manual install: chosen partitions used, existing ESP content kept" "$details"
  else
    echo "FAIL manual-uefi-verify ($details)"
    record manual-uefi-verify fail "manual UEFI install checks failed" "$details"
  fi
  [ "$ok" = 1 ]
}

# make_manual_bios_disk IMAGE
# MBR disk with a single empty 3 GiB Linux partition (and free space). Used with: --mode manual --root /dev/sda1
make_manual_bios_disk() {
  local img=$1
  rm -f "$img" "$img".sha.*
  truncate -s 8G "$img"
  sfdisk -q "$img" <<'EOF'
label: dos
unit: sectors

start=2048, size=6291456, type=83
EOF
}

# verify_manual_bios IMAGE  (records "manual-bios-verify")
verify_manual_bios() {
  local img=$1 loop ok=1 details=""
  loop=$(sudo losetup --find --show --partscan "$img")
  sudo udevadm settle || true
  wait_node "${loop}p1"
  mkdir -p "$PWD/mnt/root"
  if sudo dd if="$img" bs=512 count=1 status=none | grep -a GRUB >/dev/null; then details="$details grub-in-mbr"; else details="$details NO-GRUB-IN-MBR"; ok=0; fi
  sudo mount -o ro "${loop}p1" "$PWD/mnt/root"
  if sudo test -f "$PWD/mnt/root/boot/vmlinuz" && sudo test -f "$PWD/mnt/root/boot/grub/grub.cfg"; then
    details="$details kernel-and-grubcfg-in-root"; else details="$details NO-KERNEL-IN-ROOT"; ok=0
  fi
  sudo umount "$PWD/mnt/root"
  sudo losetup -d "$loop"

  if [ "$ok" = 1 ]; then
    echo "OK   manual-bios-verify ($details)"
    record manual-bios-verify ok "manual install on a BIOS/MBR disk: GRUB in the MBR, system on the chosen partition" "$details"
  else
    echo "FAIL manual-bios-verify ($details)"
    record manual-bios-verify fail "manual BIOS install checks failed" "$details"
  fi
  [ "$ok" = 1 ]
}

# make_nettest_image SOURCE DESTINATION
# Copy of the disk image with /kyanite-nettest.sh in the rootfs and a GRUB entry that uses it as init.
# End-to-end internet check, the same thing a user would type:
#     kpkg update && kpkg add curl && curl https://example.com
# It passes when the page contains <title>Example Domain</title>. Right before that check it runs
# `curl -vvvv`, whose very verbose output (DNS, TCP, TLS) shows why when something fails. On any failure it
# also prints diagnostics (date, route, resolv.conf, nslookup, plain-HTTP wget, last lines of the verbose curl).
# Each kpkg step is retried 3 times, so one hiccup of the network does not fail the run.
make_nettest_image() {
  local src=$1 dst=$2 loop uuidarg
  cp --sparse=always "$src" "$dst"
  loop=$(sudo losetup --find --show --partscan "$dst")
  sudo udevadm settle || true
  wait_node "${loop}p3"
  mkdir -p "$PWD/mnt/esp" "$PWD/mnt/root"
  sudo mount "${loop}p3" "$PWD/mnt/root"
  sudo mount "${loop}p2" "$PWD/mnt/esp"

  sudo tee "$PWD/mnt/root/kyanite-nettest.sh" >/dev/null <<'EOF'
#!/bin/brush
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export HOME=/root USER=root LOGNAME=root
BB=/usr/lib/kyanite/hw/busybox
echo "KYANITE-NETTEST: start"
/usr/lib/kyanite/hw/hw-setup

finish() {   # finish OK|FAIL "detail": print the verdict and stay alive so the test can read it
  echo "KYANITE-NETTEST: result $1 $2"
  while true; do $BB sleep 60; done
}

diagnostics() {
  echo "KYANITE-NETTEST: ---- diagnostics ----"
  $BB date
  $BB ip -4 addr show
  $BB ip route
  $BB cat /etc/resolv.conf
  [ -r /run/kyanite/net.log ] && $BB cat /run/kyanite/net.log
  echo "KYANITE-NETTEST: nslookup example.com"
  $BB nslookup example.com 2>&1
  echo "KYANITE-NETTEST: plain HTTP with busybox wget"
  $BB wget -T 10 -S -O /dev/null http://example.com 2>&1
  if [ -r /tmp/curl-verbose.out ]; then
    echo "KYANITE-NETTEST: ---- last lines of curl -vvvv ----"
    $BB tail -n 30 /tmp/curl-verbose.out
  fi
}

retry() {   # retry "name" command...  (3 attempts)
  name=$1; shift
  t=1
  while [ "$t" -le 3 ]; do
    echo "KYANITE-NETTEST: $name (attempt $t)"
    "$@" && return 0
    rc=$?
    echo "KYANITE-NETTEST: $name failed, exit code $rc"
    $BB sleep 5
    t=$((t + 1))
  done
  return 1
}

# 1) DHCP: wait for an address (hw-setup starts udhcpc in the background)
ipaddr=none
n=0
while [ "$n" -lt 40 ]; do
  $BB ip -4 -o addr show > /tmp/kyanite-ipaddr.txt 2>/dev/null
  while read -r line; do
    case "$line" in
      *" lo "*) ;;
      *" inet "*) ipaddr=ok ;;
    esac
  done < /tmp/kyanite-ipaddr.txt
  [ "$ipaddr" = ok ] && break
  $BB sleep 1
  n=$((n + 1))
done
echo "KYANITE-NETTEST: dhcp ip=$ipaddr"
if [ "$ipaddr" != ok ]; then
  diagnostics
  finish FAIL "step=dhcp"
fi

# 2) kpkg update && kpkg add curl
if ! command -v kpkg >/dev/null 2>&1; then
  diagnostics
  finish FAIL "step=kpkg-not-found"
fi
if ! retry "kpkg update" kpkg update; then
  diagnostics
  finish FAIL "step=kpkg-update"
fi
if ! retry "kpkg add curl" kpkg add curl; then
  diagnostics
  finish FAIL "step=kpkg-add-curl"
fi
if ! command -v curl >/dev/null 2>&1; then
  diagnostics
  finish FAIL "step=curl-not-installed"
fi

# 3) very verbose curl first, so that a failure of the real check below can be explained
echo "KYANITE-NETTEST: ---- curl -vvvv https://example.com ----"
curl -m 60 -vvvv https://example.com > /tmp/curl-verbose.out 2>&1
echo "KYANITE-NETTEST: curl -vvvv exit code $?"
$BB cat /tmp/curl-verbose.out

# 4) the real check: the page must contain the title
echo "KYANITE-NETTEST: ---- final check ----"
curl -m 60 -s https://example.com > /tmp/example.html
crc=$?
if $BB grep -F '<title>Example Domain</title>' /tmp/example.html > /dev/null; then
  finish OK "curl_exit=$crc"
fi
diagnostics
finish FAIL "step=https-fetch curl_exit=$crc"
EOF
  sudo chmod 755 "$PWD/mnt/root/kyanite-nettest.sh"

  uuidarg=$(grep -o 'root=UUID=[^ ]*' "$PWD/mnt/esp/boot/grub/grub.cfg" | head -n1)
  sudo tee -a "$PWD/mnt/esp/boot/grub/grub.cfg" >/dev/null <<EOF

menuentry "Kyanite (nettest)" --id nettest {
  linux /vmlinuz $uuidarg rootfstype=ext4 rw rootflags=rw init=/kyanite-nettest.sh console=tty0 console=ttyS0,115200
  initrd /initramfs
}
EOF
  sudo grub-editenv "$PWD/mnt/esp/boot/grub/grubenv" set saved_entry=nettest
  sudo umount "$PWD/mnt/esp" "$PWD/mnt/root"
  sudo losetup -d "$loop"
}

# make_wifitest_image SOURCE DEST
# Copy of the (hardware) disk image whose init runs a Wi-Fi test with no real radio. The kernel module
# mac80211_hwsim creates two virtual radios: wlan1 becomes an access point (a second wpa_supplicant in AP mode
# with a DHCP server of busybox), and the Kyanite tools connect wlan0 to it:
#   - kyanite-wifi connect: associates (WPA2) and gets an address and a route by DHCP
#   - kyanite-wifi stop, then "wifi-up autostart" (what hw-setup runs at boot): it reconnects by itself
#     from the saved network
# It prints "KYANITE-WIFITEST: result OK|FAIL|SKIP ...". SKIP means the kernel or the wpa_supplicant build
# cannot do the test (no mac80211_hwsim, no access point mode), not that the Wi-Fi support is broken.
make_wifitest_image() {
  local src=$1 dst=$2 loop uuidarg
  cp --sparse=always "$src" "$dst"
  loop=$(sudo losetup --find --show --partscan "$dst")
  sudo udevadm settle || true
  wait_node "${loop}p3"
  mkdir -p "$PWD/mnt/esp" "$PWD/mnt/root"
  sudo mount "${loop}p3" "$PWD/mnt/root"
  sudo mount "${loop}p2" "$PWD/mnt/esp"

  sudo tee "$PWD/mnt/root/kyanite-wifitest.sh" >/dev/null <<'EOF'
#!/bin/brush
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export HOME=/root USER=root LOGNAME=root
BB=/usr/lib/kyanite/hw/busybox
W=/usr/lib/kyanite/hw/wifi
LD="$W/lib/ld-musl-x86_64.so.1 --library-path $W/lib"
echo "KYANITE-WIFITEST: start"
$BB mkdir -p /run/kyanite /tmp

finish() {   # finish OK|FAIL|SKIP "detail": print the verdict and stay alive so the test can read it
  echo "KYANITE-WIFITEST: result $1 $2"
  while true; do $BB sleep 60; done
}

diagnostics() {
  echo "KYANITE-WIFITEST: ---- diagnostics ----"
  $BB ip addr
  $BB ip route
  for f in /run/kyanite/wifi.log /run/kyanite/wpa_supplicant.log /run/kyanite/ap.log /run/kyanite/net.log /etc/kyanite/wifi.conf; do
    if [ -r "$f" ]; then
      echo "KYANITE-WIFITEST: == $f"
      $BB tail -n 25 "$f"
    fi
  done
  $BB dmesg | $BB tail -n 25
  echo "KYANITE-WIFITEST: == kernel module helper: $($BB cat /proc/sys/kernel/modprobe)"
  echo "KYANITE-WIFITEST: == crypto modules (WPA2 needs ccm(aes)): loaded / present in the image"
  $BB lsmod | $BB grep -E 'ccm|aes|ctr|cmac|gcm' | $BB head -n 12
  $BB find /lib/modules \( -name 'ccm.ko*' -o -name 'aes_generic.ko*' -o -name 'ctr.ko*' -o -name 'cmac.ko*' \) | $BB head -n 8
  echo "KYANITE-WIFITEST: == options of wpa_cli in this image (the scripts use -p -i -a -B -P)"
  $LD $W/bin/wpa_cli -h 2>&1 | $BB head -n 24
}

# has_addr: 0 if wlan0 has an address of the test network
has_addr() {
  $BB ip -4 -o addr show dev wlan0 > /tmp/wifitest-ip.txt 2>/dev/null
  while read -r line; do
    case "$line" in
      *" inet 192.168.77."*) return 0 ;;
    esac
  done < /tmp/wifitest-ip.txt
  return 1
}

# associated: 0 if wlan0 is connected to the test access point
associated() {
  $LD $W/bin/wpa_cli -p /run/kyanite/wpa -i wlan0 status > /tmp/wifitest-st.txt 2>&1
  while read -r line; do
    case "$line" in
      wpa_state=COMPLETED) return 0 ;;
    esac
  done < /tmp/wifitest-st.txt
  return 1
}

# dhcp_client_started: 0 if wifi-event started udhcpc on wlan0 (its pid file exists and the process is alive)
dhcp_client_started() {
  [ -r /run/kyanite/udhcpc.wlan0.pid ] || return 1
  p=""
  read -r p < /run/kyanite/udhcpc.wlan0.pid
  [ -n "$p" ] && [ -d "/proc/$p" ]
}

wait_for() {   # wait_for SECONDS command...
  limit=$1; shift
  n=0
  while [ "$n" -lt "$limit" ]; do
    "$@" && return 0
    $BB sleep 1
    n=$((n + 1))
  done
  return 1
}

if [ ! -x "$W/bin/wpa_supplicant" ]; then
  finish FAIL "this image has no Wi-Fi tools"
fi

# what hw-setup does at boot: the kernel loads modules on demand (the crypto algorithms of WPA2 are modules)
echo /usr/lib/kyanite/hw/modprobe > /proc/sys/kernel/modprobe

# 1) two virtual radios
$BB modprobe mac80211_hwsim radios=2 > /tmp/hwsim.out 2>&1
if [ $? != 0 ]; then
  $BB cat /tmp/hwsim.out
  echo "KYANITE-WIFITEST: kernel $($BB uname -r); Wi-Fi modules found in the image:"
  $BB find /lib/modules \( -name 'mac80211_hwsim*' -o -name 'cfg80211*' -o -name 'mac80211.ko*' \) | $BB head -n 10
  finish SKIP "mac80211_hwsim is not available in this kernel"
fi
radios_ready() { [ -d /sys/class/net/wlan0/phy80211 ] && [ -d /sys/class/net/wlan1/phy80211 ]; }
if ! wait_for 20 radios_ready; then
  diagnostics
  finish FAIL "the virtual radios did not appear"
fi

# 2) wlan1 is an access point (WPA2-PSK) with a DHCP server
$BB mkdir -p /run/kyanite/ap
cat > /run/kyanite/ap.conf <<'AP'
ctrl_interface=/run/kyanite/ap
network={
  ssid="KyaniteTest"
  mode=2
  frequency=2437
  key_mgmt=WPA-PSK
  proto=RSN
  pairwise=CCMP
  psk="kyanite-test-pass"
}
AP
$BB ip link set dev wlan1 up
# wpa_supplicant needs PF_PACKET sockets (a module in Alpine kernels). This test does not run hw-setup, which loads it.
$BB modprobe af_packet
# the wpa_supplicant of Alpine has no -f (log file) option: it runs in the background and its messages go to the log
$LD $W/bin/wpa_supplicant -i wlan1 -D nl80211 -c /run/kyanite/ap.conf < /dev/null > /run/kyanite/ap.log 2>&1 &
ap_enabled() { $BB grep -q AP-ENABLED /run/kyanite/ap.log 2>/dev/null; }
if ! wait_for 15 ap_enabled; then
  diagnostics
  finish SKIP "the access point did not start (does this wpa_supplicant build support AP mode?)"
fi
$BB ip addr add 192.168.77.1/24 dev wlan1
cat > /run/kyanite/udhcpd.conf <<'DHCPD'
start 192.168.77.10
end 192.168.77.20
interface wlan1
option subnet 255.255.255.0
option router 192.168.77.1
option dns 192.168.77.1
lease_file /run/kyanite/udhcpd.leases
pidfile /run/kyanite/udhcpd.pid
DHCPD
: > /run/kyanite/udhcpd.leases
# The static busybox of Alpine has no udhcpd. The workflow adds busybox-extras (Alpine, dynamic musl) to this test
# image only; it is run through the musl linker of the Wi-Fi layer. Without it, only the DHCP client is checked.
dhcpd=no
if [ -x /usr/lib/kyanite/hw/busybox-extras ]; then
  $LD /usr/lib/kyanite/hw/busybox-extras udhcpd /run/kyanite/udhcpd.conf && dhcpd=yes
fi
echo "KYANITE-WIFITEST: access point up, dhcp server=$dhcpd"

# 3) connect with the Kyanite command (only wlan0: wlan1 is the access point)
echo "KYANITE-WIFITEST: kyanite-wifi connect"
printf '%s\n' kyanite-test-pass | kyanite-wifi connect KyaniteTest -i wlan0
echo "KYANITE-WIFITEST: connect exit code $?"
assoc=none
associated && assoc=ok
ip=skipped; route=skipped
if [ "$dhcpd" = yes ]; then
  ip=none
  wait_for 20 has_addr && ip=ok
  route=none
  $BB ip route show default > /tmp/wifitest-rt.txt 2>/dev/null
  while read -r line; do
    case "$line" in
      *"dev wlan0"*"metric 600"*) route=ok ;;
    esac
  done < /tmp/wifitest-rt.txt
fi
dhcpc=none
wait_for 10 dhcp_client_started && dhcpc=ok
echo "KYANITE-WIFITEST: first connection assoc=$assoc dhcp-client=$dhcpc ip=$ip route=$route"

# 4) reconnection at boot: stop, then run what hw-setup runs at boot (in the foreground here)
kyanite-wifi stop -i wlan0
re=none
if ! associated; then
  /usr/lib/kyanite/hw/wifi-up autostart
  if wait_for 40 associated; then
    re=ok
    if [ "$dhcpd" = yes ]; then
      wait_for 20 has_addr || re=noip
    fi
  fi
fi
dhcpc2=none
wait_for 10 dhcp_client_started && dhcpc2=ok
echo "KYANITE-WIFITEST: after stop and autostart reconnect=$re dhcp-client=$dhcpc2"

if [ "$assoc" = ok ] && [ "$dhcpc" = ok ] && [ "$dhcpc2" = ok ] && [ "$ip" != none ] && [ "$route" != none ] && [ "$re" = ok ]; then
  finish OK "assoc=$assoc dhcp-client=$dhcpc ip=$ip route=$route reconnect=$re"
fi
diagnostics
finish FAIL "assoc=$assoc dhcp-client=$dhcpc ip=$ip route=$route reconnect=$re dhcp-client-after=$dhcpc2"
EOF
  sudo chmod 755 "$PWD/mnt/root/kyanite-wifitest.sh"
  # optional: a DHCP server (busybox-extras of Alpine) fetched by the workflow, for this test image only
  if [ -f test-extra/busybox-extras ]; then
    sudo install -m 755 test-extra/busybox-extras "$PWD/mnt/root/usr/lib/kyanite/hw/busybox-extras"
  fi

  uuidarg=$(grep -o 'root=UUID=[^ ]*' "$PWD/mnt/esp/boot/grub/grub.cfg" | head -n1)
  sudo tee -a "$PWD/mnt/esp/boot/grub/grub.cfg" >/dev/null <<EOF

menuentry "Kyanite (wifitest)" --id wifitest {
  linux /vmlinuz $uuidarg rootfstype=ext4 rw rootflags=rw init=/kyanite-wifitest.sh console=tty0 console=ttyS0,115200
  initrd /initramfs
}
EOF
  sudo grub-editenv "$PWD/mnt/esp/boot/grub/grubenv" set saved_entry=wifitest
  sudo umount "$PWD/mnt/esp" "$PWD/mnt/root"
  sudo losetup -d "$loop"
}
