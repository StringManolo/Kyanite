# Changelog

## rootfs

### [0.6.1] - 2026-12-11
- Fixed `top` and `htop`: their hooks (and the `procps` hook) now install `ncurses-term`.

### [0.6.0] - 2026-12-11
- Added hooks that restore the `uutils-extra` commands (`find`, `grep`, `sed`, `ps`, `pgrep`, `pkill`, `tar`, `dmesg`, `xxd`) when the Debian package that replaced them is removed.

## uutils-extra

### [0.2.0] - 2026-12-11
- Rewrote several tools and added `tar`, `killall`, `pidof`, `watch` and `xxd`.

## uutils-extra

### [0.5.4] - 2026-12-08
- Improved Kvi. Implemented shortcuts and improved performance in Visual mode.



## images

### [0.5.2] - 2026-12-07
- Fixed CWE-214: `kyanite-wifi connect` no longer accepts the Wi-Fi password as a command-line argument, where other local users could read it from `/proc`. The password is asked for with the hidden prompt, or read from standard input when there is no terminal. The password is sent to `wpa_cli` on standard input, not as an argument.
- Passwords that contain control characters are rejected before they reach `wpa_cli`.



## rootfs

### [0.4.1] - 2026-12-07
- Fixed CWE-732: release archives stored core binaries, configuration and trust keys owned by the CI runner UID (1001) instead of root. The archive is now created with root ownership (0:0).

### [0.4.0] - 2026-12-07
- Prevented command injection through malicious Git branch names in the interactive Brush prompt.



## kpkg

### [0.6.0] - 2026-12-20
- Added kernel updates for the bootable x86_64 images (installed systems and the disk image). `kpkg update` reports a newer Alpine kernel, `kpkg upgrade` (or `kpkg kernel upgrade`) installs it, `kpkg kernel` shows the state.
- The bundle comes from the rolling `kernel-updates` release, built daily by `build-kernel.yml`. Its manifest is signed with the release key and checked before anything is downloaded; the bundle is checked against the signed SHA256 and unpacked with the same hardened extractor as base updates. Versions never go backwards.
- The new kernel's modules go to their own `/lib/modules/<kver>` directory; the kernel it replaces is kept as `vmlinuz.old` / `initramfs.old` with a "Kyanite (previous kernel)" GRUB entry. Older installs get that entry added to their `grub.cfg` (a `.kpkg-bak` copy is kept).
- Not applied under proot, in the live ISO, with `--root`, or on aarch64.

### [0.5.3] - 2026-12-07
- Fixed CWE-667: `kpkg` no longer becomes permanently locked after a crash, `Ctrl+C`, `SIGKILL` or a power loss. The lock is now held with `flock()` on an open descriptor instead of by exclusive creation of `var/lib/kpkg/lock`, so the kernel releases it automatically when the process exits or the system reboots. The lock file itself is kept on disk and never unlinked, which also removes the race where one process could delete the lock while another held it.
- During `kpkg upgrade`, the lock descriptor is inherited by the staged `kpkg` through `KPKG_LOCK_FD`, so the lock is held for the whole `base-apply` even if the parent exits. The inherited descriptor is validated with `fcntl(F_GETFD)` before use and compared against the lock file with `fstat` (device and inode); a forged or closed `KPKG_LOCK_FD` is rejected without dereferencing an invalid descriptor.
- `base-apply` now requires the pending update marker in both the inherited-descriptor and the legacy paths.
- Existing lock files are checked for ownership and corrected to mode `0600` after the lock is acquired.

### [0.5.2] - 2026-12-07
- Fixed CWE-61 in parent directory creation: during extraction, the parent directory of an archive entry was created before it was checked to be inside the rootfs. If an existing symbolic link pointed outside the rootfs, directories could be created on the host before the operation was rejected. The parent is now checked before anything is created and again afterwards.
- Fixed CWE-61 in hard-link creation: the source of a hard link was checked only lexically, and links created earlier in the same archive could redirect it outside the rootfs. Hard-link sources are now checked when the link is created: they must be regular files that resolve inside the rootfs. The parent directory of every link destination is also checked at creation time.

### [0.5.1] - 2026-12-07
- Fixed CWE-93: symbolic link targets from package archives could contain tab or newline characters, which were written unescaped into the package database. A forged line could make a later removal delete files the package never installed. Symlink targets with control characters are now rejected during extraction.

### [0.5.0] - 2026-12-07
- Fixed CWE-61: package database files were written through a predictable `<path>.tmp` name, which followed existing symbolic links and could overwrite files outside the database. Temporary files now use unique names and are created with exclusive creation, and never follow links.
- Reserved `var/lib/kpkg` for the package database: no package archive can write to it, directly or through a link.
- Fixed a regression from 0.3.2 where `kpkg upgrade` failed when the base system archive contained `usr/share/kpkg/hooks` files. The base system update is now exempt from the package path restrictions. Package archives are still restricted.
- Added regression tests for symbolic-link handling in `write_atomic` and for the package and base path rules.

### [0.3.3] - 2026-12-06
- Extend security coverture of CWE-59 for corner cases

### [0.3.2] - 2026-12-06
- Fixed CWE-829 by preventing packages from writing to the reserved `/usr/share/kpkg/hooks` directory during extraction.
- Added package archive validation to reject entries targeting reserved hook paths.

### [0.3.1] - 2026-12-06
- Fixed CWE-59 in package removal and stale-file cleanup.
- Added symlink-safe filesystem operations using directory file descriptors and O_NOFOLLOW.
