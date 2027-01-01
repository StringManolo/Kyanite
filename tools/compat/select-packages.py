#!/usr/bin/env python3
"""Print the N most installed Debian packages that make sense to test under proot."""
import argparse, re, sys, urllib.request

URL = "https://popcon.debian.org/by_inst"
# libraries and pure data have nothing to run; kernel/boot packages make no sense under proot
SKIP = re.compile(r"^(lib|fonts-|linux-|firmware-|grub|initramfs|task-|gcc-\d+-base$)|-(common|data|doc|l10n|firmware)$")
VALID = re.compile(r"^[a-z0-9][a-z0-9+.-]+$")  # names come from the network and end up in a shell

p = argparse.ArgumentParser()
p.add_argument("--count", type=int, default=100)
p.add_argument("--only", default="")
p.add_argument("--extra", default="")
a = p.parse_args()

if a.only.strip():
    names = a.only.split()
else:
    text = urllib.request.urlopen(URL, timeout=60).read().decode("utf-8", "replace")
    names = []
    for line in text.splitlines():
        f = line.split()
        if len(f) > 2 and f[0].isdigit() and not SKIP.search(f[1]):
            names.append(f[1])
names = [n for n in names if VALID.match(n)]
if not a.only.strip():
    names = names[: a.count]
    if a.extra:
        with open(a.extra, encoding="utf-8") as fh:
            names = list(dict.fromkeys(names + fh.read().split()))
if not names:
    sys.exit("no packages selected")
print("\n".join(names))
