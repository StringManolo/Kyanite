# Changelog

## rootfs

### [0.4.1] - 2026-12-07
- Fixed CWE-732: release archives stored core binaries, configuration and trust keys owned by the CI runner UID (1001) instead of root. The archive is now created with root ownership (0:0).

### [0.4.0] - 2026-12-07
- Prevented command injection through malicious Git branch names in the interactive Brush prompt.

## kpkg

### [0.3.3] - 2026-12-06
- Extend security coverture of CWE-59 for corner cases

### [0.3.2] - 2026-12-06
- Fixed CWE-829 by preventing packages from writing to the reserved `/usr/share/kpkg/hooks` directory during extraction.
- Added package archive validation to reject entries targeting reserved hook paths.

### [0.3.1] - 2026-12-06
- Fixed CWE-59 in package removal and stale-file cleanup.
- Added symlink-safe filesystem operations using directory file descriptors and O_NOFOLLOW.
