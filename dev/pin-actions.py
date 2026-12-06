#!/usr/bin/env python3
"""Pin the GitHub Actions of the workflows to the commit they point to today.

A tag such as actions/checkout@v4 can be moved by whoever controls that repository (or by someone who takes it
over), and the next run would execute different code with your secrets (the release signing key, for example).
A commit SHA cannot be moved. This script rewrites

    uses: actions/checkout@v4
into
    uses: actions/checkout@<40-hex commit> # v4

so you still see which version it is. Dependabot (see .github/dependabot.yml) then proposes updates of the pinned
SHA, and you review them like any other change.

    python3 dev/pin-actions.py              pin every action that is not pinned yet (needs network and git)
    python3 dev/pin-actions.py --dry-run    show what would change, write nothing
    python3 dev/pin-actions.py --check      change nothing; exit 1 if some action is not pinned to a SHA

Local actions (./...) and docker:// references are left alone. Re-running it is safe: pinned actions are skipped.

Choose versions before pinning: it pins whatever tag the file has now. For example, if two workflows use different
majors of the same action, or an old major, change the tag first and run the script afterwards.
"""
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
WORKFLOWS = os.path.join(ROOT, ".github", "workflows")

# "uses: owner/repo@ref" or "uses: owner/repo/sub/path@ref", with an optional trailing comment
USES = re.compile(
    r"^(?P<head>\s*(?:-\s*)?uses:\s*)(?P<action>[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+(?:/[^\s@#]+)?)@(?P<ref>[^\s#]+)(?P<tail>\s*(?:#.*)?)$"
)
SHA = re.compile(r"^[0-9a-f]{40}$")

# overridable so the script can be tested without a network (see dev/test-pin-actions.sh)
GIT = os.environ.get("PIN_ACTIONS_GIT", "git")


def resolve(repo, ref):
    """Commit SHA that tag (or branch) `ref` of github.com/<repo> points to, or None."""
    url = f"https://github.com/{repo}"
    for pattern in (f"refs/tags/{ref}^{{}}", f"refs/tags/{ref}", f"refs/heads/{ref}"):
        out = subprocess.run([GIT, "ls-remote", url, pattern], capture_output=True, text=True)
        if out.returncode != 0:
            raise SystemExit(f"error: could not reach {url}: {out.stderr.strip()}")
        for line in out.stdout.splitlines():
            sha, _, name = line.partition("\t")
            if SHA.match(sha) and name.strip() == pattern:
                return sha
    return None


def workflow_files():
    if not os.path.isdir(WORKFLOWS):
        raise SystemExit(f"error: {WORKFLOWS} does not exist")
    return sorted(os.path.join(WORKFLOWS, f) for f in os.listdir(WORKFLOWS) if f.endswith((".yml", ".yaml")))


def main(argv):
    dry = "--dry-run" in argv
    check = "--check" in argv
    unknown = [a for a in argv if a not in ("--dry-run", "--check")]
    if unknown:
        print(__doc__)
        return 2

    found = []          # (path, line number, action, ref)
    for path in workflow_files():
        with open(path, encoding="utf-8") as f:
            for n, line in enumerate(f.read().split("\n"), 1):
                m = USES.match(line)
                if not m:
                    continue
                action, ref = m.group("action"), m.group("ref")
                if action.startswith(("./", "docker://")):
                    continue
                found.append((path, n, action, ref))

    unpinned = [x for x in found if not SHA.match(x[3])]
    if check:
        for path, n, action, ref in unpinned:
            print(f"{os.path.relpath(path, ROOT)}:{n}: {action}@{ref} is not pinned to a commit SHA")
        print(f"{len(found) - len(unpinned)} of {len(found)} actions pinned")
        return 1 if unpinned else 0

    # one lookup per distinct action+ref
    cache = {}
    for _, _, action, ref in unpinned:
        repo = "/".join(action.split("/")[:2])
        if (repo, ref) not in cache:
            sha = resolve(repo, ref)
            if sha is None:
                raise SystemExit(f"error: {repo}@{ref}: no tag or branch with that name was found")
            cache[(repo, ref)] = sha

    changed = 0
    for path in workflow_files():
        with open(path, encoding="utf-8") as f:
            lines = f.read().split("\n")
        out = []
        for line in lines:
            m = USES.match(line)
            if m and not m.group("action").startswith(("./", "docker://")) and not SHA.match(m.group("ref")):
                action, ref = m.group("action"), m.group("ref")
                sha = cache[("/".join(action.split("/")[:2]), ref)]
                new = f"{m.group('head')}{action}@{sha} # {ref}"
                print(f"{os.path.relpath(path, ROOT)}: {action}@{ref} -> {sha[:12]}… # {ref}")
                out.append(new)
                changed += 1
            else:
                out.append(line)
        if not dry and out != lines:
            with open(path, "w", encoding="utf-8") as f:
                f.write("\n".join(out))

    if changed == 0:
        print("nothing to pin: every action is already pinned to a commit SHA")
    elif dry:
        print(f"{changed} line(s) would change (--dry-run: nothing written)")
    else:
        print(f"{changed} line(s) pinned. Review with: git diff .github/workflows")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
