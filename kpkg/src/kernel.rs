//! Kernel updates for Kyanite's bootable x86_64 images (disk image, installed systems).
//!
//! The Alpine kernel of an image lives OUTSIDE the root filesystem (vmlinuz + initramfs next to GRUB), so the
//! normal base update cannot reach it. This module fetches a signed kernel bundle from the rolling GitHub
//! release `kernel-updates`, verifies it and installs it side by side with the running kernel:
//!
//!   * modules go to /lib/modules/<kver>/ (a new directory: the running kernel keeps its modules)
//!   * the current vmlinuz/initramfs are kept as vmlinuz.old/initramfs.old, then replaced
//!   * GRUB gets a "previous kernel" entry so a bad kernel is one menu choice away from a working one
//!
//! The new kernel runs after the next reboot. Nothing here runs under proot, in the live ISO or on aarch64.

use super::*;

use std::ffi::CString;
use std::os::unix::ffi::OsStrExt;

/// Rolling release that holds the kernel bundles (never "latest": see .github/workflows/build-kernel.yml).
const KERNEL_TAG: &str = "kernel-updates";
const MAX_BUNDLE: u64 = 512 * 1024 * 1024;
const GRUB_MARK: &str = "# kyanite: previous-kernel";

// ============================================================
// MANIFEST (signed text published next to every bundle)
// ============================================================

#[derive(Debug, Clone, PartialEq)]
struct Manifest {
    flavor: String,
    kver: String,
    asset: String,
    sha256: String,
    size: u64,
}

fn valid_kver(s: &str) -> bool {
    !s.is_empty()
        && s.len() <= 64
        && s.as_bytes()[0].is_ascii_digit()
        && s.bytes().all(|c| c.is_ascii_alphanumeric() || c == b'.' || c == b'-' || c == b'_' || c == b'+')
}

fn bundle_asset(flavor: &str) -> String {
    format!("kyanite-kernel-x86_64-{}.tar.xz", flavor)
}

/// "6.12.40-0-lts" -> [6, 12, 40, 0]. Alpine puts the package release (r0, r1...) in the second field.
fn kver_key(s: &str) -> Option<Vec<u64>> {
    let mut parts = s.split('-');
    let ver = parts.next()?;
    let rel = parts.next()?;
    let mut v = Vec::new();
    for p in ver.split('.') {
        v.push(p.parse::<u64>().ok()?);
    }
    v.push(rel.parse::<u64>().ok()?);
    Some(v)
}

fn kver_flavor(s: &str) -> Option<&str> {
    let f = s.rsplit('-').next()?;
    if s.contains('-') && (f == "lts" || f == "virt") {
        Some(f)
    } else {
        None
    }
}

/// True only when `new` is strictly newer than `cur`. Unparseable versions never update (no downgrades by accident).
fn is_newer(new: &str, cur: &str) -> bool {
    match (kver_key(new), kver_key(cur)) {
        (Some(a), Some(b)) => a > b,
        _ => false,
    }
}

fn parse_manifest(text: &str, want_flavor: &str) -> Res<Manifest> {
    let mut kv: HashMap<&str, &str> = HashMap::new();
    for line in text.lines() {
        let l = line.trim();
        if l.is_empty() || l.starts_with('#') {
            continue;
        }
        let (k, v) = l.split_once('=').ok_or("malformed kernel manifest line")?;
        if kv.insert(k.trim(), v.trim()).is_some() {
            return Err(format!("kernel manifest repeats the key '{}'", k.trim()).into());
        }
    }
    let get = |k: &str| -> Res<&str> { kv.get(k).copied().ok_or_else(|| format!("kernel manifest has no '{}'", k).into()) };
    if get("type")? != "kernel" || get("format")? != "1" {
        return Err("not a Kyanite kernel manifest (type/format)".into());
    }
    if get("arch")? != "x86_64" {
        return Err("kernel manifest is for another architecture".into());
    }
    let flavor = get("flavor")?;
    if flavor != want_flavor {
        return Err(format!("kernel manifest is for flavor '{}', not '{}'", flavor, want_flavor).into());
    }
    let kver = get("kver")?;
    if !valid_kver(kver) || kver_flavor(kver) != Some(flavor) {
        return Err(format!("invalid kernel version '{}' in manifest", kver).into());
    }
    let asset = get("asset")?;
    if asset != bundle_asset(flavor) {
        return Err(format!("unexpected kernel asset name '{}'", asset).into());
    }
    let sha = get("sha256")?.to_lowercase();
    if !valid_sha256(&sha) {
        return Err("malformed sha256 in kernel manifest".into());
    }
    let size: u64 = get("size")?.parse().map_err(|_| "malformed size in kernel manifest")?;
    if size == 0 || size > MAX_BUNDLE {
        return Err(format!("kernel bundle size {} is out of range", size).into());
    }
    Ok(Manifest { flavor: flavor.to_string(), kver: kver.to_string(), asset: asset.to_string(), sha256: sha, size })
}

// ============================================================
// STATE: which kernel kpkg installed last (the running one may be older until the next reboot)
// ============================================================

#[derive(Debug, Default, Clone)]
struct State {
    kver: Option<String>,
    prev: Option<String>,
}

fn state_path(ctx: &Ctx) -> PathBuf {
    ctx.db_dir().join("kernel-state")
}

