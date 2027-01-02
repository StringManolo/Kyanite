#!/usr/bin/env python3
"""usage: check-files.py ROOT FILELIST [OPTIONAL_PROGRAM...]. Prints FAIL/WARN/ELF lines for the files of one package."""
import os, re, stat, sys

root = os.path.realpath(sys.argv[1])
BIN = re.compile(r"^/(usr/)?(s?bin|games|libexec)/")
PATH = ("/usr/local/sbin", "/usr/local/bin", "/usr/sbin", "/usr/bin", "/sbin", "/bin")


def resolve(path):
    """Follow symlinks as if root were /. Returns the host path, or None if it leads nowhere."""
    todo, done, hops = [p for p in path.split("/") if p], [], 0
    while todo:
        part = todo.pop(0)
        if part in (".", ".."):
            if part == "..":
                done = done[:-1]
            continue
        host = os.path.join(root, *done, part)
        if os.path.islink(host):
            hops += 1
            if hops > 40:
                return None
            target = os.readlink(host)
            if target.startswith(root + "/"):  # proot --link2symlink writes host paths
                target = target[len(root):]
            if target.startswith("/"):
                done = []
            todo = [p for p in target.split("/") if p] + todo
        else:
            done.append(part)
    host = os.path.join(root, *done)
    return host if os.path.exists(host) else None


with open(sys.argv[2], encoding="utf-8", errors="replace") as fh:
    files = fh.read().splitlines()
for f in files:
    if os.path.basename(f).startswith("dh_") or os.path.basename(f) in sys.argv[3:]:
        continue  # debhelper helpers, only used to build Debian packages
    host = resolve(f)
    if host is None:
        # docs and optional pieces may dangle in Debian too: only programs and libraries fail
        level = "FAIL" if BIN.match(f) else "WARN" if ".so" in f else None
        if level:
            link = os.path.join(root, f.lstrip("/"))
            target = f" -> {os.readlink(link)}" if os.path.islink(link) else ""
            print(f"{level} {f}: missing file or dangling symlink{target}")
        continue
    if not os.path.isfile(host):
        continue
    with open(host, "rb") as fh:
        head = fh.read(256)
    if head.startswith(b"\x7fELF") and (BIN.match(f) or ".so" in f):
        print(f"ELF {f}")
    elif head.startswith(b"#!") and BIN.match(f) and os.stat(host).st_mode & stat.S_IXUSR:
        words = head[2:].split(b"\n")[0].decode("utf-8", "replace").split()
        if not words:
            continue
        need = [words[0]]
        if words[0].endswith("/env"):
            args = [w for w in words[1:] if not w.startswith("-") and "=" not in w]
            if args and not any(resolve(f"{d}/{args[0]}") for d in PATH):
                need.append(args[0])
        for n in need:
            if n.startswith("/") and resolve(n) is None or not n.startswith("/"):
                print(f"FAIL {f}: needs interpreter {n}, which is not installed")
