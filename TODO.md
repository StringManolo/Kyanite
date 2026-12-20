# TODO

### Investigate
- ~~Check why x86 build is double the size of arm~~
- ~~Qemu error: tcsetpgrp(0, 166) FALLO: Not a tty (os error 25)~~
- ~~Also fix tty on qemu~~ (Error did come back, no idea why:
Working Settings:
```bash
root@kyanite:~ # stty -a
speed 8035720 baud; rows 55; columns 80; line = 0;
intr = ^C; quit = ^\; erase = ^?; kill = ^U; eof = ^D; eol = <undef>;
eol2 = <undef>; swtch = <undef>; start = ^Q; stop = ^S; susp = ^Z; rprnt = ^R;
werase = ^W; lnext = ^V; discard = ^O; min = 1; time = 0;
-parenb -parodd -cmspar cs8 -hupcl -cstopb cread -clocal -crtscts
-ignbrk -brkint -ignpar -parmrk -inpck -istrip -inlcr -igncr icrnl -ixoff
-tandem -ixon -ixany -imaxbel iutf8
opost -olcuc -ocrnl onlcr -onocr -onlret -ofdel nl0 cr0 tab0 bs0 vt0 ff0
isig icanon iexten echo echoe echok -echonl -noflsh -tostop -echoprt echoctl
echoke -flusho -extproc
```  
  
Bugged Settings:
```bash
root@kyanite:~ # stty -a
speed 38400 baud; rows 56; columns 60; line = 0;
intr = ^C; quit = ^\; erase = ^?; kill = ^U; eof = ^D;
eol = <undef>; eol2 = <undef>; swtch = <undef>; start = ^Q;
stop = ^S; susp = ^Z; rprnt = ^R; werase = ^W; lnext = ^V;
discard = ^O; min = 1; time = 0;
-parenb -parodd -cmspar cs8 hupcl -cstopb cread clocal
-crtscts
-ignbrk -brkint -ignpar -parmrk -inpck -istrip -inlcr -igncr
icrnl -ixoff -tandem ixon -ixany -imaxbel -iutf8
opost -olcuc -ocrnl onlcr -onocr -onlret -ofdel nl0 cr0 tab0
bs0 vt0 ff0
isig icanon iexten echo echoe echok -echonl -noflsh -tostop
-echoprt echoctl echoke -flusho -extproc
```

> brush --input-backend basic # This fixes the linebreak problem, but Syntax highlight is lost. Check the end of this file for Gemini proposed solution. 


- Bug in kpkg in Qemu:
```bash
[1] root@kyanite:~ # reset
error: command not found: reset
hint: install it with: kpkg add ncurses-bin




[127] root@kyanite:~ # apk update
[*] Trusting 33 OpenPGP key(s) for repository signatures
[*] Fetching https://deb.debian.org/debian/dists/stable/InRelease
[-] Error: https://deb.debian.org/debian/dists/stable/InRelease: Dns Failed: resolve dns name 'deb.debian.org:443': failed to lookup address information: Try again
```

> Also could be a grub screen resolution problem. Error happened once in a Red Mi Note 14 in Proot (I believe), so there is a hidden issue here worth to investigate. Update: Happened again in Huawei P40, opening a file with Kvi fixed it. 

- Upgrade don't apply cleanly to init component (add option to 'force' to don't generate '-new' files for core components when specified on the update patch -should not be needed at all, since users don't need to edit this components)
- ~~Test if base apk updates work for arm32 (or it downloads the arm64 rootfs)~~
- Sometimes the terminal insters a line break randomly when pressing a key. (This is a problem either with brush, or with the init system. Should find how to reproduce the bug and swap brush for bash to check where the problem is at) UPDATE: Need to reproduce in Redmi Note 14. UPDATE2: Also replicable on Huawei using set -e or bash sehbang, or similar. I didn't full locate the problem yet cuz its not first priority bug atm.
- ~~kpkg error when manually cancelling a software install: /var/lib/kpkg/lock~~
- Full kernel in user space (middleground between proot and qemu)
- ~~Full system running in browser (currently investigating) so users watching the repo can test/use the system without installing~~ Working, needs a bit of more nice touches and improve performance. Currently is kinda shit, very slow, slow internet, slow unzip of files, ugly UI. etc. Its not a good DEMO. When everything fixed, then add docu to Kyanite README.md
- Improve proot-firewall performance. Maybe ship 2 proots

### Security
- Improve all files 1 by 1.
- ~~Make sure last security patches of kpkg overide stable~~
- ~~Add opengpg check of signatures pre https~~
- ~~PRIORITY Add autopdate from nightly realeases created from github actions (only when a core component updates) (check how to automatize to rebuild on security related updates of any of the sofware) (download the tarball, readchangelogs or missmatched sha, and replace)~~
- ~~Balance between using musl static vs glib dinamic for shiped bins~~
- Check for new features
- Add user, roles, etc for PC images (by default is root user)
- ~~Avoid supply chain attacks to access repo secrets on all 3 repos~~ (mitigated in Kyanite by pinning. More work can be done to avoid very advanced supply chain attacks).
- Add a first party scan tool for the code and other issues
- ~~Add some cron like job to autopdate/upgrade~~ (Actions covered, need more coverage)
- ~~Add updates to core images, like Alpine Kernel LTS for x86~~ (kernel done: `kpkg upgrade`, see docs/kpkg.md. Still missing: firmware updates, GRUB itself, a boot counter that falls back to the previous kernel by itself)
- VPN integration (Specially for rootfs  something similar to whonix -in concept- can be done without that much engineering for sure)
- Very big security Audit on Kvi and other uutils-extra (~~Current bins are very basic,~~ need to wait for robust impls before full audit)
- improve users security in proot (insane big update, probably in 1 or 2 months)

### Quality Of Life
- Add better logs to init (translate to english too)
- ~~Add preconfigured scripts~~
- ~~Add MOTD~~ (Improve MOTD)
- Add ~~custom PS1 + alias +~~ good default brush config (.bashrc)
- ~~Ship vi (check if rust ports are available) by default~~ (Currently we shipping Kvi)
- Check if installing other shells messes with init and/or brush
- ~~Ship as own APK for Android with DebianLiveCD4Android as base APK.~~
- ~~Add proot-distro install script in the repo~
- ~~Add screenshot (generate from logo.txt,~~ try chafta)
- Missing basics: ~~find, grep, which, wait~~, getconf, pthread?, ~~sed, file, command~~, nc
- Basics are being made here: https://github.com/StringManolo/uutils-extra ~~(IMPORTANT: Include them in the workflow to ship right arch into rootfs)~~
- Recycle bin
- ~~Fix KyaniteAndroid defaults to autoinstall and autostart the system by default in the first run (after apk install), to help non tech users. (triggrer autoupdate permisions before first update, so autoupdate works by default after installing)~~
- ~~System and normal, should be defaults in settings~~
- CloudBackups
- Remove spanish from init and build workflow
- Add openrc and needed hooks
- Swap Kernel for custom impl + Check Rufus installs (big work)
- Patch apps that work but they think they don't like nmap (using hooks)
- Include support for X11?
- ~~Test different vimrc configs and themes (exclude from vim-tiny?)~~
- update/translate all docu to last version 
- Fix gcc libs not installed properly (need hooks)
- ~~Add support for arm32~~
- ~~Add hints for missing commands~~
- ~~Full KyaniteAndroid translation to the 4 supported languages)~~ 
- Basic GUI for PC users of the Hardware image
- ~~Check to compress libqemu.so (its 30MB)~~
- Add test results of hw and virt images directly to docu (document)
- Add users (no solo root. https://github.com/uutils/shadow/tree/main looks promising for a Rust implementation with good roadmap and maintenance)
- ~~Improve Kvi visual mode~~
- ~~Improve copy paste in Kyanite Android~~ (fix termux keyboard bug and PR upstream)
- ~~Start hardwork on uutils-extra~~
- Fix network problems on Qemu builds (started after touching the network for hardware images -the dchp-) (Problem is found and related to hostname, makin a fix)
- Add a print of last release notes (when updating). Same for KyaniteAndroid

### Dev QOL
- Cache coreutils to don't have to recompile every time if hash matches, if it dosn't updates the cache with new version. (use lastest stable version, not dev source)

### Stability
- ~~Test on Qemu~~
- Test x86 (use proot on github actions to test??)
- Test on udocker (upload to web of docker containers to install with proot-distro)
- ~~Test on proot distro (pr to termux distros?)~~ (Need docker versions on docker hub)
- Test sh and env bash scripts (needs some thinking here about glue by default by allowing user to swap to bash, maybe a security warning with a list of options build into Kpkg)
- ~~/bin/sh points to the init directory. Any Debian package with #!/bin/sh would launch the init directory instead of a shell. That's why the MOTD runs its scripts with /bin/brush. A future solution is to have the init directory, if it's not PID 1, execute brush with the received arguments.~~
- Program nightly releases when any core dependency updates (requires tracking of them all)
- Add encrypted and compressedautomatic incremental backups (can be opt-out) and rollbacks with index and dates. (In the future integrate with third party backups)  
- Fix init for qemu after creating first user
- Fix ls: cannot open directory '/home': Permission denied and Qemu buiid tsrating as -brush-0.6$ user

### Size
- ~~Remove /usr/share/vim/vim91/doc/version9.txt (2 MB)~~
- ~~Remove /usr/share/vim/vim91/doc/uganda.txt (12 KB)~~

- Inspect Brush (13MB) (replacement??)
- Inspect coreutils (11MB) (check to fuse with uutils-extra into single a single bin like busybox to reduce size)

- Slowly replace or fork

### Visuals and Experience
- Add welcome.txt in /root
- Add manual.txt in different languages in /root
- Allow wallpapers as terminal background


### Documentation
- Fix glossary
- Add users (sudo, visudo, etc)
- Add /etc/kyanite/autologin
- Add network
- Transalate (add screenshots)


### Other
- Use as base to new security based distro (based on SOSCW but made with a single install script that download the lastest versions and patches them. Every tool has its own script and they are all called from a main script -this should be done in actions to ship the tools.tar.xz on demand?-)
- Webpage (githubpages and stringmanolo.qzz.io as a download webpage)
- Demo video
- ~~Sign the apk~~
- Fix fastlane and apk to playstore (paid) (need a new repo with changes to support new API)
- Apk to fdroid free
- Keep working on Kyanite Black


### Packages tested
- `apt`
- `apt-get`
- `dpkg`
- `rc-service`
- `journalctl`
- `sudo`
- `ls`
- `cp`
- `mv`
- `rm`
- `mkdir`
- `touch`
- `cat`
- `grep`
- `find`
- `chmod`
- `chown`
- `ln`
- `ps`
- `kill`
- `head`
- `tail`
- `less`
- `sort`
- `uniq`
- `wc`
- `cut`
- `tr`
- `sed`
- `awk`
- `tar`
- `htop`
- `top`
- `gzip`
- `gunzip`
- `xz`
- `unxz`
- `zip`
- `unzip`
- `curl`
- `wget`
- `file`
- `uname`
- `hostname`
- `id`
- `whoami`
- `who`
- `df`
- `du`
- `free`
- `mount`
- `umount`

- `npm`
- `python`
- `curl`
- `git`
- `gh`

> This packages have been tested and work. Most packages work out if the box, but some might need extra libraries, symlinks, depedencies or move some files around to wirj on Kyanite. This section is to cover them,  
  
> For you as a user, this means I already fixed them. If you found any package that is not working, please open an issue or reach to me (contact at https://github.com/stringmanolo). I will fix it and update Kyanite in less than 10 minutes, so with an apt update && apt upgrade && apt remove package_name && apt install package_name the package will work for you and everyone else. Thank you if you take your time to fix it.

### Packages that need to be tested due to recent changes (owned by Kyanite)
- `file`
- `find`
- `ps`
- `sed`
- ~~`kvi` (Kyanite Vi)~~

> This packages are in https://github.com/stringmanolo/uutils-extra developed and mantained by StringManolo to supply core functionality to Kyanite

### Packages pending to test/fix
  - `tor`
  - `gcc, make and family`

### Packages to valorate
- Systemd / OpenRC / other (rust port / implementation more likely)

### Advanced/Experimental
- Reimplementation of proot / qemu in Rust for user mode Kyanite. (Improving performance, speed and emulation). Thinking about runtimes, or modifiying libc and other libs to use custom routes, this would give Kyanite native performance on Android no root

### Community
- Make some posts dedicated to the English, Spanish, Russian and Chinese comunity. (Once the proyect is more stable)

### Acknowledges
- If you help in any way, your name will be on a dedicated file where you can promo your stuff ( if you want to :) )




## Gemini proposed solution for reedline bug 

> It says is for Qemu, where the bug is reproducible, but I have found this bug on a Red Note smartphone. So needs more investigation.

To make `reedline` work properly inside QEMU, you need to ensure that **the guest system has a real pseudoterminal (PTY) with a valid window size** and that **the byte stream from your host terminal arrives clean (without double processing)**.

The issue happens because QEMU's basic serial console (`ttyS0`) has no real dimensions for the kernel nor transmits window resize signals (`SIGWINCH`), and `crossterm` (the low-level library used by `reedline`) often reads a width of `0` columns or drops ANSI cursor position responses.

Apply these solutions depending on how you connect to QEMU:

---

### 1. Wrap it in a pseudoterminal (PTY) inside QEMU (Fastest)
Instead of running `brush` directly on the raw serial port (`ttyS0`), allocate a real PTY inside the virtual machine before launching `brush`:

* **Using `script` (included in almost all Linux distros):**
  ```bash
  script -qc "brush" /dev/null
  ```
  This creates a real `/dev/pts/X` device with full terminal capabilities, which usually unblocks `reedline`'s cursor queries.

* **Using `tmux` or `screen` inside QEMU:**
  If the image has `tmux` or `screen` installed, run `tmux` and launch `brush` inside it. `tmux` acts as a full terminal emulator (`TERM=screen-256color`) that responds properly to `reedline`.

---

### 2. Use `virtio-console` (`hvc0`) instead of a serial port (`ttyS0`)
The traditional emulated serial port (`ttyS0`) has virtualized hardware limitations. If you boot QEMU with VirtIO console support, the guest kernel creates `/dev/hvc0`, which supports modern resizing and flow control:

1. **In your QEMU command**, replace `-serial stdio` (or `-nographic`) with:
   ```bash
   -nographic -serial none -device virtio-serial -chardev stdio,id=con0,mux=on -device virtconsole,chardev=con0 -mon chardev=con0
   ```
2. **In the kernel parameters (`-append`)**, change `console=ttyS0` to:
   ```bash
   console=hvc0
   ```

---

### 3. Force `TERM` and `COLUMNS` / `LINES` variables before starting `reedline`
Sometimes `crossterm` / `reedline` ignores `stty` if the environment variables or `$TERM` are not exported in the parent process before entering raw mode:

```bash
export TERM=xterm-256color
export COLUMNS=80
export LINES=55
stty rows 55 cols 80
brush
```

---

### 4. Connect via SSH or `socat` in raw mode (if using `-nographic`)
When you run `-nographic` directly in your terminal, QEMU leaves echo and line processing enabled on your host machine, which corrupts `reedline`'s `\e[6n` escape sequences.

* **Option A (SSH):** If you have networking in QEMU (e.g., `-nic user,hostfwd=tcp::2222-:22`), connect via `ssh -p 2222 root@localhost`. SSH allocates a proper PTY and `reedline` will work 100% out of the box.
* **Option B (`socat` with PTY):** Launch QEMU with `-serial pty` (QEMU will print something like `char device redirected to /dev/pts/4`) and connect from another host terminal with:
  ```bash
  socat -,raw,echo=0 /dev/pts/4
  ```