fn pending_path(ctx: &Ctx) -> PathBuf {
    ctx.db_dir().join("kernel-update")
}

fn load_state(ctx: &Ctx) -> State {
    let mut st = State::default();
    if let Ok(t) = fs::read_to_string(state_path(ctx)) {
        for l in t.lines() {
            if let Some((k, v)) = l.split_once('=') {
                let v = v.trim();
                if !valid_kver(v) {
                    continue;
                }
                match k.trim() {
                    "kver" => st.kver = Some(v.to_string()),
                    "prev" => st.prev = Some(v.to_string()),
                    _ => {}
                }
            }
        }
    }
    st
}

// ============================================================
// ENVIRONMENT: are we on an installed x86_64 image, and where is the boot partition?
// ============================================================

#[derive(Debug, Clone)]
enum Layout {
    /// vmlinuz and grub.cfg live in the root filesystem, under /boot (alongside / manual installs).
    Root,
    /// They live at the top of a small FAT partition on the same disk (disk image, automatic installs).
    Esp(PathBuf),
}

#[derive(Debug, Clone)]
struct Env {
    running: String,
    flavor: String,
    /// Kernel that the default GRUB entry boots (the last one kpkg installed, else the running one).
    installed: String,
    prev: Option<String>,
    layout: Layout,
}

/// Where the boot files are, once the boot partition is reachable.
#[derive(Debug, Clone)]
struct BootDir {
    /// Directory that contains vmlinuz and initramfs.
    files: PathBuf,
    grub_cfg: PathBuf,
}

fn read_running() -> Option<String> {
    let s = fs::read_to_string("/proc/sys/kernel/osrelease").ok()?;
    let s = s.trim().to_string();
    if valid_kver(&s) {
        Some(s)
    } else {
        None
    }
}

fn root_disk() -> Result<String, String> {
    let mi = fs::read_to_string("/proc/self/mountinfo").map_err(|e| format!("cannot read mountinfo: {}", e))?;
    let mut majmin = None;
    for l in mi.lines() {
        let f: Vec<&str> = l.split_whitespace().collect();
        if f.len() > 4 && f[4] == "/" {
            majmin = Some(f[2].to_string());
        }
    }
    let majmin = majmin.ok_or("the root filesystem is not in mountinfo")?;
    let link = fs::read_link(format!("/sys/dev/block/{}", majmin))
        .map_err(|_| "the root filesystem is not on a block device (live system or container?)".to_string())?;
    let comps: Vec<String> = link.components().map(|c| c.as_os_str().to_string_lossy().into_owned()).collect();
    let last = comps.last().ok_or("cannot resolve the root device")?.clone();
    if Path::new(&format!("/sys/class/block/{}/partition", last)).exists() {
        if comps.len() < 2 {
            return Err("cannot resolve the disk of the root partition".into());
        }
        Ok(comps[comps.len() - 2].clone())
    } else {
        Ok(last)
    }
}

fn partitions_of(disk: &str) -> Vec<String> {
    let mut v = Vec::new();
    if let Ok(rd) = fs::read_dir(format!("/sys/block/{}", disk)) {
        for e in rd.flatten() {
            let n = e.file_name().to_string_lossy().into_owned();
            if n.starts_with(disk) && e.path().join("partition").exists() {
                v.push(n);
            }
        }
    }
    v.sort();
    v
}

struct Mounted {
    target: PathBuf,
}

impl Drop for Mounted {
    fn drop(&mut self) {
        unsafe { libc::sync() };
        if let Ok(t) = CString::new(self.target.as_os_str().as_bytes()) {
            unsafe { libc::umount2(t.as_ptr(), 0) };
        }
        let _ = fs::remove_dir(&self.target);
    }
}

fn mount_vfat(dev: &Path, target: &Path, read_only: bool) -> io::Result<Mounted> {
    fs::create_dir_all(target)?;
    let d = CString::new(dev.as_os_str().as_bytes()).map_err(|_| io::Error::from(io::ErrorKind::InvalidInput))?;
    let t = CString::new(target.as_os_str().as_bytes()).map_err(|_| io::Error::from(io::ErrorKind::InvalidInput))?;
    let fs_ = CString::new("vfat").unwrap();
    let flags: libc::c_ulong = libc::MS_NOSUID | libc::MS_NODEV | libc::MS_NOEXEC | if read_only { libc::MS_RDONLY } else { 0 };
    let rc = unsafe { libc::mount(d.as_ptr(), t.as_ptr(), fs_.as_ptr(), flags, std::ptr::null()) };
    if rc != 0 {
        let e = io::Error::last_os_error();
        let _ = fs::remove_dir(target);
        return Err(e);
    }
    Ok(Mounted { target: target.to_path_buf() })
}

fn mnt_dir() -> PathBuf {
    PathBuf::from("/run/kyanite/kpkg-boot")
}

fn has_boot_files(dir: &Path) -> bool {
    dir.join("vmlinuz").is_file() && dir.join("initramfs").is_file() && dir.join("boot/grub/grub.cfg").is_file()
}

