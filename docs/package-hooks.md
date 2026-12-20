# Package hooks

Kyanite uses declarative hooks for package setup instead of executing Debian package maintainer scripts.

Hooks describe a limited set of operations that `kpkg` can perform inside the target root filesystem. They can also add or ignore package dependencies.

## Hook locations

System-provided hooks are stored in:

```text
/usr/share/kpkg/hooks/<package>.hook
```

Local hook overrides are stored in:

```text
/etc/kpkg/hooks.d/
```
  
Global hook ignored are stored in:  
```text
/etc/kpkg/ignore-depends
```

A local hook replaces the whole system hook of the same package. Packages cannot write to either directory.

## File format

Dependency lines go first, followed by one section per stage. Each section has one action per line. Lines starting with `#` are comments.

```text
depends ncurses-term
ignore-depends debconf

[post-install]
symlink vim.basic usr/bin/vim

[post-remove]
symlink kvi-wrapper usr/bin/vim
```

The stages are `pre-install`, `post-install`, `pre-remove` and `post-remove`.

## Supported actions

The hook engine currently provides a closed set of actions:

- `mkdir`
- `symlink`
- `link-default`
- `copy-default`
- `remove`
- `chmod`
- `builtin`

| Action | Arguments |
| --- | --- |
| `mkdir` | `PATH [MODE]` |
| `symlink` | `TARGET PATH` (creates or replaces) |
| `link-default` | `TARGET PATH` (only if `PATH` does not exist) |
| `copy-default` | `SOURCE PATH` (only if `PATH` does not exist) |
| `remove` | `PATH` (never a directory) |
| `chmod` | `MODE PATH` (no setuid, setgid or sticky bits) |
| `builtin` | `update-ca-certificates` |

Paths are relative to the root filesystem.

### Variables

Action arguments can use variables, which `kpkg` expands when the action runs, according to `--arch`:

| Variable | Expands to |
| --- | --- |
| `${triplet}` | Debian multiarch triplet: `aarch64-linux-gnu` (arm64), `x86_64-linux-gnu` (amd64), `arm-linux-gnueabihf` (armhf) |

An unknown variable, or an architecture without a known triplet, makes the action fail. This lets one hook serve every architecture:

```text
[post-install]
mkdir lib/${triplet}
symlink /usr/lib/libc.so.6 lib/${triplet}/libc.so.6
```

Hooks can also add or ignore dependencies.

These actions are declarative; a hook is not an arbitrary shell script.

## Example: CA certificates

The `ca-certificates` package uses native Kyanite functionality to rebuild:

```text
/etc/ssl/certs/ca-certificates.crt
```

The `curl` hook adds a dependency on `ca-certificates`, so the certificate bundle is available when curl is installed.

## Compiling with gcc

`gcc` only *recommends* `libc6-dev`, so its hook adds it as a dependency. The `libc6-dev` hook links `/lib/<triplet>/libc.so.6` to the base glibc in `/usr/lib`, because the `libc.so` linker script shipped by `libc6-dev` refers to that multiarch path.

## Restoring base commands

Some Debian packages (`findutils`, `grep`, `sed`, `procps`, `tar`, `util-linux`, `xxd`) replace commands that Kyanite provides through `uutils-extra`. Their `post-remove` hooks restore the links when you remove the package.

## Editor commands

The `vim` hook points `vi`, `vim`, `ex` and `view` to Debian's Vim after installation, and back to `kvi` after removal.

## Re-running hooks

Run the setup hooks for installed packages with:

```sh
kpkg configure
```

To configure specific packages:

```sh
kpkg configure curl ca-certificates
```

## Developing a hook

When adding a hook, first identify the setup performed by the package's Debian maintainer scripts. Decide which parts are needed in Kyanite, then express those operations using supported hook actions or an existing native `builtin`.

A useful test cycle includes:

1. Installing the package into a clean rootfs.
2. Checking the resulting files and configuration.
3. Running `kpkg configure` again.
4. Removing the package and checking cleanup behavior.
5. Testing any dependencies introduced by the hook.

Consult the hook examples and implementation in the source tree for the exact grammar. This guide lists the action families but does not define parser syntax.
