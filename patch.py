#!/usr/bin/env python3
"""
Corrige el parche de flock en kpkg/src/main.rs:

  1. validate_inherited_lock: valida el fd con libc::fcntl(F_GETFD)
     antes de BorrowedFd::borrow_raw (evita UB si KPKG_LOCK_FD es
     forjado). Sustituye /proc/self/fd por fstat(fd) + symlink_metadata
     para comparar dev/ino. Elimina el check `fd < 3` (rompía locks
     legítimos con stdio cerrado).
  2. Lock::acquire: verifica propietario con Metadata::uid(), adquiere
     flock ANTES de fchmod (no modificar permisos de un fichero que
     otra instancia pueda estar usando), y trunca para no dejar restos.
  3. base-apply: exige base_pending_path() en AMBAS ramas, no solo
     en la legacy.
  4. Cargo.toml: añade libc en kpkg/Cargo.toml si existe, si no en la
     raíz.
  5. Escritura atómica: solo escribe si TODAS las ediciones validan.
"""

import re
import sys
from pathlib import Path

MAIN = Path("kpkg/src/main.rs")


def replace_once(text: str, old: str, new: str, label: str) -> str:
    n = text.count(old)
    if n == 0:
        if new in text:
            print(f"[=] {label}: ya aplicado")
            return text
        raise SystemExit(f"[!] {label}: original no encontrado")
    if n > 1:
        raise SystemExit(f"[!] {label}: {n} coincidencias")
    print(f"[+] {label}")
    return text.replace(old, new, 1)


# --- 1. imports de rustix ------------------------------------------------

OLD_RUSTIX = """use rustix::fs::{flock, open, FlockOperation, Mode, OFlags};
use rustix::io::{fcntl_getfd, fcntl_setfd, FdFlags};
"""
NEW_RUSTIX = """use rustix::fs::{fchmod, flock, fstat, ftruncate, open, FlockOperation, Mode, OFlags};
use rustix::io::{fcntl_getfd, fcntl_setfd, FdFlags};
"""

# --- 2. Lock::acquire ----------------------------------------------------

OLD_ACQUIRE = """        let file = fs::File::from(fd);

        if !file.metadata()?.is_file() {
            return Err(format!("invalid lock file: {}", path.display()).into());
        }

        flock(&file, FlockOperation::NonBlockingLockExclusive)
            .map_err(|e| {
                format!(
                    "cannot acquire lock {}: another kpkg operation may be running ({})",
                    path.display(),
                    e
                )
            })?;

        Ok(Lock { file })
"""

NEW_ACQUIRE = """        let file = fs::File::from(fd);

        let meta = file.metadata()?;
        if !meta.is_file() {
            return Err(format!("invalid lock file: {}", path.display()).into());
        }
        if meta.uid() != unsafe { libc::geteuid() } {
            return Err(format!(
                "lock file has wrong owner: {}",
                path.display()
            )
            .into());
        }

        // flock ANTES de fchmod: no modificar los permisos de un
        // fichero que otra instancia pudiera estar usando.
        flock(&file, FlockOperation::NonBlockingLockExclusive)
            .map_err(|e| {
                format!(
                    "cannot acquire lock {}: another kpkg operation may be running ({})",
                    path.display(),
                    e
                )
            })?;

        // Permisos estrictos y truncado para no dejar restos. El
        // fichero puede persistir indefinidamente: lo que protege
        // es flock, no su existencia.
        fchmod(&file, Mode::RUSR | Mode::WUSR)?;
        let _ = ftruncate(&file, 0);

        Ok(Lock { file })
"""

# --- 3. validate_inherited_lock -----------------------------------------

OLD_VALIDATE = """fn validate_inherited_lock(ctx: &Ctx) -> Res<()> {
    let raw = env::var("KPKG_LOCK_FD")
        .map_err(|_| "missing inherited kpkg lock descriptor")?;

    let fd = raw.parse::<i32>()
        .map_err(|_| "invalid inherited kpkg lock descriptor")?;

    if fd < 3 {
        return Err("invalid inherited kpkg lock descriptor".into());
    }

    let borrowed = unsafe {
        BorrowedFd::borrow_raw(fd)
    };

    let fd_path = PathBuf::from(format!("/proc/self/fd/{}", fd));

    let inherited_meta = fs::metadata(&fd_path)?;
    let lock_meta = fs::metadata(ctx.db_dir().join("lock"))?;

    if !inherited_meta.is_file()
        || inherited_meta.dev() != lock_meta.dev()
        || inherited_meta.ino() != lock_meta.ino()
    {
        return Err(
            "inherited descriptor does not reference the kpkg lock".into()
        );
    }

    // The parent and child share the same open-file description.
    flock(
        &borrowed,
        FlockOperation::NonBlockingLockExclusive,
    )
    .map_err(|e| format!("inherited kpkg lock is invalid: {}", e))?;

    // Prevent further child processes from inheriting this descriptor.
    let mut flags = fcntl_getfd(&borrowed)?;
    flags.insert(FdFlags::CLOEXEC);
    fcntl_setfd(&borrowed, flags)?;

    Ok(())
}
"""