fn detect(ctx: &Ctx) -> Result<Env, String> {
    if ctx.root != Path::new("/") {
        return Err("kernel updates only apply to the running system (not with --root)".into());
    }
    if ctx.arch != "amd64" {
        return Err("kernel updates are only available for the x86_64 bootable images".into());
    }
    let running = read_running().ok_or("cannot read the running kernel version")?;
    let flavor = kver_flavor(&running)
        .ok_or_else(|| format!("the running kernel ({}) is not an Alpine lts/virt kernel", running))?
        .to_string();

    let layout = if Path::new("/boot/vmlinuz").is_file() && Path::new("/boot/grub/grub.cfg").is_file() {
        Layout::Root
    } else {
        let disk = root_disk()?;
        let mut found: Vec<PathBuf> = Vec::new();
        for p in partitions_of(&disk) {
            let dev = PathBuf::from(format!("/dev/{}", p));
            if let Ok(m) = mount_vfat(&dev, &mnt_dir(), true) {
                if has_boot_files(&mnt_dir()) {
                    found.push(dev);
                }
                drop(m);
            }
        }
        match found.len() {
            1 => Layout::Esp(found.remove(0)),
            0 => return Err("no Kyanite boot partition found (no GRUB with vmlinuz/initramfs): kernel updates are not supported on this system".into()),
            _ => return Err("more than one boot partition looks like Kyanite's; refusing to guess which one to update".into()),
        }
    };

    let st = load_state(ctx);
    Ok(Env { installed: st.kver.clone().unwrap_or_else(|| running.clone()), prev: st.prev, running, flavor, layout })
}

// ============================================================
// FETCH + VERIFY
// ============================================================

fn fetch_opt(url: &str) -> Res<Option<Vec<u8>>> {
    match agent().get(url).call() {
        Ok(resp) => {
            let mut buf = Vec::new();
            let n = resp.into_reader().take(MAX_SMALL + 1).read_to_end(&mut buf)?;
            if n as u64 > MAX_SMALL {
                return Err("kernel manifest is too large".into());
            }
            Ok(Some(buf))
        }
        Err(ureq::Error::Status(404, _)) => Ok(None),
        Err(e) => Err(e.to_string().into()),
    }
}

fn release_url() -> String {
    format!("{}/{}/releases/download/{}", GITHUB, KYANITE_REPO, KERNEL_TAG)
}

/// Downloads and verifies the signed manifest for `flavor`. Ok(None) = nothing published for it.
fn fetch_manifest(ctx: &Ctx, flavor: &str) -> Res<Option<Manifest>> {
    let base = release_url();
    let name = format!("kyanite-kernel-x86_64-{}.manifest", flavor);
    let text = match fetch_opt(&format!("{}/{}", base, name))? {
        Some(t) => t,
        None => return Ok(None),
    };
    let sig = fetch_opt(&format!("{}/{}.sig", base, name))?.ok_or("the kernel manifest has no signature")?;
    verify_release_sig(ctx, &text, &sig)?;
    let text = String::from_utf8(text).map_err(|_| "kernel manifest is not valid UTF-8")?;
    Ok(Some(parse_manifest(&text, flavor)?))
}

// ============================================================
// INSTALLATION (pure file operations, so the tests can run them on a fake root)
// ============================================================

fn copy_synced(src: &Path, dst: &Path) -> Res<()> {
    let mut i = fs::File::open(src)?;
    let mut o = fs::OpenOptions::new().write(true).create(true).truncate(true).open(dst)?;
    io::copy(&mut i, &mut o)?;
    o.sync_all()?;
    Ok(())
}

fn copy_tree(src: &Path, dst: &Path) -> Res<u64> {
    let mut total = 0u64;
    fs::create_dir_all(dst)?;
    for e in fs::read_dir(src)? {
        let e = e?;
        let from = e.path();
        let to = dst.join(e.file_name());
        let ft = e.file_type()?;
        if ft.is_dir() {
            total += copy_tree(&from, &to)?;
        } else if ft.is_symlink() {
            let target = fs::read_link(&from)?;
            let _ = fs::remove_file(&to);
            std::os::unix::fs::symlink(target, &to)?;
        } else if ft.is_file() {
            let mode = fs::metadata(&from)?.permissions().mode() & 0o755;
            total += fs::copy(&from, &to)?;
            fs::set_permissions(&to, fs::Permissions::from_mode(mode | 0o644))?;
        }
    }
    Ok(total)
}

fn tree_size(p: &Path) -> u64 {
    let mut t = 0;
    if let Ok(rd) = fs::read_dir(p) {
        for e in rd.flatten() {
            if let Ok(ft) = e.file_type() {
                if ft.is_dir() {
                    t += tree_size(&e.path());
                } else if let Ok(m) = e.metadata() {
                    t += m.len();
                }
            }
        }
    }
    t
}

fn free_bytes(p: &Path) -> Option<u64> {
    let c = CString::new(p.as_os_str().as_bytes()).ok()?;
    let mut s: libc::statvfs = unsafe { std::mem::zeroed() };
    if unsafe { libc::statvfs(c.as_ptr(), &mut s) } != 0 {
        return None;
    }
    Some((s.f_bavail as u64).saturating_mul(s.f_frsize as u64))
}

fn is_bzimage(p: &Path) -> bool {
    let mut b = [0u8; 0x206];
    match fs::File::open(p).and_then(|mut f| f.read_exact(&mut b)) {
        Ok(()) => &b[0x202..0x206] == b"HdrS",
        Err(_) => false,
    }
}

