# Changelog

## rootfs

### [0.4.1] - 2026-12-07
- Fixed CWE-732: release archives stored core binaries, configuration and trust keys owned by the CI runner UID (1001) instead of root. The archive is now created with root ownership (0:0).

### [0.4.0] - 2026-12-07
- Prevented command injection through malicious Git branch names in the interactive Brush prompt.

## kpkg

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
