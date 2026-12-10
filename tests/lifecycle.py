#!/usr/bin/env python3
"""Fresh-install and update tests for every addon.

For each addon:
  fresh install    - no saved settings at all; the full test suite
  update from X    - the previous version logs in and saves its settings; this version
                     loads on top of them and runs the full test suite
  ... settings changed - the previous version uses every setting and command, saves;
                     this version must load, open its settings page and run every command
                     without an error (the checks that assume default settings are skipped)
  ... from the first version - the normal update, from the oldest version in the history
Old versions come from the git history of the addon's .toc (every version it has had,
released or not). A version that can't run at all (like one with a load error) is
skipped for the next older one. An addon passes when every run ends in OK.

usage: python3 tests/lifecycle.py [AddonName ...]   (default: every addon in the repo)
needs: pip install lupa
"""
import os
import re, shutil, subprocess, sys, tempfile, tarfile, io

REPO = os.environ.get("WFA_REPO") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HERE = os.path.dirname(os.path.abspath(__file__))
RUN = ["python3", os.path.join(HERE, "run51.py"), os.path.join(HERE, "smoke.lua")]

def git(*args, binary=False):
    return subprocess.run(["git", "-C", REPO, *args], capture_output=True, check=True,
                          text=not binary).stdout

def version_of(toc_text):
    m = re.search(r"^## Version:\s*(\S+)", toc_text, re.M)
    return m.group(1) if m else None

def history(addon):
    """[(version, commit)] oldest first, one entry per version (its last commit)"""
    toc = f"{addon}/{addon}.toc"
    commits = git("log", "--format=%H", "--", toc).split()
    seen, out = set(), []
    for c in commits:  # newest first
        try:
            v = version_of(git("show", f"{c}:{toc}"))
        except subprocess.CalledProcessError:
            continue
        if v and v not in seen:
            seen.add(v)
            out.append((v, c))
    return list(reversed(out))

def extract(addon, commit, dest):
    data = git("archive", "--format=tar", commit, addon, binary=True)
    with tarfile.open(fileobj=io.BytesIO(data)) as t:
        t.extractall(dest, filter="data")
    return os.path.join(dest, addon)

def run(addon_dir, addon, env_extra):
    env = dict(os.environ, **env_extra)
    p = subprocess.run(RUN + [addon_dir, addon], capture_output=True, text=True, env=env)
    out = (p.stdout + p.stderr).strip().splitlines()
    last = out[-1] if out else ""
    ok = re.match(rf"{addon}\s+(OK|SAVED)\b", last) is not None
    err = next((l for l in reversed(out) if "Error" in l or "error" in l), last)
    return ok, err

def saved_settings(addon, hist, tmp, when):
    """run the newest old version that works, saving its settings; (version, file) or (None, why)"""
    why = None
    for v, c in reversed(hist):
        d = os.path.join(tmp, f"{v}-{when}")
        os.makedirs(d)
        old_dir = extract(addon, c, d)
        saved = os.path.join(d, "saved.lua")
        ok, err = run(old_dir, addon, {"WFA_SAVE_SV": saved, "WFA_SAVE_AT": when})
        if ok and os.path.exists(saved):
            return v, saved, why
        why = (why + "; " if why else "") + f"{v} can't run ({err.split(':')[-1].strip()})"
    return None, None, why