/// Adds the "previous kernel" entry to a grub.cfg written by an older installer. Ok(None) = already there.
fn patch_grub_cfg(cfg: &str) -> Result<Option<String>, String> {
    if cfg.contains(GRUB_MARK) {
        return Ok(None);
    }
    let lines: Vec<&str> = cfg.lines().collect();
    let start = lines.iter().position(|l| l.trim() == "function kyboot {").ok_or("no kyboot function in grub.cfg")?;
    let end = lines[start..].iter().position(|l| l.trim() == "}").map(|i| start + i).ok_or("unterminated kyboot function")?;
    let mut out: Vec<String> = Vec::new();
    let mut prefix: Option<String> = None;
    let mut seen_initrd = false;
    let extra_at = lines[..start].iter().rposition(|l| l.trim_start().starts_with("set extra="));
    for (i, l) in lines.iter().enumerate() {
        if extra_at.is_none() && i == start {
            out.push("set kold=\"\"".to_string());
            out.push(String::new());
        }
        if i > start && i < end {
            let t = l.trim_start();
            if t.starts_with("linux ") && l.contains("/vmlinuz root=") {
                let before = &l[..l.find("/vmlinuz root=").unwrap()];
                prefix = Some(before.rsplit(' ').next().unwrap_or("").to_string());
                out.push(l.replacen("/vmlinuz root=", "/vmlinuz$kold root=", 1));
                continue;
            }
            if t.starts_with("initrd ") && l.trim_end().ends_with("/initramfs") {
                seen_initrd = true;
                out.push(format!("{}$kold", l.trim_end()));
                continue;
            }
        }
        out.push((*l).to_string());
        if Some(i) == extra_at {
            out.push("set kold=\"\"".to_string());
        }
    }
    let prefix = prefix.ok_or("the kyboot function does not look like Kyanite's")?;
    if !seen_initrd {
        return Err("the kyboot function has no initrd line to patch".into());
    }
    let block = vec![
        format!("{} (kpkg keeps the kernel it replaced as vmlinuz.old / initramfs.old)", GRUB_MARK),
        format!("if [ -f {p}/vmlinuz.old -a -f {p}/initramfs.old ]; then", p = prefix),
        "  menuentry \"Kyanite (previous kernel)\" --id previous {".to_string(),
        "    set kold=\".old\"".to_string(),
        "    kyboot us".to_string(),
        "  }".to_string(),
        "fi".to_string(),
        String::new(),
    ];
    let at = out.iter().position(|l| l.starts_with("submenu \"Kyanite - keyboard layout\"")).unwrap_or(out.len());
    for (k, b) in block.into_iter().enumerate() {
        out.insert(at + k, b);
    }
    let mut s = out.join("\n");
    if cfg.ends_with('\n') {
        s.push('\n');
    }
    Ok(Some(s))
}

/// Puts a new kernel in place. `stage` holds vmlinuz, initramfs and modules/<new_kver>/.
/// Order matters: the new modules and the .new files are fully written before anything the next boot reads changes.
fn install_files(root: &Path, boot: &BootDir, stage: &Path, new_kver: &str, env: &Env) -> Res<()> {
    let modules = root.join("lib/modules");
    let src_mod = stage.join("modules").join(new_kver);
    let (s_vm, s_rd) = (stage.join("vmlinuz"), stage.join("initramfs"));
    if !is_bzimage(&s_vm) {
        return Err("the bundle's vmlinuz is not a Linux x86 kernel image".into());
    }
    if fs::metadata(&s_rd).map(|m| m.len()).unwrap_or(0) == 0 || !src_mod.join("modules.dep").is_file() {
        return Err("the bundle is incomplete (initramfs or modules.dep missing)".into());
    }

    // space: modules in the root fs, kernel pair (new + old copy) in the boot fs
    let need_root = tree_size(&src_mod) + 16 * 1024 * 1024;
    let need_boot = 2 * (fs::metadata(&s_vm)?.len() + fs::metadata(&s_rd)?.len()) + 4 * 1024 * 1024;
    fs::create_dir_all(&modules)?;
    if let Some(f) = free_bytes(&modules) {
        if f < need_root {
            return Err(format!("not enough free space for the kernel modules ({} needed, {} free)", human(need_root), human(f)).into());
        }
    }
    if let Some(f) = free_bytes(&boot.files) {
        if f < need_boot {
            return Err(format!("not enough free space in the boot partition ({} needed, {} free)", human(need_boot), human(f)).into());
        }
    }

    // 1. modules of the new kernel (a directory of its own; the running kernel's modules stay untouched)
    let tmp_mod = modules.join(format!(".{}.kpkg-new", new_kver));
    let _ = fs::remove_dir_all(&tmp_mod);
    copy_tree(&src_mod, &tmp_mod)?;
    let final_mod = modules.join(new_kver);
    if final_mod.exists() {
        if new_kver == env.running {
            let _ = fs::remove_dir_all(&tmp_mod);
            return Err("refusing to replace the modules of the running kernel".into());
        }
        fs::remove_dir_all(&final_mod)?;
    }
    fs::rename(&tmp_mod, &final_mod)?;

    // 2. new kernel pair next to the old one, verified byte for byte
    let (vm, rd) = (boot.files.join("vmlinuz"), boot.files.join("initramfs"));
    let (vm_new, rd_new) = (boot.files.join("vmlinuz.new"), boot.files.join("initramfs.new"));
    copy_synced(&s_vm, &vm_new)?;
    copy_synced(&s_rd, &rd_new)?;
    if sha256_file(&vm_new)? != sha256_file(&s_vm)? || sha256_file(&rd_new)? != sha256_file(&s_rd)? {
        let _ = fs::remove_file(&vm_new);
        let _ = fs::remove_file(&rd_new);
        return Err("the kernel files written to the boot partition do not match the bundle".into());
    }

    // 3. keep what boots today as .old (copy first, so there is no moment without a bootable kernel)
    for (cur, old) in [(&vm, "vmlinuz.old"), (&rd, "initramfs.old")] {
        if cur.is_file() {
            let tmp = boot.files.join(format!("{}.tmp", old));
            copy_synced(cur, &tmp)?;
            fs::rename(&tmp, boot.files.join(old))?;
        }
    }

    // 4. switch (two renames back to back)
    fs::rename(&vm_new, &vm)?;
    fs::rename(&rd_new, &rd)?;

    // 5. GRUB "previous kernel" entry for configs written before this feature existed (best effort)
    match fs::read_to_string(&boot.grub_cfg) {
        Ok(cfg) => match patch_grub_cfg(&cfg) {
            Ok(Some(new_cfg)) => {
                let _ = fs::copy(&boot.grub_cfg, boot.grub_cfg.with_extension("cfg.kpkg-bak"));
                write_atomic(&boot.grub_cfg, new_cfg.as_bytes())?;
                println!("[+] Added a \"previous kernel\" entry to the GRUB menu");
            }
            Ok(None) => {}
            Err(e) => println!("[!] could not add the \"previous kernel\" GRUB entry ({}); the update itself is installed", e),
        },
        Err(e) => println!("[!] could not read {}: {}", boot.grub_cfg.display(), e),
    }

    // 6. old module trees: keep the running kernel, the new one and the one that was just replaced
    if let Ok(rd) = fs::read_dir(&modules) {
        for e in rd.flatten() {
            let n = e.file_name().to_string_lossy().into_owned();
            let keep = n == env.running || n == new_kver || n == env.installed || n.starts_with('.');
            if !keep && valid_kver(&n) && e.path().is_dir() {
                if fs::remove_dir_all(e.path()).is_ok() {
                    println!("[=] Removed the modules of the old kernel {}", n);
                }
            }
        }
    }
    Ok(())
}

