#!/usr/bin/env python3
"""Confina origen y destino de enlaces en el momento de crearlos (CWE-61, enlaces duros)."""
import shutil
import sys
from pathlib import Path

target = Path(sys.argv[1] if len(sys.argv) > 1 else "src/main.rs")
if not target.is_file():
    sys.exit(f"[-] no existe {target}")
text = target.read_text(encoding="utf-8")

def rep(label, old, new):
    global text
    n = text.count(old)
    if n != 1:
        sys.exit(f"[-] {label}: {n} coincidencias (se esperaba 1). No se escribio nada.")
    text = text.replace(old, new)

# 1) LinkOp guarda la raiz para comprobar en el momento de crear el enlace
rep("struct", """struct LinkOp {
    hard: bool,
    dest: PathBuf,
    target: PathBuf,
}
""", """struct LinkOp {
    hard: bool,
    dest: PathBuf,
    target: PathBuf,
    root: PathBuf,
}
""")

rep("push symlink", "out.links.push(LinkOp { hard: false, dest, target: link });",
    "out.links.push(LinkOp { hard: false, dest, target: link, root: root.to_path_buf() });")
rep("push hardlink", "out.links.push(LinkOp { hard: true, dest, target: src });",
    "out.links.push(LinkOp { hard: true, dest, target: src, root: root.to_path_buf() });")

# 2) Helpers de confinamiento, antes de commit()
rep("helpers", "/// Fase 2: tmp -> destino", """/// El origen de un enlace duro debe ser un fichero regular que, resuelto, quede dentro del rootfs.
/// Se comprueba al crear el enlace, porque los enlaces del paquete ya existen en ese momento.
fn hardlink_source_ok(root: &Path, src: &Path) -> Res<()> {
    let meta = fs::symlink_metadata(src)
        .map_err(|_| format!("hardlink source {} does not exist", src.display()))?;
    if !meta.file_type().is_file() {
        return Err(format!("hardlink source {} is not a regular file", src.display()).into());
    }
    if let Some(parent) = src.parent() {
        ensure_inside(root, parent)?;
    }
    let real = src.canonicalize()?;
    let root_real = root.canonicalize()?;
    if !real.starts_with(&root_real) {
        return Err(format!("hardlink source {} resolves outside the rootfs", src.display()).into());
    }
    Ok(())
}

/// Fase 2: tmp -> destino""")

# 3) commit(): comprobar origen y destino justo antes de crear cada enlace
rep("commit loop", """    for l in &ex.links {
        let _ = fs::remove_file(&l.dest);
        if l.hard {
            fs::hard_link(&l.target, &l.dest)?;
""", """    for l in &ex.links {
        if let Some(parent) = l.dest.parent() {
            ensure_inside(&l.root, parent)?;
        }
        if l.hard {
            hardlink_source_ok(&l.root, &l.target)?;
        }
        let _ = fs::remove_file(&l.dest);
        if l.hard {
            fs::hard_link(&l.target, &l.dest)?;
""")

backup = target.with_suffix(target.suffix + ".bak")
shutil.copy2(target, backup)
target.write_text(text, encoding="utf-8")
print(f"[+] parche aplicado en {target}")
print(f"[+] copia de seguridad: {backup}")