def main():
    # --all: also update from every earlier version, not just the newest and the first
    every = "--all" in sys.argv
    if every: sys.argv.remove("--all")
    addons = sys.argv[1:] or sorted(d for d in os.listdir(REPO)
                                    if os.path.isfile(os.path.join(REPO, d, f"{d}.toc")))
    failed = 0
    # files shared between addons (tools/sync_shared.py) must match their copies
    sync = subprocess.run([sys.executable, os.path.join(REPO, "tools", "sync_shared.py"), "--check"],
                          capture_output=True, text=True)
    if sync.returncode != 0:
        print(sync.stdout.strip())
        failed += 1
    for addon in addons:
        here = os.path.join(REPO, addon)
        current = version_of(open(os.path.join(here, f"{addon}.toc")).read())
        hist = [(v, c) for v, c in history(addon) if v != current]
        results, notes = [], []
        ok, err = run(here, addon, {})
        results.append(("fresh install", ok, err))
        with tempfile.TemporaryDirectory() as tmp:
            if hist:
                v, saved, why = saved_settings(addon, hist, tmp, "login")
                if why: notes.append(why)
                if saved:
                    ok, err = run(here, addon, {"WFA_PRELOAD_SV": saved})
                    results.append((f"update from {v}", ok, err))
                v2, saved2, _ = saved_settings(addon, hist, tmp, "session")
                if saved2:
                    ok, err = run(here, addon, {"WFA_PRELOAD_SV": saved2, "WFA_GENERIC_ONLY": "1"})
                    results.append((f"update from {v2}, settings changed", ok, err))
                first = hist[0]
                if first[0] != v:
                    v3, saved3, _ = saved_settings(addon, [first], tmp, "login")
                    if saved3:
                        ok, err = run(here, addon, {"WFA_PRELOAD_SV": saved3})
                        results.append((f"update from {v3} (first)", ok, err))
                    else:
                        notes.append(f"first version {first[0]} can't run in today's test harness")
                if every:
                    for ov, oc in hist[1:-1]:
                        d = os.path.join(tmp, f"{ov}-every")
                        os.makedirs(d)
                        old_dir = extract(addon, oc, d)
                        sv = os.path.join(d, "saved.lua")
                        okOld, _ = run(old_dir, addon, {"WFA_SAVE_SV": sv, "WFA_SAVE_AT": "session"})
                        if okOld and os.path.exists(sv):
                            ok, err = run(here, addon, {"WFA_PRELOAD_SV": sv, "WFA_GENERIC_ONLY": "1"})
                            results.append((f"from {ov}", ok, err))
                        else:
                            notes.append(f"{ov} can't run in today's test harness")
            # updated while the game was running, then /reload: the game keeps the file
            # list it read at startup, so new files in this version aren't loaded until a
            # restart. The addon must still start without errors.
            if hist:
                def files(t): return [l.strip() for l in t.splitlines() if l.strip() and not l.startswith("#")]
                cur_toc = open(os.path.join(here, f"{addon}.toc")).read()
                header = [l for l in cur_toc.splitlines() if l.startswith("#")]
                tried = set()
                for ov, oc in reversed(hist):  # each older file list, newest first
                    old = files(git("show", f"{oc}:{addon}/{addon}.toc"))
                    new_files = [f for f in files(cur_toc) if f not in old]
                    key = tuple(new_files)
                    if not new_files or key in tried:
                        continue
                    tried.add(key)
                    d = os.path.join(tmp, f"midsession-{ov}", addon)
                    shutil.copytree(here, d)
                    kept = [f for f in files(cur_toc) if f in old]
                    with open(os.path.join(d, f"{addon}.toc"), "w") as fh:
                        fh.write("\n".join(header + [""] + kept) + "\n")
                    ok, err = run(d, addon, {"WFA_GENERIC_ONLY": "1"})
                    label = f"updated mid-session from {ov} (no {', '.join(new_files)})"
                    if len(tried) == 1:
                        results.append((label, ok, err))  # the file list most players will have
                    elif not ok:
                        notes.append(f"{label}: {err.split(':')[-1].strip()} (an older file list; a restart fixes it)")
        bad = [r for r in results if not r[1]]
        failed += len(bad)
        print(f"{addon:<20} {current:<7} " + "  ".join(f"{lbl}: {'OK' if ok else 'FAIL'}" for lbl, ok, _ in results))
        for lbl, ok, msg in results:
            if not ok:
                print(f"    FAIL {lbl}: {msg}")
        for n in notes:
            print(f"    note: {n}")
    print("all passed" if failed == 0 else f"{failed} FAILED")
    sys.exit(1 if failed else 0)

if __name__ == "__main__":
    main()