/// Unpacks a verified bundle into `stage` with the same hardened extractor used for packages and base updates.
fn extract_bundle(ctx: &Ctx, tarball: &Path, stage: &Path) -> Res<()> {
    let mut sctx = ctx.clone();
    sctx.root = stage.to_path_buf();
    sctx.force = true;
    let mut ex = Extracted { files: Vec::new(), pending: Vec::new(), links: Vec::new() };
    let mut a = tar::Archive::new(XzDecoder::new(fs::File::open(tarball)?));
    if let Err(e) = extract_entries(&sctx, &Pkg::default(), &mut a, &HashMap::new(), &HashMap::new(), &mut ex) {
        cleanup_pending(&ex);
        return Err(e);
    }
    if let Err(e) = commit(&ex) {
        cleanup_pending(&ex);
        return Err(e);
    }
    Ok(())
}

// ============================================================
// PUBLIC ENTRY POINTS
// ============================================================

/// Called by `kpkg update`. Never fails the update: kernel problems are only reported.
pub fn check_update(ctx: &Ctx) {
    let env = match detect(ctx) {
        Ok(e) => e,
        Err(_) => return, // not an installed Kyanite image: nothing to say
    };
    match fetch_manifest(ctx, &env.flavor) {
        Ok(Some(m)) if is_newer(&m.kver, &env.installed) => {
            let _ = write_atomic(&pending_path(ctx), format!("{}\n", m.kver).as_bytes());
            println!("[+] Kernel {} is available (you have {}): run 'kpkg upgrade' to install it", m.kver, env.installed);
        }
        Ok(_) => {
            let _ = fs::remove_file(pending_path(ctx));
            if env.installed != env.running {
                println!("[=] Kernel {} is installed; reboot to use it (running {})", env.installed, env.running);
            } else {
                println!("[=] Kernel is up to date ({})", env.running);
            }
        }
        Err(e) => println!("[!] could not check for kernel updates: {}", e),
    }
}

