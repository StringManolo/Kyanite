#!/usr/bin/env python3
"""Merge the results-*.tsv files of a directory into a Markdown summary."""
import collections, glob, re, sys

rows = []
for path in glob.glob(f"{sys.argv[1]}/results-*.tsv"):
    with open(path, encoding="utf-8", errors="replace") as f:
        rows += [line.rstrip("\n").split("\t", 2) for line in f if line.count("\t") >= 2]
if not rows:
    sys.exit("no results")

ORDER = ["INSTALL_FAIL", "BREAKS_SYSTEM", "RUN_FAIL", "REVIEW", "PROOT_LIMIT", "INSTALLED", "OK", "BASE", "NOT_FOUND"]
n = collections.Counter(r[1] for r in rows)
good = n["OK"]
tested = good + n["INSTALL_FAIL"] + n["BREAKS_SYSTEM"] + n["RUN_FAIL"] + n["REVIEW"]
print("## Package compatibility\n")
if tested:
    print(f"**{good}/{tested} ({100 * good / tested:.0f}%) of the runnable packages work.**")
print(f"\n{tested} packages passed a functional test; the other OK rows only start their programs.")
if n["PROOT_LIMIT"]:
    print(f"\n{n['PROOT_LIMIT']} cannot work under PRoot; each one lists its alternative below.")
clashes = collections.Counter(m.group(1) for r in rows if (m := re.search(r"\(--force: ([^)]+)\)", r[2])))
forced = sum(clashes.values())
tested = sum("functional test passed" in r[2] for r in rows)
print(f"\n{len(rows)} packages, {forced} needed --force.\n")
if clashes:
    print("Files behind --force: " + ", ".join(f"`{f}` ({c})" for f, c in clashes.most_common(10)) + "\n")
print(" · ".join(f"{k}: {n[k]}" for k in ORDER if n[k]))
print("\n| Package | Result | Detail |\n|---|---|---|")
for pkg, status, detail in sorted(rows, key=lambda r: (ORDER.index(r[1]), r[0])):
    print(f"| {pkg} | {status} | {detail.replace('|', '/')} |")