NEW_VALIDATE = """fn validate_inherited_lock(ctx: &Ctx) -> Res<()> {
    let raw = env::var("KPKG_LOCK_FD")
        .map_err(|_| "missing inherited kpkg lock descriptor")?;

    let fd = raw.parse::<i32>()
        .map_err(|_| "invalid inherited kpkg lock descriptor")?;

    // Validar que el fd está abierto ANTES de construir BorrowedFd:
    // borrow_raw exige un fd válido y KPKG_LOCK_FD es controlable por
    // quien invoque el proceso. rustix no acepta i32 crudos, así que
    // libc::fcntl(F_GETFD) es la única comprobación segura.
    let rc = unsafe { libc::fcntl(fd, libc::F_GETFD) };
    if rc == -1 {
        return Err("invalid inherited kpkg lock descriptor".into());
    }

    let borrowed = unsafe { BorrowedFd::borrow_raw(fd) };

    let inherited_st = fstat(&borrowed)?;
    let lock_st = fs::symlink_metadata(ctx.db_dir().join("lock"))?;

    if !inherited_st.st_mode.is_file()
        || u64::from(inherited_st.st_dev) != lock_st.dev()
        || u64::from(inherited_st.st_ino) != lock_st.ino()
    {
        return Err(
            "inherited descriptor does not reference the kpkg lock".into()
        );
    }

    // The parent and child share the same open-file description.
    flock(
        &borrowed,
        FlockOperation::NonBlockingLockExclusive,
    )
    .map_err(|e| format!("inherited kpkg lock is invalid: {}", e))?;

    // Prevent further child processes from inheriting this descriptor.
    let mut flags = fcntl_getfd(&borrowed)?;
    flags.insert(FdFlags::CLOEXEC);
    fcntl_setfd(&borrowed, flags)?;

    Ok(())
}
"""

# --- 4. base-apply -------------------------------------------------------

OLD_BASE_APPLY = '''        "base-apply" => {
            // New kpkg: validate the inherited lock descriptor.
            //
            // Legacy parent compatibility: older kpkg versions used
            // create_new() rather than flock(). They cannot pass an FD.
            // The pending update marker allows the staged binary to
            // acquire its own flock during this transition.

            let _legacy_lock = if env::var_os("KPKG_LOCK_FD").is_some() {
                validate_inherited_lock(&ctx)?;
                None
            } else {
                if !ctx.base_pending_path().is_file() {
                    return Err(
                        "base-apply is internal; use 'kpkg upgrade'".into()
                    );
                }

                Some(Lock::acquire(&ctx)?)
            };

            let stage = pos.get(0)
                .ok_or("base-apply: missing staging directory")?;

            base_apply(&ctx, Path::new(stage))
        }
'''

NEW_BASE_APPLY = '''        "base-apply" => {
            // Exigir el pending en AMBAS ramas: ni el fd heredado ni
            // el lock legacy autorizan base-apply por sí solos.
            if !ctx.base_pending_path().is_file() {
                return Err(
                    "base-apply is internal; use 'kpkg upgrade'".into()
                );
            }

            let _legacy_lock = if env::var_os("KPKG_LOCK_FD").is_some() {
                validate_inherited_lock(&ctx)?;
                None
            } else {
                Some(Lock::acquire(&ctx)?)
            };

            let stage = pos.get(0)
                .ok_or("base-apply: missing staging directory")?;

            base_apply(&ctx, Path::new(stage))
        }
'''


def find_cargo_toml() -> Path:
    for p in (Path("kpkg/Cargo.toml"), Path("Cargo.toml")):
        if p.is_file():
            return p
    raise SystemExit("no se encontró Cargo.toml")


def ensure_libc(text: str) -> str:
    if re.search(r"^libc\s*=", text, re.MULTILINE):
        print("[=] Cargo.toml: libc ya presente")
        return text
    if "[dependencies]" not in text:
        raise SystemExit("Cargo.toml sin sección [dependencies]")
    print("[+] Cargo.toml: añadido libc")
    return text.replace("[dependencies]", '[dependencies]\nlibc = "0.2"', 1)


def main() -> None:
    if not MAIN.is_file():
        raise SystemExit(f"no existe {MAIN}")

    main_text = MAIN.read_text(encoding="utf-8")

    main_text = replace_once(main_text, OLD_RUSTIX,     NEW_RUSTIX,     "imports rustix")
    main_text = replace_once(main_text, OLD_ACQUIRE,    NEW_ACQUIRE,    "Lock::acquire")
    main_text = replace_once(main_text, OLD_VALIDATE,   NEW_VALIDATE,   "validate_inherited_lock")
    main_text = replace_once(main_text, OLD_BASE_APPLY, NEW_BASE_APPLY, "base-apply")

    cargo_path = find_cargo_toml()
    cargo_text = cargo_path.read_text(encoding="utf-8")
    cargo_new = ensure_libc(cargo_text)

    # Escritura atómica: solo escribimos al final, si todo validó.
    MAIN.write_text(main_text, encoding="utf-8")
    if cargo_new != cargo_text:
        cargo_path.write_text(cargo_new, encoding="utf-8")

    print("[+] Hecho. Pasa `cargo check` y ajusta si el compilador se queja de")
    print("    conversiones de tipo en st_dev/st_ino (varía por arch/versión).")


if __name__ == "__main__":
    main()