/// Installs a newer kernel if one is published. Called by `kpkg upgrade` and `kpkg kernel upgrade`.
pub fn upgrade(ctx: &Ctx, _lock: &Lock) -> Res<()> {
    let env = match detect(ctx) {
        Ok(e) => e,
        Err(_) => return Ok(()),
    };
    let m = match fetch_manifest(ctx, &env.flavor) {
        Ok(Some(m)) => m,
        Ok(None) => return Ok(()),
        Err(e) => return Err(format!("could not check for kernel updates: {}", e).into()),
    };
    if !is_newer(&m.kver, &env.installed) {
        let _ = fs::remove_file(pending_path(ctx));
        return Ok(());
    }
    println!("[*] Kernel update: {} -> {} ({})", env.installed, m.kver, human(m.size));
    if ctx.simulate {
        println!("[=] --simulate: nothing was downloaded or changed.");
        return Ok(());
    }
    if !confirm(ctx, "Download and install this kernel? It runs after the next reboot; the current one stays in the GRUB menu.") {
        return Err("aborted by user".into());
    }

    let tarball = ctx.root.join("var/cache/kpkg/kernel").join(&m.asset);
    println!("[*] Downloading {}", m.asset);
    download_verified(&format!("{}/{}", release_url(), m.asset), &tarball, m.size, &m.sha256)?;

    let stage = ctx.staging_dir().join(format!("kernel-{}", m.kver));
    if stage.exists() {
        fs::remove_dir_all(&stage)?;
    }
    fs::create_dir_all(&stage)?;
    let result = (|| -> Res<()> {
        println!("[*] Extracting");
        extract_bundle(ctx, &tarball, &stage)?;

        // boot partition: mounted only for the time of the copy
        let (boot, _mounted) = match &env.layout {
            Layout::Root => (BootDir { files: PathBuf::from("/boot"), grub_cfg: PathBuf::from("/boot/grub/grub.cfg") }, None),
            Layout::Esp(dev) => {
                let mp = mnt_dir();
                let m = mount_vfat(dev, &mp, false).map_err(|e| format!("cannot mount the boot partition {}: {}", dev.display(), e))?;
                (BootDir { files: mp.clone(), grub_cfg: mp.join("boot/grub/grub.cfg") }, Some(m))
            }
        };
        install_files(&ctx.root, &boot, &stage, &m.kver, &env)
    })();
    let _ = fs::remove_dir_all(&stage);
    let _ = fs::remove_dir_all(ctx.root.join("var/cache/kpkg/kernel"));
    result?;

    write_atomic(&state_path(ctx), format!("kver={}\nprev={}\n", m.kver, env.installed).as_bytes())?;
    let _ = fs::remove_file(pending_path(ctx));
    println!("[+] Kernel {} installed. Reboot to use it.", m.kver);
    println!("    If it does not boot, choose \"Kyanite (previous kernel)\" in the GRUB menu.");
    Ok(())
}

/// `kpkg kernel [status|upgrade]`
pub fn cmd_kernel(ctx: &Ctx, pos: &[String]) -> Res<()> {
    match pos.first().map(|s| s.as_str()).unwrap_or("status") {
        "status" => {
            match detect(ctx) {
                Ok(env) => {
                    println!("Running kernel:   {}", env.running);
                    println!("Installed kernel: {}{}", env.installed, if env.installed != env.running { "  (reboot to use it)" } else { "" });
                    if let Some(p) = &env.prev {
                        println!("Previous kernel:  {}  (GRUB: \"Kyanite (previous kernel)\")", p);
                    }
                    println!("Boot files:       {}", match &env.layout {
                        Layout::Root => "/boot (root filesystem)".to_string(),
                        Layout::Esp(d) => format!("{} (boot partition)", d.display()),
                    });
                    match fs::read_to_string(pending_path(ctx)) {
                        Ok(t) => println!("  update available: {} (run 'kpkg upgrade')", t.trim()),
                        Err(_) => println!("  no kernel update pending (run 'kpkg update' to check)"),
                    }
                }
                Err(why) => println!("Kernel updates are not available here: {}", why),
            }
            Ok(())
        }
        "upgrade" => {
            let lock = Lock::acquire(ctx)?;
            detect(ctx).map_err(|e| format!("kernel updates are not available here: {}", e))?;
            upgrade(ctx, &lock)
        }
        o => Err(format!("kernel: unknown subcommand '{}' (use 'status' or 'upgrade')", o).into()),
    }
}

// ============================================================
// TESTS
// ============================================================

#[cfg(test)]
mod tests {
    use super::*;

    /// What installers wrote before this feature: the current template minus the kold variable and the previous-kernel block.
    fn old_template() -> String {
        let new_t = include_str!("../../image/grub.cfg.in");
        let mut out: Vec<String> = Vec::new();
        let mut skipping = false;
        for l in new_t.lines() {
            if l.starts_with(GRUB_MARK) {
                skipping = true;
                continue;
            }
            if skipping {
                if l == "fi" {
                    skipping = false;
                }
                continue;
            }
            if l == "set kold=\"\"" {
                continue;
            }
            out.push(l.replace("$kold", ""));
        }
        let mut s = out.join("\n");
        s = s.replace("}\n\n\nsubmenu", "}\n\nsubmenu"); // the blank line after the removed block
        s.push('\n');
        s
    }

    fn fill(t: &str, prefix: &str) -> String {
        t.replace("@KPREFIX@", prefix).replace("@ROOT_UUID@", "1234-abcd").replace("@KINIT@", "/usr/lib/kyanite/hw/boot-init")
    }

    fn tmp(name: &str) -> PathBuf {
        let p = std::env::temp_dir().join(format!("kpkg-kernel-{}-{}", name, std::process::id()));
        let _ = fs::remove_dir_all(&p);
        fs::create_dir_all(&p).unwrap();
        p
    }

