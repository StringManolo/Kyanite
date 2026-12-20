#!/bin/sh
# Runs INSIDE an Alpine container (launched by the workflow).
# Env:    FLAVOR (lts|virt), VARIANT (vm|hardware)
#         KERNEL_ONLY=1  build only what a kernel update bundle needs (vmlinuz, initramfs, modules, kver); used by
#                        .github/workflows/build-kernel.yml, which packs them for `kpkg upgrade`
# Mounts: /out (output directory), /image (repo scripts, read-only)
set -eu

apk add --no-cache "linux-$FLAVOR" mkinitfs busybox-static kbd-bkeymaps >/dev/null
KVER=$(ls /lib/modules | head -n1)

# Custom initramfs feature with what the live ISO needs (squashfs, overlay, iso9660, vfat, cdrom...)
cat > /etc/mkinitfs/features.d/kylive.modules <<'EOF'
kernel/fs/squashfs/*
kernel/fs/overlayfs/*
kernel/fs/isofs/*
kernel/fs/fat/*
kernel/fs/efivarfs/*
kernel/fs/nls/nls_cp437.*
kernel/fs/nls/nls_iso8859-1.*
kernel/fs/nls/nls_utf8.*
kernel/drivers/block/loop.*
kernel/drivers/cdrom/*
kernel/drivers/scsi/sr_mod.*
kernel/drivers/scsi/sd_mod.*
kernel/drivers/usb/storage/*
EOF

echo 'features="base ata ide scsi usb virtio ext4 nvme"' > /tmp/disk.conf
echo 'features="base ata ide scsi usb virtio ext4 nvme kylive"' > /tmp/live.conf

# initramfs of the installed system (stock Alpine init: mounts root=UUID=...)
mkinitfs -b / -c /tmp/disk.conf -o /out/initramfs "$KVER"

# Kernel update bundle (kpkg): the same kernel, disk initramfs and modules the images ship, nothing else
if [ -n "${KERNEL_ONLY:-}" ]; then
  cp "/boot/vmlinuz-$FLAVOR" /out/vmlinuz
  mkdir -p /out/modules
  cp -a "/lib/modules/$KVER" /out/modules/
  echo "$KVER" > /out/kver
  apk list -I 2>/dev/null | awk '{print $1}' | grep -E "^(linux-$FLAVOR|mkinitfs|busybox-static)" > /out/versions.txt || true
  chmod -R a+rX /out
  ls -lh /out
  exit 0
fi

# initramfs of the live system (our own /init: finds the medium, squashfs + overlay in RAM)
cp /image/live-init /tmp/live-init
chmod 755 /tmp/live-init
mkinitfs -b / -c /tmp/live.conf -i /tmp/live-init -o /out/initramfs-live "$KVER"

cp "/boot/vmlinuz-$FLAVOR" /out/vmlinuz
mkdir -p /out/modules
cp -a "/lib/modules/$KVER" /out/modules/
echo "$KVER" > /out/kver

# Runtime helpers for the real-hardware boot path (driver coldplug + console keymaps)
mkdir -p /out/hw /out/bkeymaps
cp /bin/busybox.static /out/hw/busybox
cp -a /usr/share/bkeymaps/. /out/bkeymaps/

# Firmware: hardware variant only. Package names are tried one by one so a missing one does not break the build.
mkdir -p /out/firmware
if [ "${VARIANT:-vm}" = hardware ]; then
  FW_PKGS="linux-firmware-amdgpu linux-firmware-radeon linux-firmware-i915 linux-firmware-intel
    linux-firmware-iwlwifi linux-firmware-rtl_nic linux-firmware-rtlwifi linux-firmware-rtw88
    linux-firmware-rtw89 linux-firmware-rtl_bt linux-firmware-brcm linux-firmware-cypress
    linux-firmware-ath9k_htc linux-firmware-ath10k linux-firmware-ath11k linux-firmware-ath12k
    linux-firmware-mediatek linux-firmware-ralink linux-firmware-qca linux-firmware-bnx2
    linux-firmware-bnx2x linux-firmware-other sof-firmware wireless-regdb"
  for pkg in $FW_PKGS; do
    if apk add --no-cache "$pkg" >/dev/null 2>&1; then
      echo "firmware: installed $pkg"
    else
      echo "firmware: $pkg not available (skipped)"
    fi
  done
  if [ -z "$(ls -A /lib/firmware 2>/dev/null)" ]; then
    echo "firmware: no individual package matched, trying the full linux-firmware package"
    apk add --no-cache linux-firmware >/dev/null
  fi
  [ -n "$(ls -A /lib/firmware 2>/dev/null)" ] || { echo "ERROR: no firmware could be installed" >&2; exit 1; }
  cp -a /lib/firmware/. /out/firmware/
  du -sh /out/firmware
fi

# Wi-Fi (hardware variant only): wpa_supplicant and wpa_cli from Alpine, made relocatable.
# They are dynamic and use musl, while the rootfs uses glibc. So the binaries, the libraries they need and the
# musl dynamic linker are copied together into hw/wifi and are always started through that linker
# (see image/wifi-up). Nothing here depends on the rootfs userland.
if [ "${VARIANT:-vm}" = hardware ]; then
  apk add --no-cache wpa_supplicant >/dev/null
  W=/out/hw/wifi
  mkdir -p "$W/bin" "$W/lib"
  for t in wpa_supplicant wpa_cli; do
    p=$(command -v "$t") || { echo "ERROR: $t was not found after installing wpa_supplicant" >&2; exit 1; }
    cp -L "$p" "$W/bin/$t"
    # ldd lines look like "libnl-3.so.200 => /usr/lib/libnl-3.so.200 (0x...)": copy each library under its soname
    ldd "$p" | awk '/=>/ && $3 ~ /^\// && $1 !~ /^libc\.musl/ {print $1, $3}' | while read -r so path; do
      cp -L "$path" "$W/lib/$so"
    done
  done
  cp -L /lib/ld-musl-x86_64.so.1 "$W/lib/ld-musl-x86_64.so.1"

  # Strict check: run both programs inside a chroot that has ONLY the copied files, so a library that was not
  # copied cannot be found by accident in the container.
  CHK=/tmp/wifi-check
  rm -rf "$CHK"; mkdir -p "$CHK/wifi"
  cp -a "$W/." "$CHK/wifi/"
  for t in wpa_supplicant wpa_cli; do
    if ! chroot "$CHK" /wifi/lib/ld-musl-x86_64.so.1 --library-path /wifi/lib "/wifi/bin/$t" -v >/tmp/wifi-check.out 2>&1; then
      echo "ERROR: $t does not start from the relocated copy:" >&2
      cat /tmp/wifi-check.out >&2
      exit 1
    fi
    echo "wifi: $t -> $(head -n1 /tmp/wifi-check.out)"
  done
  rm -rf "$CHK"
  echo "wifi: libraries copied: $(ls "$W/lib" | tr '\n' ' ')"
  du -sh "$W"
  [ -e /out/firmware/regulatory.db ] || echo "wifi: warning: regulatory.db is not in the firmware (world regulatory domain only)"
fi

# Versions of what went into this build (shown in the job summary)
apk list -I 2>/dev/null | awk '{print $1}' \
  | grep -E "^(linux-$FLAVOR|mkinitfs|busybox-static|kbd-bkeymaps|linux-firmware|sof-firmware|wpa_supplicant|wireless-regdb|libnl3)" > /out/versions.txt || true

chmod -R a+rX /out
ls -lh /out
