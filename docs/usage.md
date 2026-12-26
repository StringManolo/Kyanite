# Usage

This guide covers the interactive shell environment included with Kyanite and the main ways to customize it.

## Starting a session

Kyanite's `/bin/sh` points to `/sbin/init`. Init configures the terminal and, when KyaniteAuth is present, starts the session at `login`. The user gets Brush as an interactive login shell.

When the shell exits, init exits and the session ends.

## Shell configuration files

| Path | Purpose |
| --- | --- |
| `/etc/profile` | Login profile; prints the MOTD and loads `~/.bashrc` |
| `/root/.bashrc` | Prompt, history settings, aliases and helper functions |
| `/etc/update-motd.d/` | Scripts that generate the message of the day |
| `/etc/motd` | Optional static text printed after the MOTD scripts |
| `/etc/kyanite/logo/` | Banners displayed by the logo MOTD script |
| `/etc/os-release` | Distribution name and build version |

New users get a copy of the default shell configuration from `/etc/skel`.

The default files are maintained in the repository's [`rootfs-overlay/`](../rootfs-overlay/) directory.

## Customize the message of the day

MOTD scripts run in filename order from `/etc/update-motd.d/`: the logo (`00-logo`), a system summary with version, kernel, uptime, memory and disk (`10-info`), and quick hints (`90-hints`).

To disable a script while keeping the file:

```sh
chmod -x /etc/update-motd.d/00-logo
```

To add a static message:

```sh
printf '%s\n' 'Welcome to Kyanite' > /etc/motd
```

To silence the MOTD for your login:

```sh
touch ~/.hushlogin
```

Colours are disabled when `NO_COLOR` is set or `TERM` is `dumb`.

MOTD scripts are executed with `/bin/brush`, so they do not need a `#!/bin/sh` shebang.

## Customize the logo

The banners are pre-coloured files named `/etc/kyanite/logo/banner-<width>.<truecolor|256>.ans`. The logo script picks the largest one that fits the terminal, up to `KYANITE_BANNER_MAX` (default 24). Terminals without 256 colours get no logo. To use your own logo, replace these files or edit `/etc/update-motd.d/00-logo`.

## Prompt and history

The prompt shows the user, host and folder, the Git branch inside a repository, and the exit code of a failed command. History is practically unlimited and is saved after every command.

## Aliases and helper commands

| Command | What it does |
| --- | --- |
| `apk`, `pkg`, `kp`, `kpk` | Same as `kpkg` |
| `apt`, `apt-get` | `kpkg` with `apt` syntax |
| `update` | `kpkg update && kpkg upgrade` |
| `ll`, `la`, `..`, `...` | Listing and folder shortcuts |
| `c`, `cl`, `clear` | Clear the screen (`cl` also lists files) |
| `q`, `quit` | Exit |
| `mkcd DIR` | Create a folder and enter it |
| `extract FILE...` | Unpack most archive formats |
| `gacp "message"` | Git add, commit and push |

See `/root/.bashrc` for the full list.

## Editors

[`kvi`](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md) is the default for `v`, `vi` and `vim`. Installing Debian's `vim` (`kpkg add vim`) replaces it, and removing `vim` brings `kvi` back.

`kvi` can complete text with AI. See [what is sent and where](../SECURITY.md#ai-completion-in-kvi).

## Missing commands

When you type a known command that is not installed, the shell tells you which package provides it, for example `kpkg add ncurses-bin`. Some helpers need such packages:

```sh
kpkg add git curl unzip
```

See the [kpkg guide](kpkg.md) for package installation and management.

## Environment

A launcher normally sets environment variables such as `HOME`, `USER`, `LOGNAME`, `TERM`, `LANG` and `PATH`. The exact values can vary depending on the terminal and host integration.