    #[test]
    fn versions() {
        assert_eq!(kver_key("6.12.40-0-lts"), Some(vec![6, 12, 40, 0]));
        assert!(is_newer("6.12.41-0-lts", "6.12.40-3-lts"));
        assert!(is_newer("6.12.40-1-lts", "6.12.40-0-lts"));
        assert!(!is_newer("6.12.40-0-lts", "6.12.40-0-lts"));
        assert!(!is_newer("6.12.39-9-lts", "6.12.40-0-lts")); // no downgrades
        assert!(is_newer("6.18.1-0-lts", "6.9.12-0-lts")); // numeric, not textual
        assert!(!is_newer("garbage", "6.12.40-0-lts"));
        assert_eq!(kver_flavor("6.12.40-0-virt"), Some("virt"));
        assert_eq!(kver_flavor("6.12.40"), None);
        assert_eq!(kver_flavor("6.12.40-0-generic"), None);
    }

    fn manifest_text(kver: &str, asset: &str, sha: &str) -> String {
        format!("type=kernel\nformat=1\narch=x86_64\nflavor=lts\nkver={}\nasset={}\nsha256={}\nsize=1234\n", kver, asset, sha)
    }

    #[test]
    fn manifest_parsing() {
        let sha = "a".repeat(64);
        let ok = parse_manifest(&manifest_text("6.12.40-0-lts", "kyanite-kernel-x86_64-lts.tar.xz", &sha), "lts").unwrap();
        assert_eq!(ok.kver, "6.12.40-0-lts");
        assert!(parse_manifest(&manifest_text("6.12.40-0-lts", "../evil.tar.xz", &sha), "lts").is_err());
        assert!(parse_manifest(&manifest_text("6.12.40-0-virt", "kyanite-kernel-x86_64-lts.tar.xz", &sha), "lts").is_err());
        assert!(parse_manifest(&manifest_text("6.12.40-0-lts", "kyanite-kernel-x86_64-lts.tar.xz", "zz"), "lts").is_err());
        assert!(parse_manifest(&manifest_text("6.12.40-0-lts", "kyanite-kernel-x86_64-lts.tar.xz", &sha), "virt").is_err());
        // a rootfs checksum file must never parse as a kernel manifest
        assert!(parse_manifest(&format!("{}  kyanite-rootfs-x86_64.tar.xz\n", sha), "lts").is_err());
        // duplicate keys are rejected
        let dup = format!("{}kver=6.99.0-0-lts\n", manifest_text("6.12.40-0-lts", "kyanite-kernel-x86_64-lts.tar.xz", &sha));
        assert!(parse_manifest(&dup, "lts").is_err());
    }

    #[test]
    fn grub_patch_matches_new_template() {
        let new_t = include_str!("../../image/grub.cfg.in");
        for prefix in ["", "/boot"] {
            let patched = patch_grub_cfg(&fill(&old_template(), prefix)).unwrap().expect("old config must be patched");
            assert_eq!(patched, fill(new_t, prefix), "patched old config differs from the current template (prefix '{}')", prefix);
            assert_eq!(patch_grub_cfg(&patched).unwrap(), None, "patching must be idempotent");
        }
        assert_eq!(patch_grub_cfg(&fill(new_t, "")).unwrap(), None);
    }

    #[test]
    fn grub_patch_keeps_windows_entries_and_rejects_foreign_configs() {
        let win = "\nmenuentry \"Windows\" {\n  chainloader /EFI/Microsoft/Boot/bootmgfw.efi\n}\n";
        let patched = patch_grub_cfg(&format!("{}{}", fill(&old_template(), "/boot"), win)).unwrap().unwrap();
        assert!(patched.contains("menuentry \"Windows\""));
        assert!(patched.contains("vmlinuz.old"));
        assert!(patch_grub_cfg("menuentry \"Something else\" {\n  linux /vmlinuz\n}\n").is_err());
    }

    fn fake_system(name: &str) -> (PathBuf, BootDir, Env) {
        let root = tmp(name);
        fs::create_dir_all(root.join("lib/modules/6.12.30-0-lts")).unwrap();
        fs::create_dir_all(root.join("lib/modules/6.12.10-0-lts")).unwrap(); // older than the one being replaced
        fs::write(root.join("lib/modules/6.12.30-0-lts/modules.dep"), "old").unwrap();
        fs::create_dir_all(root.join("boot/grub")).unwrap();
        fs::write(root.join("boot/vmlinuz"), b"OLD-KERNEL").unwrap();
        fs::write(root.join("boot/initramfs"), b"OLD-INITRAMFS").unwrap();
        fs::write(root.join("boot/grub/grub.cfg"), fill(&old_template(), "/boot")).unwrap();
        let boot = BootDir { files: root.join("boot"), grub_cfg: root.join("boot/grub/grub.cfg") };
        let env = Env {
            running: "6.12.30-0-lts".into(),
            flavor: "lts".into(),
            installed: "6.12.30-0-lts".into(),
            prev: None,
            layout: Layout::Root,
        };
        (root, boot, env)
    }

    fn fake_stage(name: &str, kver: &str, bzimage: bool) -> PathBuf {
        let st = tmp(name);
        let mut k = vec![0u8; 0x300];
        if bzimage {
            k[0x202..0x206].copy_from_slice(b"HdrS");
        }
        fs::write(st.join("vmlinuz"), &k).unwrap();
        fs::write(st.join("initramfs"), b"NEW-INITRAMFS").unwrap();
        let m = st.join("modules").join(kver);
        fs::create_dir_all(m.join("kernel/fs")).unwrap();
        fs::write(m.join("modules.dep"), "new").unwrap();
        fs::write(m.join("kernel/fs/ext4.ko"), "ko").unwrap();
        std::os::unix::fs::symlink("kernel", m.join("link")).unwrap();
        st
    }

