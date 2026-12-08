# TODO

### Investigate
- ~~Check why x86 build is double the size of arm~~
- ~~Qemu error: tcsetpgrp(0, 166) FALLO: Not a tty (os error 25)~~
- ~~Also fix tty on qemu~~ (Error did come back, no idea why, working settings:
```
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
> Also could be a grub screen resolution problem. Error happened once in a Red Mi Note 14 in Proot (I believe), so there is a hidden issue here worth to investigate. Update: Happened again in Huawei P40, opening a file with Kvi fixed it. 

- Upgrade don't apply cleanly to init component (add option to 'force' to don't generate '-new' files for core components when specified on the update patch -should not be needed at all, since users don't need to edit this components)
- ~~Test if base apk updates work for arm32 (or it downloads the arm64 rootfs)~~
- Sometimes the terminal insters a line break randomly when pressing a key. (This is a problem either with brush, or with the init system. Should find how to reproduce the bug and swap brush for bash to check where the problem is at) UPDATE: Need to reproduce in Redmi Note 14. UPDATE2: Also replicable on Huawei using set -e or bash sehbang, or similar. I didn't full locate the problem yet cuz its not first priority bug atm.
- ~~kpkg error when manually cancelling a software install: /var/lib/kpkg/lock~~
- Full kernel in user space (middleground between proot and qemu)
- Full system running in browser (currently investigating) so users watching the repo can test/use the system without installing

### Security
- Improve all files 1 by 1.
- ~~Make sure last security patches of kpkg overide stable~~
- ~~Add opengpg check of signatures pre https~~
- ~~PRIORITY Add autopdate from nightly realeases created from github actions (only when a core component updates) (check how to automatize to rebuild on security related updates of any of the sofware) (download the tarball, readchangelogs or missmatched sha, and replace)~~
- Balance between using musl static vs glib dinamic for shiped bins
- Check for new features
- Add user, roles, etc for PC images (by default is root user)
- ~~Avoid supply chain attacks to access repo secrets on all 3 repos~~ (mitigated in Kyanite by pinning. More work can be done to avoid very advanced supply chain attacks).
- Add a first party scan tool for the code and other issues
- Add some cron like job to autopdate/upgrade
- Add updates to core images, like Alpine Kernel LTS for x86 (currently image has to be rebuilt from scratch, do there is no update support outside of the rootfs)
- VPN integration (Specially for rootfs  something similar to whonix -in concept- can be done without that much enginerring for sure)
- Very big security Audit on Kvi and other uutils-extra (Current bins are very basic, need to wait for robust impls before full audit)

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
- Fix KyaniteAndroid defaults to autoinstall and autostart the system by default in the first run (after apk install), to help non tech users. (triggrer autoupdate permisions before first update, so autoupdate works by default after installing)
- System and normal, should be defaults in settings
- CloudBackups
- Remove spanish from init and build workflow
- Add openrc and needed hooks
- Swap Kernel + Check Rufus installs
- Patch apps that work but they think they don't like nmap (using hooks)
- Include support for X11?
- ~~Test different vimrc configs and themes (exclude from vim-tiny?)~~
- update/translate all docu to last version 
- Fix gcc libs not installed properly (need hooks)
- ~~Add support for arm32~~
- ~~Add hints for missing commands~~
- ~~Full KyaniteAndroid translation to the 4 supported languages)~~ 
- Basic GUI for PC users of the Hardware image
- Check to compress libqemu.so if its not already (its 30MB)
- Add test results to docu
- Add users (no solo root. https://github.com/uutils/shadow/tree/main looks promising for a Rust implementation with good roadmap and maintenance)
- ~~Improve Kvi visual mode~~
- Improve copy paste in Kyanite Android
- Start hardwork on uutils-extra

### Dev QOL
- Cache coreutils to don't have to recompile every time if hash matches, if it dosn't updates the cache with new version. (use lastest stable version, not dev source)

### Stability
- ~~Test on Qemu~~
- Test x86 (use proot on github actions to test??)
- Test on udocker
- ~~Test on proot distro (pr to termux distros?)~~ (Need docker versions on docker hub)
- Test sh and env bash scripts (needs some thinking here about glue by default by allowing user to swap to bash, maybe a security warning with a list of options build into Kpkg)
- /bin/sh points to the init directory. Any Debian package with #!/bin/sh would launch the init directory instead of a shell. That's why the MOTD runs its scripts with /bin/brush. A future solution is to have the init directory, if it's not PID 1, execute brush with the received arguments.
- Program nightly releases when any core dependency updates (requires tracking of them all)
- Add encrypted and compressedautomatic incremental backups (can be opt-out) and rollbacks with index and dates. (In the future integrate with third party backups)  

### Size
- ~~Remove /usr/share/vim/vim91/doc/version9.txt (2 MB)~~
- ~~Remove /usr/share/vim/vim91/doc/uganda.txt (12 KB)~~

- Inspect Brush (13MB) (replacement??)
- Inspect coreutils (11MB) (check to fuse with uutils-extra into single a single bin like busybox to reduce size)

- Slowly replace or fork

### Visuals and Experience
- Add welcome.txt in /root
- Add manual.txt in different languages in /root


### Documentation
- Fix glossary


### Other
- Use as base to new security based distro (based on SOSCW but made with a single install script that download the lastest versions and patches them. Every tool has its own script and they are all called from a main script -this should be done in actions to ship the tools.tar.xz on demand?-)
- Webpage (githubpages and stringmanolo.qzz.io as a download webpage)
- Demo video
- ~~Sign the apk~~
- Fix fastlane and apk to playstore (paid)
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
- Systemd / OpenRC / other (rust port / implementatiob more likely)

### Advanced/Experimental
- Reimplementation of proot / qemu in Rust for user mode Kyanite. (Improving performance, speed and emulation). Thinking about runtimes, or modifiying libc and other libs to use custom routes, this would give Kyanite native performance on Android no root

### Community
- Make some posts dedicated to the English, Spanish, Russian and Chinese comunity. (Once the proyect is more stable)

### Acknowledges
- If you help in any way, your name will be on a dedicated file where you can promo your stuff ( if you want to :) )
