# x86_64 images

Kyanite also ships ready-to-use disk images for x86_64: PCs, virtual machines and Windows/Linux hosts. They are published in the GitHub release [x86_64 images for PC/Windows/Linux, QEMU, VirtualBox, VMware, etc.](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest).

For step-by-step instructions (VirtualBox, VMware, QEMU, Rufus and USB sticks), see the [installation guide](installation.md). Looking for the root filesystem archives (`aarch64` / `x86_64` / `armv7`) instead? See the [installation guide](installation.md).

> ⚠️ The installer included in the live ISO has **not been tested on real hardware yet** and can permanently delete all your files. If you do not know what you are doing, do not run it. Back up your data first.

## Which file do I need?

| I want to... | File |
|---|---|
| Try Kyanite in QEMU | `kyanite-x86_64.img` |
| Use VirtualBox | `kyanite-x86_64.vdi` |
| Use VMware | `kyanite-x86_64.vmdk` |
| Write a USB stick with Rufus, **no** firmware included | `kyanite-x86_64.img.zip` |
| Write a USB stick for a real PC, firmware **included** | `kyanite-x86_64-hw.img.zip` |
| Get the typical Linux live CD (with an installer script) | `kyanite-x86_64-hw-live.iso` |

## Two image sets

| Set | For | Kernel | Firmware | Files |
|---|---|---|---|---|
| **VM** | VirtualBox, VMware, QEMU | Alpine `lts` (or `virt`, a smaller kernel for virtual machines only) | No | `.img`, `.vdi`, `.vmdk`, live ISO |
| **Hardware** | Real PCs | Alpine `lts` | `linux-firmware` included | `-hw.img`, `-hw-live.iso` |

Both sets boot in BIOS and UEFI mode, load the drivers of the detected hardware at boot and let you pick a console keyboard layout (es, de, fr, it, gb, pt, br-abnt2) from the GRUB menu. The live ISO includes an installer.

In QEMU, use `-cpu max`: the default CPU model lacks instructions that some programs need (for example the editor).

## What you will see

This is how Kyanite starts in QEMU: the GRUB menu, then the system.

<img width="720" height="391" alt="Kyanite GRUB menu in QEMU" src="https://github.com/user-attachments/assets/032289ef-c50f-4e2f-b491-79b66ea7fecb" />

<img width="720" height="395" alt="Kyanite booting in QEMU" src="https://github.com/user-attachments/assets/5f5197f0-e16f-4dba-b45b-0e99b841d2ba" />

## Why are the Rufus images in a zip?

The images are distributed inside a zip because they are about 90% smaller compressed: they contain a virtual disk with more than 500 MB of zeros as extra storage. Once extracted they can take up to 1.6 GB.

## Real hardware (the `hw` images)

The *hardware* image set is meant for real PCs and includes `linux-firmware`.

| File | What it is |
|---|---|
| `kyanite-x86_64-hw-live.iso` | Live system with an installer. Write it to a USB stick with Rufus in "DD Image" mode (or balenaEtcher / `dd`). Boot the PC from it in UEFI or BIOS mode. |
| `kyanite-x86_64-hw.img` | The same system already installed on a disk image. Write it to a USB stick with Rufus in "DD Image" mode, or use it as a virtual disk. |

### Before you boot

- **Secure Boot must be disabled** (the bootloader and the kernel are not signed).
- If the NVMe/SATA disk is not visible, switch the SATA mode from RAID/Intel RST to AHCI in the firmware setup.
- Keyboard layout: the GRUB menu has a "keyboard layout" submenu (es, de, fr, it, gb, pt, br-abnt2).

### Installing from the live system

Run `/usr/local/sbin/kyanite-install`. It offers three options:

1. **Erase the whole disk** and install Kyanite (BIOS and UEFI).
2. **Install alongside the existing system.** This keeps Windows and your data. It needs 2 GiB of free space:
   - Shrink the Windows partition from Windows first (Disk Management).
   - If the disk is encrypted with BitLocker, suspend it first.
   - Kyanite gets its own partition and the GRUB menu gets a "Windows" entry. You can also choose Windows or Kyanite from the firmware boot menu.
   - **UEFI + GPT disk:** reuses the existing EFI System Partition. Boot the live system in UEFI mode.
   - **BIOS + MBR disk:** needs a free primary partition slot and 1 MiB free before the first partition. GRUB goes to the MBR and chainloads Windows. Boot the live system in BIOS mode.
3. **Manual.** You partition the disks yourself with `cfdisk`, then choose the system partition (formatted as ext4) and, on UEFI, the EFI System Partition (reused). On BIOS with a GPT disk, create a 1 MiB "BIOS boot" partition first.

Swap and extra mount points are not offered yet: Kyanite's init does not read `/etc/fstab`.

### Network

Wired Ethernet is configured automatically with DHCP at boot (address, route and DNS).

| Command | What it does |
|---|---|
| `kyanite-net` | Try again, for example after plugging in a USB network adapter |
| `kyanite-net status` | Show addresses, default route and DNS servers |

The kernel option `kyanite.net=off` disables the automatic setup.

### Known issue: DNS

There is currently a DNS bug in the bootable images (the root filesystem archives are not affected). If names do not resolve (for example, `kpkg update` fails with `Dns Failed`), set a DNS server by hand:

```sh
echo 'nameserver 1.1.1.1' > /etc/resolv.conf
```

Use any DNS server you prefer. The network scripts rewrite this file, so you may need to repeat this.

### Wi-Fi

Only in the hardware images (they include the firmware and the Wi-Fi tools). At boot, Kyanite connects by itself to a network you saved before, without delaying the boot.

| Command | What it does |
|---|---|
| `kyanite-wifi scan` | List the networks in range |
| `kyanite-wifi connect SSID` | Connect and remember the network. It asks for the password if the network needs one (`--open` forces an open network). Passwords are not accepted as arguments |
| `kyanite-wifi list` / `kyanite-wifi forget SSID` | Show the saved networks / forget one |
| `kyanite-wifi status` | Connection state and addresses |
| `kyanite-wifi country ES` | Regulatory country (two letters). It decides which channels can be used: set it if your network does not show up |
| `kyanite-wifi start` / `kyanite-wifi stop` | Start or stop the connection by hand |

- Open networks and WPA2/WPA3 with a password. Networks that need a user name and certificate (802.1X) are not set up by these commands.
- Saved networks live in `/etc/kyanite/wifi.conf`, readable by root only. In the live system they are lost when it is closed; the installer keeps the ones saved during the session.
- If a cable and Wi-Fi are both connected, the cable is preferred.
- If the PC has several Wi-Fi interfaces, choose one with `-i IFACE`.
- The kernel option `kyanite.wifi=off` disables the automatic connection at boot.
- In a script, pass the password on standard input: `printf '%s\n' "$PASS" | kyanite-wifi connect SSID`.

### Updating the kernel

Installed systems and the disk image update their kernel from inside with `kpkg upgrade` (see [kpkg](kpkg.md#updating-the-kernel)). The previous kernel stays in the GRUB menu in case the new one does not boot. The live ISO is read-only: to get a newer kernel there, download a newer ISO.

### Not included

- Secure Boot support.
- Users other than `root`.
- Swap and extra mount points (init does not read `/etc/fstab`).
