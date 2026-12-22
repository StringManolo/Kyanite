# Architecture

Kyanite is a minimal Linux root filesystem built around a small set of Rust-based core components and a Debian-compatible package environment.

## System overview

The preinstalled Rust components are statically linked against musl:

- Kyanite init
- `kpkg`
- Brush
- uutils coreutils
- uutils-extra

The root filesystem also includes a glibc runtime for dynamically linked Debian packages.

## Startup sequence

The basic startup flow is:

1. A launcher enters the root filesystem, typically using PRoot.
2. The launcher invokes `/bin/sh`.
3. `/bin/sh` points to `/sbin/init`.
4. Kyanite init configures the terminal and, when KyaniteAuth and `/etc/shadow` are present, starts the session at `login`; the user then gets Brush as a login shell. Without them it starts Brush directly. On an interactive first start with no regular user, a first-run assistant can create one.
5. Init reaps orphaned processes and exits when the shell exits.

When `/bin/sh` is called by a program (`sh -c`, a script or piped commands) and init is not PID 1, it does not start a session: it replaces itself with Brush and passes the arguments on.

Init runs as PID 1 inside the Kyanite environment.

## Boot paths

Kyanite starts in one of two ways:

**Under a launcher (PRoot, container).** This is the sequence above. The host provides the kernel.

**From a bootable x86_64 image (virtual machine or real PC).**

1. The firmware (BIOS or UEFI) starts GRUB from the `KYBOOT` partition.
2. GRUB loads the Alpine kernel and initramfs, and mounts the `kyroot` ext4 partition as the root filesystem.
3. The kernel starts `boot-init` as PID 1. It runs `hw-setup` once (driver coldplug, wired network with DHCP, console keymap) and then replaces itself with `kyanite-init`.
4. From here the flow is the same as above.

The live ISO boots a different initramfs that finds the medium, loads the root filesystem from a squashfs and keeps changes in RAM. It also carries an installer (a small Alpine layer) that can erase a disk, install alongside Windows, or install on partitions you choose.

## Main components

| Component | Responsibility |
| --- | --- |
| `kyanite-init` | PID 1, shell startup, terminal and job control, orphan reaping |
| [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth) | Users and accounts: `login`, `su`, `sudo`, `visudo` and `passwd`. New users get their shell configuration from `/etc/skel` |
| Brush | Interactive shell |
| uutils coreutils | Common command-line utilities |
| [uutils-extra](https://github.com/StringManolo/uutils-extra) | Utilities missing from coreutils, such as `find`, `grep`, `sed`, `ps`, `tar` and `file`, in one multicall binary |
| `kpkg` | Package indexes, dependency resolution, package installation and base updates |
| glibc runtime | Runtime support for Debian packages |
| `kvi` | Lightweight vi-style editor from [uutils-extra](https://github.com/StringManolo/uutils-extra). `vi`, `vim`, `ex` and `view` point to it through `kvi-wrapper`; installing Debian's `vim` replaces them |

## musl and glibc

Kyanite uses musl for its statically linked Rust tools. This keeps the core utilities independent of the glibc runtime.

The rootfs also includes glibc so packages from Debian repositories can run. This combines a compact base with access to Debian's package ecosystem.

## Package installation

`kpkg` downloads Debian packages, verifies repository metadata and package hashes, resolves dependencies and extracts packages into the target root.

Package setup is handled through declarative Kyanite hooks. See [Package hooks](package-hooks.md).

## Base updates

Kyanite base updates are separate from ordinary Debian package upgrades. Eligible GitHub releases contain the files and manifest needed to update the base while preserving locally modified files.

See [Releases](releases.md) and [kpkg base updates](kpkg.md#updating-the-kyanite-base).

## Runtime model

Kyanite is distributed as a root filesystem, which uses the host kernel through its runtime environment, and as bootable x86_64 images, which bring their own kernel. For platform and isolation considerations, see [Known limitations](limitations.md) and [SECURITY.md](../SECURITY.md).
