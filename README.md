🇺🇸 English | [🇪🇸 Español](README.es.md) | [🇷🇺 Русский](README.ru.md) | [🇨🇳 简体中文](README.zh-CN.md)

# Kyanite

Kyanite is a lightweight Linux system written in Rust, from the init system and shell to the package manager, user accounts and everyday commands. Rust helps prevent many common memory bugs. [Run it almost anywhere](#get-kyanite), from your phone to a PC or a web browser. Use `apt` or `apk` to install any program from Debian's repositories.

![Kyanite login screen](docs/screenshot.png)
[![Build Kyanite Rootfs](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml/badge.svg)](https://github.com/StringManolo/Kyanite/actions/workflows/build-rootfs.yml)

## Why Kyanite?

- **Small rootfs:** about 11 MB to download, with glibc included for Debian packages. Ideal for older phones, rootless setups and lightweight cloud containers.
- **Safer by design:** memory-safe, verified and [audited](SECURITY.md#security-audit).
- **Multi-user:** users, groups and `sudo`, just like on any Linux system.
- **Graphical desktop:** a lightweight desktop, already included in the Android app (work in progress).
- **Familiar:** if you know Linux, you already know Kyanite.
- **More than a regular distro:** not only can it boot like any other Linux, it also runs without root, as an Android app or as an unprivileged user on another Linux system.

New to Linux? The [glossary](docs/glossary.md) explains the technical words used here.

## Get Kyanite

### In your browser

A very limited demo with a real Linux kernel running in your browser. Nothing to install, but it is only a taste of the full system.

[**Try Kyanite in your browser**](https://unkernel-kyanite.netlify.app) · [Documentation](docs/unkernel-kyanite.md)

### On Android (recommended, no root needed)

1. Download Kyanite for Android (.apk):
   - [**64-bit** (most phones)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
   - [32-bit (older phones)](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/kyanite_v7.apk)
2. Open the downloaded file and install it (Android may ask you to allow installing apps from this source).
3. Open the app and choose how to start Kyanite on the first screen.

Not sure which one you need? The [Kyanite website](https://stringmanolo.github.io/KyaniteAndroid/en/) will suggest one. See also the [Android guide](docs/android.md) and the [source code](https://github.com/StringManolo/KyaniteAndroid).

### On a PC or virtual machine

Download the [x86_64 disk images](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest) for VirtualBox, VMware or QEMU, or to boot a real PC from a USB stick. There is also a live CD with an installer. See the [installation guide](docs/installation.md#pc-or-virtual-machine).

### On Linux (no root needed)

Download the rootfs for `x86_64`, `aarch64` or `armv7` from the [Releases page](https://github.com/StringManolo/Kyanite/releases) and follow the [Linux guide](docs/installation.md#linux) to run it with PRoot. Releases are signed, and you can also use [Docker](docs/installation.md#docker). For a full boot or a virtual machine, use the [disk images](#on-a-pc-or-virtual-machine).

### In Termux

Install Kyanite with a single script, or run it with proot-distro or QEMU. See the [Termux guide](docs/installation.md#termux).

## Your first steps

Once Kyanite is running, you can try a few basic commands:

```sh
pwd        # show the folder you are in
ls         # list the files in this folder
cd /etc    # move to another folder
```

To install software, use whichever style you know:

```sh
apt update && apt install curl
# or
apk update && apk add curl
```

The [usage guide](docs/usage.md) and the [kpkg guide](docs/kpkg.md) have more examples.

## What is included?

| Component | What it does |
| --- | --- |
| Linux kernel | Included in the disk images (from Alpine); the rootfs uses your system’s kernel |
| `kyanite-init` | Starts the system and opens the shell |
| [Brush](https://github.com/reubeno/brush) | The shell: the program where you type commands |
| [uutils coreutils](https://github.com/uutils/coreutils) | Everyday commands such as `ls` and `cp`, written in Rust |
| [uutils-extra](https://github.com/StringManolo/uutils-extra) | More commands written in Rust, such as `find`, `grep`, `sed`, `ps`, `tar`, `file` and `free` |
| [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth) | Users and accounts: `login`, `su`, `sudo`, `visudo` and `passwd` |
| First-run assistant | Helps you create your first user |
| `kpkg` | The package manager: installs and removes programs from Debian |
| glibc runtime | Lets Debian programs run |
| [kvi](https://github.com/StringManolo/uutils-extra/blob/main/KVI.md) | A lightweight text editor that opens with `vi` or `vim` until you install Vim |

Want to know how the pieces fit together? Read the [architecture guide](docs/architecture.md).

## Desktop (work in progress)

[Kyanite Desktop](https://github.com/StringManolo/KyaniteDesktop) is a graphical desktop built on Openbox, with a panel and wallpaper manager written in Rust. It ships with [KyaniteAndroid](https://github.com/StringManolo/KyaniteAndroid) and will come to Kyanite itself later.

![Kyanite Desktop](docs/desktop.jpg)

Also in development:

- [Kyanite Browser](https://github.com/StringManolo/Kyanite-Browser): a web browser written in Rust (alpha).
- [Kyanite Chat](https://github.com/StringManolo/KyaniteChat): encrypted peer-to-peer chat in your browser (beta).

## Documentation

| Guide | What it covers |
| --- | --- |
| [Glossary](docs/glossary.md) | Technical words explained in plain language |
| [Android guide](docs/android.md) | Using Kyanite on your phone |
| [Installation](docs/installation.md) | Step-by-step installation on Android, PCs, virtual machines, Linux, Termux and Docker |
| [x86_64 images](docs/x86_64-images.md) | Disk images for PCs and virtual machines (QEMU, VirtualBox, VMware) |
| [Users and accounts](docs/users.md) | First run, `sudo` and login options |
| [Usage](docs/usage.md) | Shell environment and customization |
| [Package manager (`kpkg`)](docs/kpkg.md) | Commands, options and package management |
| [Package hooks](docs/package-hooks.md) | How Kyanite configures packages |
| [Architecture](docs/architecture.md) | Components and system design |
| [Browser demo](docs/unkernel-kyanite.md) | How it works and its limitations |
| [Development](docs/development.md) | Building and working on the source |
| [Releases](docs/releases.md) | Versioning and release process |
| [Known limitations](docs/limitations.md) | Current compatibility notes and technical limitations |
| [Roadmap](docs/roadmap.md) | Areas being explored and possible future improvements |

## Security

[SECURITY.md](SECURITY.md) covers the threat model, current protections, known gaps and how to report a vulnerability.

## Contributing

Found a package that doesn’t work? [Open an issue](https://github.com/StringManolo/Kyanite/issues) and it will get patched. To build Kyanite yourself, see the [development guide](docs/development.md).
