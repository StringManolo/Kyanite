# Known limitations and compatibility notes

This page collects current implementation details that may affect compatibility or expected behavior. It is intended as a technical reference.

## Runtime and platform

- Kyanite is distributed in two forms:
  - **Root filesystem archives** (`aarch64`, `x86_64`, `armv7`). They contain no kernel and run on the host kernel, typically through PRoot (Android, Termux) or a container.
  - **Bootable x86_64 images** (virtual-machine disks, a hardware disk image and live ISOs). They include a Linux kernel and initramfs taken from Alpine (`lts`, or `virt` for the VM set), plus GRUB. See [x86_64 images](x86_64-images.md).
- On the bootable images, the kernel, initramfs and kernel modules live outside the Kyanite base files. `kpkg upgrade` does not update them: a new image is needed.
- The rootfs has been tested through [DebianLiveCD4Android](https://github.com/StringManolo/DebianLiveCD4Android).
- Termux users can install through `proot-distro` (see [Installation](installation.md#termux)). udocker still needs further testing.
- On Android 8 and later, some files under `/proc` may not be readable by applications. Launchers may need to bind replacement files.

## x86_64 images

- The installer has not been tested on real hardware yet. It can erase a whole disk.
- Secure Boot is not supported: the bootloader and the kernel are not signed.
- Wired Ethernet is configured automatically (DHCP). Wi-Fi is available only in the hardware images, and 802.1X networks are not set up.
- There is currently a DNS bug in the bootable images. See [the workaround](x86_64-images.md#known-issue-dns).
- Only the `root` user exists.
- Kyanite's init does not read `/etc/fstab`, so swap and extra mount points are not available.
- The images are built from the latest published release of the root filesystem, not from the current commit.

## Package manager

- `kpkg` does not execute Debian maintainer scripts (`preinst`, `postinst`, `prerm`, `postrm`). Packages that require those actions need a Kyanite hook or manual setup.
- `Recommends` and `Suggests` are not installed automatically.
- Preinstalled base components are updated through Kyanite releases rather than ordinary package upgrades.
- The glibc runtime in the rootfs is taken from Debian stable when the rootfs is built. `kpkg` treats it as installed and does not update it, so it changes only with a new Kyanite release.

## Certificates

The native `update-ca-certificates` implementation generates `/etc/ssl/certs/ca-certificates.crt`. It does not create the `<hash>.0` links used by applications that rely on `CApath`.

## Shell and init behavior

`/bin/sh` points to the Kyanite init executable. Outside PID 1, init passes `sh -c`, scripts and piped commands directly to Brush. Brush is not identical to other shells, so scripts that depend on specific `dash` or `bash` behavior may need testing. The MOTD scripts run with `/bin/brush`.

## Security and isolation

When Kyanite runs under PRoot, it is not a virtual machine or an independent kernel security boundary: it shares the host kernel and depends on the host launcher and its configuration. The bootable x86_64 images run their own kernel, but they are not hardened or audited for hostile environments yet.

See [SECURITY.md](../SECURITY.md) for the threat model, protections and security reporting instructions.