    #[test]
    fn install_keeps_old_kernel_and_patches_grub() {
        let (root, boot, env) = fake_system("install");
        let stage = fake_stage("install-stage", "6.12.41-0-lts", true);
        install_files(&root, &boot, &stage, "6.12.41-0-lts", &env).unwrap();

        assert_eq!(fs::read(root.join("boot/vmlinuz.old")).unwrap(), b"OLD-KERNEL");
        assert_eq!(fs::read(root.join("boot/initramfs.old")).unwrap(), b"OLD-INITRAMFS");
        assert_eq!(fs::read(root.join("boot/initramfs")).unwrap(), b"NEW-INITRAMFS");
        assert!(is_bzimage(&root.join("boot/vmlinuz")));
        assert!(!root.join("boot/vmlinuz.new").exists() && !root.join("boot/initramfs.new").exists());
        assert!(root.join("lib/modules/6.12.41-0-lts/kernel/fs/ext4.ko").is_file());
        assert!(root.join("lib/modules/6.12.41-0-lts/link").is_symlink());
        assert!(root.join("lib/modules/6.12.30-0-lts/modules.dep").is_file(), "running kernel's modules must stay");
        assert!(!root.join("lib/modules/6.12.10-0-lts").exists(), "older module trees are cleaned up");
        let cfg = fs::read_to_string(root.join("boot/grub/grub.cfg")).unwrap();
        assert!(cfg.contains("previous kernel") && cfg.contains("vmlinuz$kold"));
        assert!(root.join("boot/grub/grub.cfg.kpkg-bak").is_file());
        let _ = fs::remove_dir_all(&root);
        let _ = fs::remove_dir_all(&stage);
    }

    #[test]
    fn install_second_update_rotates_old_kernel() {
        let (root, boot, mut env) = fake_system("rotate");
        let s1 = fake_stage("rotate-s1", "6.12.41-0-lts", true);
        install_files(&root, &boot, &s1, "6.12.41-0-lts", &env).unwrap();
        env.installed = "6.12.41-0-lts".into(); // after the reboot
        env.running = "6.12.41-0-lts".into();
        let s2 = fake_stage("rotate-s2", "6.12.42-0-lts", true);
        install_files(&root, &boot, &s2, "6.12.42-0-lts", &env).unwrap();
        assert!(root.join("lib/modules/6.12.41-0-lts").is_dir());
        assert!(root.join("lib/modules/6.12.42-0-lts").is_dir());
        assert!(!root.join("lib/modules/6.12.30-0-lts").exists());
        assert!(is_bzimage(&root.join("boot/vmlinuz.old")), "previous kernel is the one installed by the first update");
        let _ = fs::remove_dir_all(&root);
        let _ = fs::remove_dir_all(&s1);
        let _ = fs::remove_dir_all(&s2);
    }

    #[test]
    fn install_refuses_bad_bundles_without_touching_the_system() {
        let (root, boot, env) = fake_system("bad");
        let stage = fake_stage("bad-stage", "6.12.41-0-lts", false); // not a bzImage
        assert!(install_files(&root, &boot, &stage, "6.12.41-0-lts", &env).is_err());
        assert_eq!(fs::read(root.join("boot/vmlinuz")).unwrap(), b"OLD-KERNEL");
        assert!(!root.join("lib/modules/6.12.41-0-lts").exists());
        let _ = fs::remove_dir_all(&root);
        let _ = fs::remove_dir_all(&stage);
    }

    #[test]
    fn bundle_goes_through_the_hardened_extractor_and_installs() {
        // build a bundle the way build-kernel.yml does: vmlinuz, initramfs, modules/<kver>/...
        let src = fake_stage("bundle-src", "6.12.41-0-lts", true);
        let tarball = tmp("bundle-tar").join("kyanite-kernel-x86_64-lts.tar.xz");
        {
            let enc = xz2::write::XzEncoder::new(fs::File::create(&tarball).unwrap(), 1);
            let mut b = tar::Builder::new(enc);
            b.follow_symlinks(false);
            for n in ["vmlinuz", "initramfs", "modules"] {
                let p = src.join(n);
                if p.is_dir() { b.append_dir_all(n, &p).unwrap(); } else { b.append_path_with_name(&p, n).unwrap(); }
            }
            b.into_inner().unwrap().finish().unwrap();
        }
        let stage = tmp("bundle-stage");
        let ctx = Ctx {
            root: PathBuf::from("/"), arch: "amd64".into(), mirror: String::new(), security_mirror: String::new(),
            suite: "stable".into(), keyring: None, simulate: false, force: false, yes: true, apt: false, no_security: false,
        };
        extract_bundle(&ctx, &tarball, &stage).unwrap();
        let (root, boot, env) = fake_system("bundle-sys");
        install_files(&root, &boot, &stage, "6.12.41-0-lts", &env).unwrap();
        assert!(root.join("lib/modules/6.12.41-0-lts/link").is_symlink());
        assert!(is_bzimage(&root.join("boot/vmlinuz")));
        for d in [&root, &stage, &src, &tarball.parent().unwrap().to_path_buf()] { let _ = fs::remove_dir_all(d); }
    }
}
